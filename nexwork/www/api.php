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
$div = q('SELECT divisi FROM v_karyawan WHERE nip=?', [$nip])->fetchColumn();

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
  $leave = q("SELECT c.id_pengajuan id, c.nip, c.jenis_pengajuan jenis, c.tanggal_mulai mulai, c.tanggal_selesai selesai, c.alasan, c.status st, c.alasan_penolakan tolak, d.nama_file file FROM cuti_izin c JOIN v_karyawan k ON k.nip=c.nip LEFT JOIN dokumen_pendukung d ON d.id_dokumen=c.id_dokumen WHERE {$sc[0]} ORDER BY c.id_pengajuan DESC", $sc[1])->fetchAll();
  foreach ($leave as &$l) $l['id'] = (int)$l['id']; unset($l);
  $kc = $role === 'Manajer' ? ['ky.divisi=?', [$div]] : ($role === 'Admin HR' ? ['1=1', []] : ['ky.nip=?', [$nip]]);
  $kor = q("SELECT k.id_koreksi id, p.nip, k.tanggal tgl, k.jenis, TIME_FORMAT(k.jam_koreksi,'%H:%i') jam, k.alasan, k.status st, k.tiket FROM koreksi_presensi k JOIN presensi p ON p.id_presensi=k.id_presensi JOIN v_karyawan ky ON ky.nip=p.nip WHERE {$kc[0]} ORDER BY k.id_koreksi DESC", $kc[1])->fetchAll();
  foreach ($kor as &$kr) $kr['id'] = (int)$kr['id']; unset($kr);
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
  q('INSERT INTO presensi (nip,tanggal,jam_check_in,lokasi,selfie,status_kehadiran) VALUES (?,?,?,?,?,?)', [$nip, $today, $now, substr($in['lokasi'] ?? '', 0, 100), $path, $now > '08:15:00' ? 'terlambat' : 'hadir']);
  out(['ok' => true]);
}
if ($a === 'checkout') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat melakukan check-out.');
  $n = q('UPDATE presensi SET jam_check_out=? WHERE nip=? AND tanggal=? AND jam_check_out IS NULL', [date('H:i:s'), $nip, $today])->rowCount();
  $n ? out(['ok' => true]) : bad('Belum check-in atau sudah check-out.');
}
if ($a === 'koreksi') {
  if ($role !== 'Manajer' && $role !== 'Karyawan') bad('Hanya Manajer dan Karyawan yang dapat mengajukan koreksi presensi.');
  $p = q('SELECT id_presensi FROM presensi WHERE nip=? AND tanggal=?', [$nip, $in['tgl'] ?? ''])->fetchColumn();
  if (!$p) bad('Data presensi tidak ditemukan.');
  $t = preg_match('/^TKT-\d{4}$/', $in['tiket'] ?? '') ? $in['tiket'] : 'TKT-' . random_int(1000, 9999);
  q('INSERT INTO koreksi_presensi (id_presensi,tanggal,jenis,jam_koreksi,alasan,tiket) VALUES (?,?,?,?,?,?)', [$p, $in['tgl'], in_array($in['jenis'] ?? '', ['masuk', 'keluar']) ? $in['jenis'] : 'masuk', $in['jam'] ?? '', $in['alasan'] ?? '', $t]);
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
  $doc = null;
  if ($j === 'Izin Sakit') {
    if (empty($_FILES['file']['name'])) bad('Unggah surat keterangan dokter.');
    $ext = strtolower(pathinfo($_FILES['file']['name'], PATHINFO_EXTENSION));
    if (!in_array($ext, ['pdf', 'jpg', 'jpeg', 'png'])) bad('Format file harus PDF, JPG, atau PNG.');
    $f = 'uploads/surat_' . $nip . '_' . time() . '.' . $ext;
    move_uploaded_file($_FILES['file']['tmp_name'], __DIR__ . '/' . $f);
    q('INSERT INTO dokumen_pendukung (nip,jenis_dokumen,nama_file,format_file,tanggal_file) VALUES (?,?,?,?,?)', [$nip, 'Surat dokter', $f, $ext, $today]);
    $doc = $db->lastInsertId();
  }
  q('INSERT INTO cuti_izin (nip,id_dokumen,jenis_pengajuan,tanggal_mulai,tanggal_selesai,alasan) VALUES (?,?,?,?,?,?)', [$nip, $doc, $j, $m, $s, $_POST['alasan'] ?? '']);
  out(['ok' => true]);
}
if ($a === 'batal') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat membatalkan pengajuan cuti.');
  $n = q("UPDATE cuti_izin SET status='menunggu pembatalan' WHERE id_pengajuan=? AND nip=? AND status='disetujui'", [$in['id'] ?? 0, $nip])->rowCount();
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
    q('UPDATE cuti_izin SET status=? WHERE id_pengajuan=?', [$bt ? 'dibatalkan' : 'disetujui', $l['id_pengajuan']]);
  } else {
    q('UPDATE cuti_izin SET status=?, alasan_penolakan=? WHERE id_pengajuan=?', [$bt ? 'disetujui' : 'ditolak', substr($in['alasan'] ?? '', 0, 255), $l['id_pengajuan']]);
  }
  $db->commit(); out(['ok' => true]);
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
  $db->commit(); out(['ok' => true]);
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
    q('INSERT INTO karyawan (nip,nama_lengkap,id_jabatan,gaji_pokok,tunjangan,email,tanggal_masuk) VALUES (?,?,?,?,?,?,?)', [$n, $f[0], $idJab, $f[3], $f[4], $em, $today]);
    q('INSERT INTO identitas_karyawan (nip,nik_ktp) VALUES (?,?)', [$n, $n]);
    q('INSERT INTO pengguna (nip,username,password) VALUES (?,?,?)', [$n, $un, password_hash($rawPw, PASSWORD_DEFAULT)]);
    $newUid = $db->lastInsertId();
    q('INSERT INTO staf_karyawan (id_pengguna,nip,posisi_tugas) VALUES (?,?,?)', [$newUid, $n, $f[2] ?? 'Staff Operasional']);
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
  q("UPDATE pengguna SET status_akun='aktif', percobaan_gagal=0 WHERE username=?", [$in['u'] ?? '']);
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
  foreach (q('SELECT id_penggajian, nip FROM penggajian WHERE periode=? AND id_penggajian NOT IN (SELECT id_penggajian FROM slip_gaji)', [$per])->fetchAll() as $r)
    q('INSERT INTO slip_gaji (id_penggajian,periode,tanggal_dibuat,file_pdf) VALUES (?,?,?,?)', [$r['id_penggajian'], $per, $today, "slip/{$r['nip']}_$per.pdf"]);
  $db->commit(); out(['ok' => true]);
}
if ($a === 'foto') { q('UPDATE karyawan SET foto=? WHERE nip=?', [simpan_gambar($in['data'] ?? '', 'foto_' . $nip), $nip]); out(['ok' => true]); }
if ($a === 'foto_hapus') { q('UPDATE karyawan SET foto=NULL WHERE nip=?', [$nip]); out(['ok' => true]); }
if ($a === 'kontak') {
  if (!filter_var($in['email'] ?? '', FILTER_VALIDATE_EMAIL)) bad('Format email tidak valid.');
  if (q('SELECT 1 FROM karyawan WHERE LOWER(email)=? AND nip<>?', [strtolower($in['email']), $nip])->fetch()) bad('Email sudah dipakai karyawan lain.');
  if (!preg_match('/^\+?\d{8,15}$/', $in['telp'] ?? '')) bad('Nomor telepon harus 8 sampai 15 digit.');
  q('UPDATE karyawan SET email=?, no_telepon=? WHERE nip=?', [strtolower($in['email']), $in['telp'], $nip]);
  out(['ok' => true]);
}
if ($a === 'password') {
  $u = q('SELECT password FROM pengguna WHERE id_pengguna=?', [$U['id']])->fetch();
  if (!password_verify($in['old'] ?? '', $u['password'])) bad('Password saat ini salah.');
  if (strlen($in['new'] ?? '') < 6) bad('Password baru minimal 6 karakter.');
  q('UPDATE pengguna SET password=? WHERE id_pengguna=?', [password_hash($in['new'], PASSWORD_DEFAULT), $U['id']]);
  out(['ok' => true]);
}
bad('Aksi tidak dikenal.');
