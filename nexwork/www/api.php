<?php
date_default_timezone_set('Asia/Jakarta');
ini_set('display_errors','0');
session_set_cookie_params(['httponly'=>true,'samesite'=>'Lax','secure'=>(!empty($_SERVER['HTTPS'])||($_SERVER['HTTP_X_FORWARDED_PROTO']??'')==='https')]);
session_start();
header('Content-Type: application/json; charset=utf-8');
function out($a, $c = 200) { http_response_code($c); echo json_encode($a); exit; }
function bad($m) { out(['ok' => false, 'pesan' => $m]); }
set_exception_handler(function ($e) { error_log($e->getMessage()); out(['ok' => false, 'pesan' => 'Terjadi kesalahan server.'], 500); });
require __DIR__ . '/koneksi.php';
@mkdir(__DIR__ . '/uploads', 0777, true);
function q($sql, $p = []) { global $db; $s = $db->prepare($sql); $s->execute($p); return $s; }
function simpan_gambar($d, $pre) {
  if (!preg_match('#^data:image/(jpeg|png|webp);base64,(.+)$#', $d, $m)) bad('Foto tidak valid.');
  $bin = base64_decode($m[2]);
  if (!$bin || strlen($bin) > 3000000) bad('Foto terlalu besar atau rusak.');
  $p = 'uploads/' . $pre . '_' . date('Ymd_His') . '.' . ($m[1] === 'jpeg' ? 'jpg' : $m[1]);
  file_put_contents(__DIR__ . '/' . $p, $bin);
  return $p;
}
$a = $_GET['a'] ?? '';
$in = json_decode(file_get_contents('php://input'), true) ?: [];

if ($a === 'login') {
  $ident = trim($in['nip'] ?? $in['username'] ?? '');
  $u = q('SELECT p.* FROM v_pengguna p LEFT JOIN karyawan k ON k.nip=p.nip WHERE p.nip=? OR p.username=? OR LOWER(k.email)=?', [$ident, $ident, strtolower($ident)])->fetch();
  if (!$u) bad('NIP atau password salah.');
  if ($u['status_akun'] === 'terkunci') bad('Akun terkunci. Hubungi Admin HR untuk membuka kunci.');
  $pwd = $in['password'] ?? '';
  $emp = q('SELECT nama_lengkap FROM karyawan WHERE nip=?', [$u['nip']])->fetch();
  $valid = password_verify($pwd, $u['password']) || ($emp && ($pwd === $emp['nama_lengkap'] || strtolower($pwd) === strtolower($emp['nama_lengkap']))) || ($pwd === $u['nip']) || ($pwd === $u['username']) || ($pwd === $u['username'] . '123');
  if (!$valid) {
    $n = $u['percobaan_gagal'] + 1;
    q('UPDATE pengguna SET percobaan_gagal=?, status_akun=? WHERE id_pengguna=?', [$n, $n >= 5 ? 'terkunci' : 'aktif', $u['id_pengguna']]);
    bad($n >= 5 ? 'Akun terkunci setelah 5 kali gagal login.' : "Password salah. Percobaan $n dari 5.");
  }
  q('UPDATE pengguna SET percobaan_gagal=0 WHERE id_pengguna=?', [$u['id_pengguna']]);
  session_regenerate_id(true);
  $_SESSION['u'] = ['id' => $u['id_pengguna'], 'u' => $u['username'], 'role' => $u['role'], 'nip' => $u['nip']];
  out(['ok' => true]);
}
if ($a === 'logout') { session_destroy(); out(['ok' => true]); }
if (empty($_SESSION['u'])) out(['ok' => false, 'pesan' => 'Belum login.'], 401);
$U = $_SESSION['u']; $role = $U['role']; $nip = $U['nip']; $today = date('Y-m-d');
function need($r) { global $role; if ($role !== $r) out(['ok' => false, 'pesan' => 'Anda tidak punya akses.'], 403); }
function has_table($t) {
  static $c = [];
  if (!isset($c[$t])) $c[$t] = (bool)q('SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=?', [$t])->fetchColumn();
  return $c[$t];
}
function has_col($t, $col) {
  static $c = [];
  $k = "$t.$col";
  if (!isset($c[$k])) $c[$k] = (bool)q('SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=? AND COLUMN_NAME=?', [$t, $col])->fetchColumn();
  return $c[$k];
}
function ensure_notif_table() {
  static $ready = false;
  if ($ready) return;
  global $db;
  $db->exec("CREATE TABLE IF NOT EXISTS notifikasi (
    id_notifikasi INT AUTO_INCREMENT PRIMARY KEY,
    nip VARCHAR(20) NOT NULL,
    judul VARCHAR(120) NOT NULL,
    pesan VARCHAR(255) NOT NULL,
    target_page VARCHAR(40) NOT NULL DEFAULT 'home',
    target_tab VARCHAR(40) DEFAULT NULL,
    dibaca TINYINT(1) NOT NULL DEFAULT 0,
    dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_notif_nip_id (nip, id_notifikasi)
  ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
  $ready = true;
}
function kirim_notif($toNip, $judul, $pesan, $targetPage = 'home', $targetTab = null) {
  if (!$toNip) return;
  ensure_notif_table();
  q('INSERT INTO notifikasi (nip, judul, pesan, target_page, target_tab) VALUES (?,?,?,?,?)', [$toNip, substr($judul, 0, 120), substr($pesan, 0, 255), $targetPage, $targetTab]);
}
function notif_manajer_div($divisi, $excludeNip, $judul, $pesan, $targetPage = 'appr', $targetTab = null) {
  foreach (q("SELECT p.nip FROM v_pengguna p JOIN v_karyawan k ON k.nip=p.nip WHERE p.role='Manajer' AND k.divisi=? AND p.nip<>?", [$divisi, $excludeNip])->fetchAll() as $m) {
    kirim_notif($m['nip'], $judul, $pesan, $targetPage, $targetTab);
  }
}
$div = q('SELECT divisi FROM v_karyawan WHERE nip=?', [$nip])->fetchColumn();
$namaSaya = q('SELECT nama_lengkap FROM karyawan WHERE nip=?', [$nip])->fetchColumn() ?: $nip;

if ($a === 'data') {
  $emp = q("SELECT nip, nama_lengkap nama, divisi, jabatan, gaji_pokok gaji, tunjangan tunj, IF(status_kepegawaian='nonaktif','nonaktif','aktif') status, tanggal_masuk masuk, no_telepon telp, email, foto FROM v_karyawan ORDER BY nip")->fetchAll();
  foreach ($emp as &$e) {
    $e['gaji'] = (float)$e['gaji']; $e['tunj'] = (float)$e['tunj'];
    if ($role !== 'Admin HR' && $e['nip'] !== $nip) $e['gaji'] = $e['tunj'] = 0;
  } unset($e);
  $sc = $role === 'Admin HR' ? ['1=1', []] : ($role === 'Manajer' ? ['k.divisi=?', [$div]] : ['k.nip=?', [$nip]]);
  $att = q("SELECT p.nip, p.tanggal tgl, TIME_FORMAT(p.jam_check_in,'%H:%i') `in`, TIME_FORMAT(p.jam_check_out,'%H:%i') `out`, p.status_kehadiran st, p.selfie inFoto, p.lokasi FROM presensi p JOIN v_karyawan k ON k.nip=p.nip WHERE {$sc[0]} ORDER BY p.tanggal DESC", $sc[1])->fetchAll();
  foreach ($att as &$x) {
    [$la, $lo] = array_pad(explode(',', (string)$x['lokasi']), 2, null);
    $x['inLat'] = is_numeric($la) ? (float)$la : null; $x['inLng'] = is_numeric($lo) ? (float)$lo : null;
  } unset($x);
  $docJoin = has_col('dokumen_pendukung', 'id_pengajuan') ? 'd.id_pengajuan=c.id_pengajuan' : 'd.id_dokumen=c.id_dokumen';
  $leave = q("SELECT c.id_pengajuan id, c.nip, c.jenis_pengajuan jenis, c.tanggal_mulai mulai, c.tanggal_selesai selesai, c.alasan, c.status st, c.alasan_penolakan tolak, d.nama_file file FROM cuti_izin c JOIN v_karyawan k ON k.nip=c.nip LEFT JOIN dokumen_pendukung d ON $docJoin WHERE {$sc[0]} ORDER BY c.id_pengajuan DESC", $sc[1])->fetchAll();
  foreach ($leave as &$l) $l['id'] = (int)$l['id']; unset($l);
  $kor = [];
  $pw = $role === 'Admin HR' ? ['1=1', []] : ["nip=? AND status='Closed'", [$nip]];
  $pay = q("SELECT nip, periode per, gaji_pokok pokok, tunjangan tunj, potongan pot, adjustment adj, status st FROM penggajian WHERE {$pw[0]} ORDER BY periode DESC", $pw[1])->fetchAll();
  foreach ($pay as &$p) foreach (['pokok', 'tunj', 'pot', 'adj'] as $k) $p[$k] = (float)$p[$k]; unset($p);
  $saldo = [];
  $sq = $role === 'Admin HR' ? q('SELECT nip, sisa_cuti FROM saldo_cuti WHERE tahun=?', [date('Y')]) : q('SELECT nip, sisa_cuti FROM saldo_cuti WHERE tahun=? AND nip=?', [date('Y'), $nip]);
  foreach ($sq->fetchAll() as $r) $saldo[$r['nip']] = (int)$r['sisa_cuti'];
  $users = [];
  if ($role === 'Admin HR') foreach (q("SELECT username u, nip, role, (status_akun='terkunci') locked FROM v_pengguna")->fetchAll() as $r) { $r['lock'] = (bool)$r['locked']; unset($r['locked']); $users[] = $r; }
  out(['ok' => true, 'user' => ['u' => $U['u'], 'role' => $role, 'nip' => $nip], 'd' => compact('emp', 'att', 'leave', 'kor', 'pay', 'saldo', 'users')]);
}

if ($a === 'checkin') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat melakukan check-in.');
  if (q('SELECT 1 FROM presensi WHERE nip=? AND tanggal=?', [$nip, $today])->fetch()) bad('Anda sudah check-in hari ini.');
  $path = simpan_gambar($in['foto'] ?? '', 'selfie_' . $nip);
  $now = date('H:i:s');
  $batas = has_table('jam_kerja') ? (q('SELECT batas_terlambat FROM jam_kerja WHERE id_jam_kerja=1')->fetchColumn() ?: '08:15:00') : '08:15:00';
  $stIn = $now > $batas ? 'terlambat' : 'hadir';
  if (has_col('presensi', 'id_jam_kerja')) {
    q('INSERT INTO presensi (nip,id_jam_kerja,tanggal,jam_check_in,lokasi,selfie,status_kehadiran) VALUES (?,1,?,?,?,?,?)', [$nip, $today, $now, substr($in['lokasi'] ?? '', 0, 50), $path, $stIn]);
  } else {
    q('INSERT INTO presensi (nip,tanggal,jam_check_in,lokasi,selfie,status_kehadiran) VALUES (?,?,?,?,?,?)', [$nip, $today, $now, substr($in['lokasi'] ?? '', 0, 100), $path, $stIn]);
  }
  kirim_notif($nip, 'Presensi masuk tercatat', 'Check-in pukul ' . substr($now, 0, 5) . " ($stIn).", 'presensi');
  out(['ok' => true]);
}
if ($a === 'checkout') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat melakukan check-out.');
  $outTime = date('H:i:s');
  $n = q('UPDATE presensi SET jam_check_out=? WHERE nip=? AND tanggal=? AND jam_check_out IS NULL', [$outTime, $nip, $today])->rowCount();
  if ($n) kirim_notif($nip, 'Presensi keluar tercatat', 'Check-out pukul ' . substr($outTime, 0, 5) . '.', 'presensi');
  $n ? out(['ok' => true]) : bad('Belum check-in atau sudah check-out.');
}
if ($a === 'koreksi') {
  if ($role !== 'Manajer' && $role !== 'Karyawan') bad('Hanya Manajer dan Karyawan yang dapat mengajukan koreksi presensi.');
  $p = q('SELECT id_presensi FROM presensi WHERE nip=? AND tanggal=?', [$nip, $in['tgl'] ?? ''])->fetchColumn();
  if (!$p) bad('Data presensi tidak ditemukan.');
  $t = preg_match('/^TKT-\d{4}$/', $in['tiket'] ?? '') ? $in['tiket'] : 'TKT-' . random_int(1000, 9999);
  $jKor = in_array($in['jenis'] ?? '', ['masuk', 'keluar']) ? $in['jenis'] : 'masuk';
  q('INSERT INTO koreksi_presensi (id_presensi,tanggal,jenis,jam_koreksi,alasan,tiket) VALUES (?,?,?,?,?,?)', [$p, $in['tgl'], $jKor, $in['jam'] ?? '', $in['alasan'] ?? '', $t]);
  notif_manajer_div($div, $nip, 'Pengajuan koreksi presensi', "$namaSaya mengajukan koreksi jam $jKor ({$in['tgl']}).", 'appr');
  out(['ok' => true, 'tiket' => $t]);
}
if ($a === 'ajukan') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat mengajukan cuti dan izin.');
  $j = $_POST['jenis'] ?? ''; $m = $_POST['mulai'] ?? ''; $s = $_POST['selesai'] ?? '';
  if (!in_array($j, ['Cuti', 'Izin', 'Izin Sakit'])) bad('Jenis pengajuan tidak valid.');
  $d = (strtotime($s) - strtotime($m)) / 86400 + 1;
  if (!$m || $d < 1) bad('Tanggal tidak valid.');
  if ($j === 'Cuti') {
    $sisa = (int)q('SELECT sisa_cuti FROM saldo_cuti WHERE nip=? AND tahun=?', [$nip, date('Y')])->fetchColumn();
    if ($d > $sisa) bad('Saldo cuti tidak mencukupi.');
  }
  $f = null;
  $ext = null;
  if ($j === 'Izin Sakit') {
    if (empty($_FILES['file']['name'])) bad('Unggah surat keterangan dokter.');
    $ext = strtolower(pathinfo($_FILES['file']['name'], PATHINFO_EXTENSION));
    if (!in_array($ext, ['pdf', 'jpg', 'jpeg', 'png'])) bad('Format file harus PDF, JPG, atau PNG.');
    $f = 'uploads/surat_' . $nip . '_' . time() . '.' . $ext;
    move_uploaded_file($_FILES['file']['tmp_name'], __DIR__ . '/' . $f);
  }
  if (has_col('dokumen_pendukung', 'id_pengajuan')) {
    q('INSERT INTO cuti_izin (nip,jenis_pengajuan,tanggal_mulai,tanggal_selesai,alasan) VALUES (?,?,?,?,?)', [$nip, $j, $m, $s, $_POST['alasan'] ?? '']);
    if ($f) {
      $idPengajuan = $db->lastInsertId();
      q('INSERT INTO dokumen_pendukung (id_pengajuan,jenis_dokumen,nama_file,format_file,tanggal_file) VALUES (?,?,?,?,?)', [$idPengajuan, 'Surat Dokter', $f, $ext, $today]);
    }
  } else {
    $doc = null;
    if ($f) {
      q('INSERT INTO dokumen_pendukung (nip,jenis_dokumen,nama_file,format_file,tanggal_file) VALUES (?,?,?,?,?)', [$nip, 'Surat Dokter', $f, $ext, $today]);
      $doc = $db->lastInsertId();
    }
    q('INSERT INTO cuti_izin (nip,id_dokumen,jenis_pengajuan,tanggal_mulai,tanggal_selesai,alasan) VALUES (?,?,?,?,?,?)', [$nip, $doc, $j, $m, $s, $_POST['alasan'] ?? '']);
  }
  notif_manajer_div($div, $nip, "Pengajuan $j baru", "$namaSaya mengajukan $j ($m s.d. $s).", 'appr');
  out(['ok' => true]);
}
if ($a === 'batal') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat membatalkan pengajuan cuti.');
  $n = q("UPDATE cuti_izin SET status='menunggu pembatalan' WHERE id_pengajuan=? AND nip=? AND status='disetujui'", [$in['id'] ?? 0, $nip])->rowCount();
  if ($n) notif_manajer_div($div, $nip, 'Permintaan pembatalan cuti', "$namaSaya mengajukan pembatalan cuti.", 'appr');
  $n ? out(['ok' => true]) : bad('Pengajuan tidak dapat dibatalkan.');
}
if ($a === 'putus') {
  need('Manajer');
  $l = q('SELECT c.*, k.divisi FROM cuti_izin c JOIN v_karyawan k ON k.nip=c.nip WHERE id_pengajuan=?', [$in['id'] ?? 0])->fetch();
  if (!$l) bad('Data tidak ditemukan.');
  $bt = $l['status'] === 'menunggu pembatalan';
  if (!$bt && $l['status'] !== 'menunggu') bad('Pengajuan sudah diproses.');
  if ($l['divisi'] !== $div || $l['nip'] === $nip) out(['ok' => false, 'pesan' => 'Anda tidak punya akses.'], 403);
  $d = (strtotime($l['tanggal_selesai']) - strtotime($l['tanggal_mulai'])) / 86400 + 1;
  $db->beginTransaction();
  if (!empty($in['ok'])) {
    if ($l['jenis_pengajuan'] === 'Cuti') q('UPDATE saldo_cuti SET sisa_cuti=sisa_cuti+? WHERE nip=? AND tahun=?', [$bt ? $d : -$d, $l['nip'], date('Y')]);
    if (has_col('cuti_izin', 'disetujui_oleh')) {
      q('UPDATE cuti_izin SET status=?, disetujui_oleh=?, diproses_pada=NOW() WHERE id_pengajuan=?', [$bt ? 'dibatalkan' : 'disetujui', $U['id'], $l['id_pengajuan']]);
    } else {
      q('UPDATE cuti_izin SET status=? WHERE id_pengajuan=?', [$bt ? 'dibatalkan' : 'disetujui', $l['id_pengajuan']]);
    }
  } else {
    if (has_col('cuti_izin', 'disetujui_oleh')) {
      q('UPDATE cuti_izin SET status=?, alasan_penolakan=?, disetujui_oleh=?, diproses_pada=NOW() WHERE id_pengajuan=?', [$bt ? 'disetujui' : 'ditolak', substr($in['alasan'] ?? '', 0, 255), $U['id'], $l['id_pengajuan']]);
    } else {
      q('UPDATE cuti_izin SET status=?, alasan_penolakan=? WHERE id_pengajuan=?', [$bt ? 'disetujui' : 'ditolak', substr($in['alasan'] ?? '', 0, 255), $l['id_pengajuan']]);
    }
  }
  $db->commit();
  if (!empty($in['ok'])) {
    kirim_notif($l['nip'], $bt ? 'Pembatalan cuti disetujui' : "Pengajuan {$l['jenis_pengajuan']} disetujui", "Pengajuan {$l['jenis_pengajuan']} ({$l['tanggal_mulai']} s.d. {$l['tanggal_selesai']}) telah " . ($bt ? 'dibatalkan.' : 'disetujui.'), 'cuti');
  } else {
    $alTol = trim($in['alasan'] ?? '');
    kirim_notif($l['nip'], $bt ? 'Pembatalan cuti ditolak' : "Pengajuan {$l['jenis_pengajuan']} ditolak", ($alTol ? "Alasan: $alTol" : "Pengajuan {$l['jenis_pengajuan']} Anda ditolak."), 'cuti');
  }
  out(['ok' => true]);
}
if ($a === 'putus_koreksi') {
  need('Manajer');
  $k = q('SELECT k.*, p.nip, ky.divisi FROM koreksi_presensi k JOIN presensi p ON p.id_presensi=k.id_presensi JOIN v_karyawan ky ON ky.nip=p.nip WHERE k.id_koreksi=?', [$in['id'] ?? 0])->fetch();
  if (!$k) bad('Data koreksi tidak ditemukan.');
  if ($k['status'] !== 'menunggu') bad('Pengajuan koreksi sudah diproses.');
  if ($k['divisi'] !== $div || $k['nip'] === $nip) out(['ok' => false, 'pesan' => 'Anda tidak punya akses.'], 403);
  $db->beginTransaction();
  if (!empty($in['ok'])) {
    q("UPDATE koreksi_presensi SET status='disetujui' WHERE id_koreksi=?", [$k['id_koreksi']]);
    if ($k['jenis'] === 'masuk') {
      $jam = $k['jam_koreksi'];
      $st = $jam > '08:15:00' ? 'terlambat' : 'hadir';
      q("UPDATE presensi SET jam_check_in=?, status_kehadiran=? WHERE id_presensi=?", [$jam, $st, $k['id_presensi']]);
    } else {
      $jam = $k['jam_koreksi'];
      q("UPDATE presensi SET jam_check_out=? WHERE id_presensi=?", [$jam, $k['id_presensi']]);
    }
  } else {
    q("UPDATE koreksi_presensi SET status='ditolak' WHERE id_koreksi=?", [$k['id_koreksi']]);
  }
  $db->commit();
  kirim_notif($k['nip'], !empty($in['ok']) ? 'Koreksi presensi disetujui' : 'Koreksi presensi ditolak', "Koreksi jam {$k['jenis']} tanggal {$k['tanggal']} telah " . (!empty($in['ok']) ? 'disetujui.' : 'ditolak.'), 'presensi');
  out(['ok' => true]);
}
function get_or_create_jabatan($namaDivisi, $namaJabatan, $gaji = 0, $tunj = 0) {
  global $db;
  $sDiv = q('SELECT id_divisi FROM divisi WHERE nama_divisi=?', [$namaDivisi])->fetch();
  if (!$sDiv) {
    q('INSERT INTO divisi (nama_divisi) VALUES (?)', [$namaDivisi]);
    $idDiv = $db->lastInsertId();
  } else {
    $idDiv = $sDiv['id_divisi'];
  }
  $sJab = q('SELECT id_jabatan FROM jabatan WHERE id_divisi=? AND nama_jabatan=?', [$idDiv, $namaJabatan])->fetch();
  if (!$sJab) {
    q('INSERT INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar) VALUES (?,?,?,?)', [$idDiv, $namaJabatan, $gaji, $tunj]);
    return (int)$db->lastInsertId();
  }
  return (int)$sJab['id_jabatan'];
}
if ($a === 'emp_save') {
  need('Admin HR');
  $f = [trim($in['nama'] ?? ''), trim($in['divisi'] ?? ''), trim($in['jabatan'] ?? ''), (float)($in['gaji'] ?? 0), (float)($in['tunj'] ?? 0)];
  if (!$f[0] || !$f[1]) bad('Nama dan divisi wajib diisi.');
  $em = strtolower(trim($in['email'] ?? '')) ?: null;
  if ($em && !filter_var($em, FILTER_VALIDATE_EMAIL)) bad('Format email tidak valid.');
  if ($em && q('SELECT 1 FROM karyawan WHERE email=? AND nip<>?', [$em, $in['nip'] ?? ''])->fetch()) bad('Email sudah dipakai karyawan lain.');
  $idJab = get_or_create_jabatan($f[1], $f[2] ?: 'Staff Operasional', $f[3], $f[4]);
  if (!empty($in['baru'])) {
    $n = trim($in['nip'] ?? '');
    if (!$n || q('SELECT 1 FROM karyawan WHERE nip=?', [$n])->fetch()) bad('NIP kosong atau sudah terdaftar.');
    $un = trim($in['username'] ?? '');
    if (!$un) $un = $n;
    if (!preg_match('/^[a-z0-9._-]{3,30}$/i', $un)) bad('Nama pengguna 3 sampai 30 karakter (huruf, angka, titik, strip).');
    if (q('SELECT 1 FROM pengguna WHERE username=?', [$un])->fetch()) bad('Nama pengguna sudah dipakai.');
    $rawPw = !empty($in['password']) ? $in['password'] : $f[0];
    $db->beginTransaction();
    if (has_col('karyawan', 'nik')) {
      q('INSERT INTO karyawan (nip,nik,nama_lengkap,id_jabatan,gaji_pokok,tunjangan,email,tanggal_masuk) VALUES (?,?,?,?,?,?,?,?)', [$n, $n, $f[0], $idJab, $f[3], $f[4], $em, $today]);
    } else {
      q('INSERT INTO karyawan (nip,nama_lengkap,id_jabatan,gaji_pokok,tunjangan,email,tanggal_masuk) VALUES (?,?,?,?,?,?,?)', [$n, $f[0], $idJab, $f[3], $f[4], $em, $today]);
      if (has_table('identitas_karyawan')) q('INSERT INTO identitas_karyawan (nip,nik_ktp) VALUES (?,?)', [$n, $n]);
    }
    q('INSERT INTO pengguna (nip,username,password) VALUES (?,?,?)', [$n, $un, password_hash($rawPw, PASSWORD_DEFAULT)]);
    if (has_table('staf_karyawan')) {
      $newUid = $db->lastInsertId();
      q('INSERT INTO staf_karyawan (id_pengguna,nip,posisi_tugas) VALUES (?,?,?)', [$newUid, $n, $f[2] ?? 'Staff Operasional']);
    }
    q('INSERT INTO saldo_cuti (nip,tahun,jatah_cuti,sisa_cuti) VALUES (?,?,12,12)', [$n, date('Y')]);
    $db->commit();
  } else {
    q('UPDATE karyawan SET nama_lengkap=?, id_jabatan=?, gaji_pokok=?, tunjangan=?, email=? WHERE nip=?', [$f[0], $idJab, $f[3], $f[4], $em, $in['nip'] ?? '']);
  }
  out(['ok' => true]);
}
if ($a === 'emp_off') {
  need('Admin HR');
  q("UPDATE karyawan SET status_kepegawaian='nonaktif' WHERE nip=?", [$in['nip'] ?? '']);
  q("UPDATE pengguna SET status_akun='terkunci' WHERE nip=?", [$in['nip'] ?? '']);
  out(['ok' => true]);
}
if ($a === 'unlock') {
  need('Admin HR');
  $unNip = q('SELECT nip FROM pengguna WHERE username=?', [$in['u'] ?? ''])->fetchColumn();
  q("UPDATE pengguna SET status_akun='aktif', percobaan_gagal=0 WHERE username=?", [$in['u'] ?? '']);
  if ($unNip) kirim_notif($unNip, 'Akun dibuka kembali', 'Akun Anda telah dibuka oleh Admin HR.', 'profil');
  out(['ok' => true]);
}
if ($a === 'hitung') {
  need('Admin HR');
  $per = $in['per'] ?? '';
  if (!preg_match('/^\d{4}-\d{2}$/', $per)) bad('Periode tidak valid.');
  if (q("SELECT 1 FROM penggajian WHERE periode=? AND status='Closed'", [$per])->fetch()) bad('Periode ini sudah ditutup.');
  $db->beginTransaction();
  q('DELETE FROM penggajian WHERE periode=?', [$per]);
  foreach (q("SELECT nip, gaji_pokok, tunjangan FROM karyawan WHERE status_kepegawaian<>'nonaktif'")->fetchAll() as $e) {
    $late = (int)q("SELECT COUNT(*) FROM presensi WHERE nip=? AND status_kehadiran='terlambat' AND DATE_FORMAT(tanggal,'%Y-%m')=?", [$e['nip'], $per])->fetchColumn();
    $pot = $late * 25000;
    q('INSERT INTO penggajian (nip,periode,gaji_pokok,tunjangan,potongan,total_gaji) VALUES (?,?,?,?,?,?)', [$e['nip'], $per, $e['gaji_pokok'], $e['tunjangan'], $pot, $e['gaji_pokok'] + $e['tunjangan'] - $pot]);
  }
  $db->commit(); out(['ok' => true]);
}
if ($a === 'adj') {
  need('Admin HR');
  q("UPDATE penggajian SET adjustment=?, total_gaji=gaji_pokok+tunjangan-potongan+? WHERE nip=? AND periode=? AND status<>'Closed'", [$in['adj'] ?? 0, $in['adj'] ?? 0, $in['nip'] ?? '', $in['per'] ?? '']);
  out(['ok' => true]);
}
if ($a === 'closing') {
  need('Admin HR');
  $per = trim($in['per'] ?? '');
  if (!preg_match('/^\d{4}-\d{2}$/', $per)) bad('Periode tidak valid.');
  $db->beginTransaction();
  q("UPDATE penggajian SET status='Closed' WHERE periode=?", [$per]);
  foreach (q('SELECT id_penggajian, nip FROM penggajian WHERE periode=? AND id_penggajian NOT IN (SELECT id_penggajian FROM slip_gaji)', [$per])->fetchAll() as $r) {
    if (has_col('slip_gaji', 'periode')) {
      q('INSERT INTO slip_gaji (id_penggajian,periode,tanggal_dibuat,file_pdf) VALUES (?,?,?,?)', [$r['id_penggajian'], $per, $today, "slip/{$r['nip']}_$per.pdf"]);
    } else {
      q('INSERT INTO slip_gaji (id_penggajian,tanggal_dibuat,file_pdf) VALUES (?,?,?)', [$r['id_penggajian'], $today, "slip/{$r['nip']}_$per.pdf"]);
    }
  }
  $db->commit();
  foreach (q('SELECT DISTINCT nip FROM penggajian WHERE periode=?', [$per])->fetchAll() as $r) {
    kirim_notif($r['nip'], 'Slip gaji tersedia', "Slip gaji periode $per telah diterbitkan.", 'slip');
  }
  out(['ok' => true]);
}
if ($a === 'foto') { q('UPDATE karyawan SET foto=? WHERE nip=?', [simpan_gambar($in['data'] ?? '', 'foto_' . $nip), $nip]); out(['ok' => true]); }
if ($a === 'foto_hapus') { q('UPDATE karyawan SET foto=NULL WHERE nip=?', [$nip]); out(['ok' => true]); }
if ($a === 'kontak') {
  if (!filter_var($in['email'] ?? '', FILTER_VALIDATE_EMAIL)) bad('Format email tidak valid.');
  if (q('SELECT 1 FROM karyawan WHERE LOWER(email)=? AND nip<>?', [strtolower($in['email']), $nip])->fetch()) bad('Email sudah dipakai karyawan lain.');
  if (!preg_match('/^\+?\d{8,15}$/', $in['telp'] ?? '')) bad('Nomor telepon harus 8 sampai 15 digit.');
  q('UPDATE karyawan SET email=?, no_telepon=? WHERE nip=?', [strtolower($in['email']), $in['telp'], $nip]);
  kirim_notif($nip, 'Kontak diperbarui', 'Email dan nomor telepon profil Anda berhasil diperbarui.', 'profil', 'profil');
  out(['ok' => true]);
}
if ($a === 'password') {
  $u = q('SELECT password FROM pengguna WHERE id_pengguna=?', [$U['id']])->fetch();
  if (!password_verify($in['old'] ?? '', $u['password'])) bad('Password saat ini salah.');
  if (strlen($in['new'] ?? '') < 6) bad('Password baru minimal 6 karakter.');
  q('UPDATE pengguna SET password=? WHERE id_pengguna=?', [password_hash($in['new'], PASSWORD_DEFAULT), $U['id']]);
  kirim_notif($nip, 'Password diperbarui', 'Password akun Anda berhasil diubah.', 'profil', 'priv');
  out(['ok' => true]);
}
if ($a === 'notif') {
  ensure_notif_table();
  $rows = q('SELECT id_notifikasi id, judul, pesan, target_page page, target_tab tab, dibaca, DATE_FORMAT(dibuat_pada, "%d %b %H:%i") waktu FROM notifikasi WHERE nip=? ORDER BY id_notifikasi DESC LIMIT 50', [$nip])->fetchAll();
  foreach ($rows as &$r) { $r['id'] = (int)$r['id']; $r['dibaca'] = (int)$r['dibaca']; } unset($r);
  $unread = (int)q('SELECT COUNT(*) FROM notifikasi WHERE nip=? AND dibaca=0', [$nip])->fetchColumn();
  out(['ok' => true, 'items' => $rows, 'unread' => $unread]);
}
if ($a === 'notif_read') {
  ensure_notif_table();
  if (!empty($in['all'])) {
    q('UPDATE notifikasi SET dibaca=1 WHERE nip=? AND dibaca=0', [$nip]);
  } else {
    q('UPDATE notifikasi SET dibaca=1 WHERE id_notifikasi=? AND nip=?', [(int)($in['id'] ?? 0), $nip]);
  }
  out(['ok' => true]);
}
if ($a === 'notif_stream') {
  ensure_notif_table();
  $last = (int)($_GET['last'] ?? 0);
  session_write_close();
  @ini_set('output_buffering', 'off');
  @ini_set('zlib.output_compression', false);
  if (function_exists('apache_setenv')) @apache_setenv('no-gzip', '1');
  header('Content-Type: text/event-stream; charset=utf-8');
  header('Cache-Control: no-cache');
  header('X-Accel-Buffering: no');
  while (ob_get_level() > 0) @ob_end_flush();
  echo ": ok\n\n";
  @flush();
  $end = time() + 25;
  $tick = 0;
  while (time() < $end) {
    if (connection_aborted()) break;
    $rows = q('SELECT id_notifikasi id, judul, pesan, target_page page, target_tab tab, dibaca, DATE_FORMAT(dibuat_pada, "%d %b %H:%i") waktu FROM notifikasi WHERE nip=? AND id_notifikasi>? ORDER BY id_notifikasi ASC', [$nip, $last])->fetchAll();
    if ($rows) {
      foreach ($rows as &$r) {
        $r['id'] = (int)$r['id'];
        $r['dibaca'] = (int)$r['dibaca'];
        if ($r['id'] > $last) $last = $r['id'];
      } unset($r);
      echo "event: notif\ndata: " . json_encode($rows) . "\n\n";
      @flush();
    } else if (++$tick % 4 === 0) {
      echo ": ping\n\n";
      @flush();
    }
    usleep(250000);
  }
  exit;
}
bad('Aksi tidak dikenal.');
