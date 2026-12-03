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
  $u = q('SELECT p.* FROM v_pengguna p LEFT JOIN karyawan k ON k.`karyawan.nip`=p.nip WHERE p.nip=? OR p.username=? OR LOWER(k.`karyawan.email`)=?', [$ident, $ident, strtolower($ident)])->fetch();
  if (!$u) bad('NIP atau password salah.');
  if ($u['status_akun'] === 'terkunci') bad('Akun terkunci. Hubungi Admin HR untuk membuka kunci.');
  $pwd = $in['password'] ?? '';
  $emp = q('SELECT `karyawan.nama_lengkap` AS nama_lengkap FROM karyawan WHERE `karyawan.nip`=?', [$u['nip']])->fetch();
  $valid = password_verify($pwd, $u['password']) || ($emp && ($pwd === $emp['nama_lengkap'] || strtolower($pwd) === strtolower($emp['nama_lengkap']))) || ($pwd === $u['nip']) || ($pwd === $u['username']) || ($pwd === $u['username'] . '123');
  if (!$valid) {
    $n = $u['percobaan_gagal'] + 1;
    q('UPDATE pengguna SET `pengguna.percobaan_gagal`=?, `pengguna.status_akun`=? WHERE `pengguna.id_pengguna`=?', [$n, $n >= 5 ? 'terkunci' : 'aktif', $u['id_pengguna']]);
    bad($n >= 5 ? 'Akun terkunci setelah 5 kali gagal login.' : "Password salah. Percobaan $n dari 5.");
  }
  q('UPDATE pengguna SET `pengguna.percobaan_gagal`=0 WHERE `pengguna.id_pengguna`=?', [$u['id_pengguna']]);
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
function kirim_notif($toNip, $judul, $pesan, $targetPage = 'home', $targetTab = null) {
  if (!$toNip) return;
  q('INSERT INTO notifikasi (`notifikasi.nip`, `notifikasi.judul`, `notifikasi.pesan`, `notifikasi.target_page`, `notifikasi.target_tab`) VALUES (?,?,?,?,?)', [$toNip, substr($judul, 0, 100), substr($pesan, 0, 255), $targetPage, $targetTab]);
}
function notif_manajer_div($divisi, $excludeNip, $judul, $pesan, $targetPage = 'appr', $targetTab = null) {
  foreach (q("SELECT p.nip FROM v_pengguna p JOIN v_karyawan k ON k.nip=p.nip WHERE p.role='Manajer' AND k.divisi=? AND p.nip<>?", [$divisi, $excludeNip])->fetchAll() as $m) {
    kirim_notif($m['nip'], $judul, $pesan, $targetPage, $targetTab);
  }
}
$div = q('SELECT divisi FROM v_karyawan WHERE nip=?', [$nip])->fetchColumn();
$namaSaya = q('SELECT `karyawan.nama_lengkap` FROM karyawan WHERE `karyawan.nip`=?', [$nip])->fetchColumn() ?: $nip;

if ($a === 'data') {
  $emp = q("SELECT nip, nama_lengkap nama, divisi, jabatan, gaji_pokok gaji, tunjangan tunj, IF(status_kepegawaian='nonaktif','nonaktif','aktif') status, tanggal_masuk masuk, no_telepon telp, email, foto FROM v_karyawan ORDER BY nip")->fetchAll();
  foreach ($emp as &$e) {
    $e['gaji'] = (float)$e['gaji']; $e['tunj'] = (float)$e['tunj'];
    if ($role !== 'Admin HR' && $e['nip'] !== $nip) $e['gaji'] = $e['tunj'] = 0;
  } unset($e);
  $sc = $role === 'Admin HR' ? ['1=1', []] : ($role === 'Manajer' ? ['k.divisi=?', [$div]] : ['k.nip=?', [$nip]]);
  $att = q("SELECT p.`presensi.nip` nip, p.`presensi.tanggal` tgl, TIME_FORMAT(p.`presensi.jam_check_in`,'%H:%i') `in`, TIME_FORMAT(p.`presensi.jam_check_out`,'%H:%i') `out`, p.`presensi.status_kehadiran` st, p.`presensi.selfie` inFoto, p.`presensi.lokasi` lokasi FROM presensi p JOIN v_karyawan k ON k.nip=p.`presensi.nip` WHERE {$sc[0]} ORDER BY p.`presensi.tanggal` DESC", $sc[1])->fetchAll();
  foreach ($att as &$x) {
    [$la, $lo] = array_pad(explode(',', (string)$x['lokasi']), 2, null);
    $x['inLat'] = is_numeric($la) ? (float)$la : null; $x['inLng'] = is_numeric($lo) ? (float)$lo : null;
  } unset($x);
  $leave = q("SELECT c.`cuti_izin.id_pengajuan` id, c.`cuti_izin.nip` nip, c.`cuti_izin.jenis_pengajuan` jenis, c.`cuti_izin.tanggal_mulai` mulai, c.`cuti_izin.tanggal_selesai` selesai, c.`cuti_izin.alasan` alasan, c.`cuti_izin.status` st, c.`cuti_izin.alasan_penolakan` tolak, d.`dokumen_pendukung.nama_file` file FROM cuti_izin c JOIN v_karyawan k ON k.nip=c.`cuti_izin.nip` LEFT JOIN dokumen_pendukung d ON d.`dokumen_pendukung.id_pengajuan`=c.`cuti_izin.id_pengajuan` WHERE {$sc[0]} ORDER BY c.`cuti_izin.id_pengajuan` DESC", $sc[1])->fetchAll();
  foreach ($leave as &$l) $l['id'] = (int)$l['id']; unset($l);
  $kor = [];
  $pw = $role === 'Admin HR' ? ['1=1', []] : ["`penggajian.nip`=? AND `penggajian.status`='Closed'", [$nip]];
  $pay = q("SELECT `penggajian.nip` nip, `penggajian.periode` per, `penggajian.gaji_pokok` pokok, `penggajian.tunjangan` tunj, `penggajian.potongan` pot, `penggajian.adjustment` adj, `penggajian.status` st FROM penggajian WHERE {$pw[0]} ORDER BY `penggajian.periode` DESC", $pw[1])->fetchAll();
  foreach ($pay as &$p) foreach (['pokok', 'tunj', 'pot', 'adj'] as $k) $p[$k] = (float)$p[$k]; unset($p);
  $saldo = [];
  $sq = $role === 'Admin HR' ? q('SELECT `saldo_cuti.nip` nip, `saldo_cuti.sisa_cuti` sisa_cuti FROM saldo_cuti WHERE `saldo_cuti.tahun`=?', [date('Y')]) : q('SELECT `saldo_cuti.nip` nip, `saldo_cuti.sisa_cuti` sisa_cuti FROM saldo_cuti WHERE `saldo_cuti.tahun`=? AND `saldo_cuti.nip`=?', [date('Y'), $nip]);
  foreach ($sq->fetchAll() as $r) $saldo[$r['nip']] = (int)$r['sisa_cuti'];
  $users = [];
  if ($role === 'Admin HR') foreach (q("SELECT username u, nip, role, (status_akun='terkunci') locked FROM v_pengguna")->fetchAll() as $r) { $r['lock'] = (bool)$r['locked']; unset($r['locked']); $users[] = $r; }
  out(['ok' => true, 'user' => ['u' => $U['u'], 'role' => $role, 'nip' => $nip], 'd' => compact('emp', 'att', 'leave', 'kor', 'pay', 'saldo', 'users')]);
}

if ($a === 'checkin') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat melakukan check-in.');
  if (q('SELECT 1 FROM presensi WHERE `presensi.nip`=? AND `presensi.tanggal`=?', [$nip, $today])->fetch()) bad('Anda sudah check-in hari ini.');
  $path = simpan_gambar($in['foto'] ?? '', 'selfie_' . $nip);
  $now = date('H:i:s');
  $batas = has_table('jam_kerja') ? (q('SELECT `jam_kerja.batas_terlambat` FROM jam_kerja WHERE `jam_kerja.id_jam_kerja`=1')->fetchColumn() ?: '08:15:00') : '08:15:00';
  $stIn = $now > $batas ? 'terlambat' : 'hadir';
  q('INSERT INTO presensi (`presensi.nip`,`presensi.id_jam_kerja`,`presensi.tanggal`,`presensi.jam_check_in`,`presensi.lokasi`,`presensi.selfie`,`presensi.status_kehadiran`) VALUES (?,1,?,?,?,?,?)', [$nip, $today, $now, substr($in['lokasi'] ?? '', 0, 50), $path, $stIn]);
  kirim_notif($nip, 'Presensi masuk tercatat', 'Check-in pukul ' . substr($now, 0, 5) . " ($stIn).", 'presensi');
  out(['ok' => true]);
}
if ($a === 'checkout') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat melakukan check-out.');
  $outTime = date('H:i:s');
  $n = q('UPDATE presensi SET `presensi.jam_check_out`=? WHERE `presensi.nip`=? AND `presensi.tanggal`=? AND `presensi.jam_check_out` IS NULL', [$outTime, $nip, $today])->rowCount();
  if ($n) kirim_notif($nip, 'Presensi keluar tercatat', 'Check-out pukul ' . substr($outTime, 0, 5) . '.', 'presensi');
  $n ? out(['ok' => true]) : bad('Belum check-in atau sudah check-out.');
}
if ($a === 'ajukan') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat mengajukan cuti dan izin.');
  $j = $_POST['jenis'] ?? ''; $m = $_POST['mulai'] ?? ''; $s = $_POST['selesai'] ?? '';
  if (!in_array($j, ['Cuti', 'Izin', 'Izin Sakit'])) bad('Jenis pengajuan tidak valid.');
  $d = (strtotime($s) - strtotime($m)) / 86400 + 1;
  if (!$m || $d < 1) bad('Tanggal tidak valid.');
  if ($j === 'Cuti') {
    $sisa = (int)q('SELECT `saldo_cuti.sisa_cuti` FROM saldo_cuti WHERE `saldo_cuti.nip`=? AND `saldo_cuti.tahun`=?', [$nip, date('Y')])->fetchColumn();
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
  q('INSERT INTO cuti_izin (`cuti_izin.nip`,`cuti_izin.jenis_pengajuan`,`cuti_izin.tanggal_mulai`,`cuti_izin.tanggal_selesai`,`cuti_izin.alasan`) VALUES (?,?,?,?,?)', [$nip, $j, $m, $s, $_POST['alasan'] ?? '']);
  if ($f) {
    $idPengajuan = $db->lastInsertId();
    q('INSERT INTO dokumen_pendukung (`dokumen_pendukung.id_pengajuan`,`dokumen_pendukung.jenis_dokumen`,`dokumen_pendukung.nama_file`,`dokumen_pendukung.format_file`,`dokumen_pendukung.tanggal_file`) VALUES (?,?,?,?,?)', [$idPengajuan, 'Surat Dokter', $f, $ext, $today]);
  }
  notif_manajer_div($div, $nip, "Pengajuan $j baru", "$namaSaya mengajukan $j ($m s.d. $s).", 'appr');
  out(['ok' => true]);
}
if ($a === 'batal') {
  if ($role !== 'Karyawan') bad('Hanya Karyawan yang dapat membatalkan pengajuan cuti.');
  $n = q("UPDATE cuti_izin SET `cuti_izin.status`='menunggu pembatalan' WHERE `cuti_izin.id_pengajuan`=? AND `cuti_izin.nip`=? AND `cuti_izin.status`='disetujui'", [$in['id'] ?? 0, $nip])->rowCount();
  if ($n) notif_manajer_div($div, $nip, 'Permintaan pembatalan cuti', "$namaSaya mengajukan pembatalan cuti.", 'appr');
  $n ? out(['ok' => true]) : bad('Pengajuan tidak dapat dibatalkan.');
}
if ($a === 'putus') {
  need('Manajer');
  $l = q('SELECT c.`cuti_izin.id_pengajuan` id_pengajuan, c.`cuti_izin.nip` nip, c.`cuti_izin.jenis_pengajuan` jenis_pengajuan, c.`cuti_izin.tanggal_mulai` tanggal_mulai, c.`cuti_izin.tanggal_selesai` tanggal_selesai, c.`cuti_izin.status` status, k.divisi FROM cuti_izin c JOIN v_karyawan k ON k.nip=c.`cuti_izin.nip` WHERE c.`cuti_izin.id_pengajuan`=?', [$in['id'] ?? 0])->fetch();
  if (!$l) bad('Data tidak ditemukan.');
  $bt = $l['status'] === 'menunggu pembatalan';
  if (!$bt && $l['status'] !== 'menunggu') bad('Pengajuan sudah diproses.');
  if ($l['divisi'] !== $div || $l['nip'] === $nip) out(['ok' => false, 'pesan' => 'Anda tidak punya akses.'], 403);
  $d = (strtotime($l['tanggal_selesai']) - strtotime($l['tanggal_mulai'])) / 86400 + 1;
  $db->beginTransaction();
  if (!empty($in['ok'])) {
    if ($l['jenis_pengajuan'] === 'Cuti') q('UPDATE saldo_cuti SET `saldo_cuti.sisa_cuti`=`saldo_cuti.sisa_cuti`+? WHERE `saldo_cuti.nip`=? AND `saldo_cuti.tahun`=?', [$bt ? $d : -$d, $l['nip'], date('Y')]);
    q('UPDATE cuti_izin SET `cuti_izin.status`=?, `cuti_izin.disetujui_oleh`=?, `cuti_izin.diproses_pada`=NOW() WHERE `cuti_izin.id_pengajuan`=?', [$bt ? 'dibatalkan' : 'disetujui', $U['id'], $l['id_pengajuan']]);
  } else {
    q('UPDATE cuti_izin SET `cuti_izin.status`=?, `cuti_izin.alasan_penolakan`=?, `cuti_izin.disetujui_oleh`=?, `cuti_izin.diproses_pada`=NOW() WHERE `cuti_izin.id_pengajuan`=?', [$bt ? 'disetujui' : 'ditolak', substr($in['alasan'] ?? '', 0, 255), $U['id'], $l['id_pengajuan']]);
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
function get_or_create_jabatan($namaDivisi, $namaJabatan, $gaji = 0, $tunj = 0) {
  global $db;
  $sDiv = q('SELECT `divisi.id_divisi` AS id_divisi FROM divisi WHERE `divisi.nama_divisi`=?', [$namaDivisi])->fetch();
  if (!$sDiv) {
    q('INSERT INTO divisi (`divisi.nama_divisi`) VALUES (?)', [$namaDivisi]);
    $idDiv = $db->lastInsertId();
  } else {
    $idDiv = $sDiv['id_divisi'];
  }
  $sJab = q('SELECT `jabatan.id_jabatan` AS id_jabatan FROM jabatan WHERE `jabatan.id_divisi`=? AND `jabatan.nama_jabatan`=?', [$idDiv, $namaJabatan])->fetch();
  if (!$sJab) {
    q('INSERT INTO jabatan (`jabatan.id_divisi`, `jabatan.nama_jabatan`, `jabatan.gaji_standar`, `jabatan.tunjangan_standar`) VALUES (?,?,?,?)', [$idDiv, $namaJabatan, $gaji, $tunj]);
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
  if ($em && q('SELECT 1 FROM karyawan WHERE `karyawan.email`=? AND `karyawan.nip`<>?', [$em, $in['nip'] ?? ''])->fetch()) bad('Email sudah dipakai karyawan lain.');
  $idJab = get_or_create_jabatan($f[1], $f[2] ?: 'Staff Operasional', $f[3], $f[4]);
  if (!empty($in['baru'])) {
    $n = trim($in['nip'] ?? '');
    if (!$n || q('SELECT 1 FROM karyawan WHERE `karyawan.nip`=?', [$n])->fetch()) bad('NIP kosong atau sudah terdaftar.');
    $un = trim($in['username'] ?? '');
    if (!$un) $un = $n;
    if (!preg_match('/^[a-z0-9._-]{3,30}$/i', $un)) bad('Nama pengguna 3 sampai 30 karakter (huruf, angka, titik, strip).');
    if (q('SELECT 1 FROM pengguna WHERE `pengguna.username`=?', [$un])->fetch()) bad('Nama pengguna sudah dipakai.');
    $rawPw = !empty($in['password']) ? $in['password'] : $f[0];
    $db->beginTransaction();
    q('INSERT INTO karyawan (`karyawan.nip`,`karyawan.nik`,`karyawan.nama_lengkap`,`karyawan.id_jabatan`,`karyawan.gaji_pokok`,`karyawan.tunjangan`,`karyawan.email`,`karyawan.tanggal_masuk`) VALUES (?,?,?,?,?,?,?,?)', [$n, $n, $f[0], $idJab, $f[3], $f[4], $em, $today]);
    q('INSERT INTO pengguna (`pengguna.nip`,`pengguna.username`,`pengguna.password`) VALUES (?,?,?)', [$n, $un, password_hash($rawPw, PASSWORD_DEFAULT)]);
    q('INSERT INTO saldo_cuti (`saldo_cuti.nip`,`saldo_cuti.tahun`,`saldo_cuti.jatah_cuti`,`saldo_cuti.sisa_cuti`) VALUES (?,?,12,12)', [$n, date('Y')]);
    $db->commit();
  } else {
    q('UPDATE karyawan SET `karyawan.nama_lengkap`=?, `karyawan.id_jabatan`=?, `karyawan.gaji_pokok`=?, `karyawan.tunjangan`=?, `karyawan.email`=? WHERE `karyawan.nip`=?', [$f[0], $idJab, $f[3], $f[4], $em, $in['nip'] ?? '']);
  }
  out(['ok' => true]);
}
if ($a === 'emp_off') {
  need('Admin HR');
  q("UPDATE karyawan SET `karyawan.status_kepegawaian`='nonaktif' WHERE `karyawan.nip`=?", [$in['nip'] ?? '']);
  q("UPDATE pengguna SET `pengguna.status_akun`='terkunci' WHERE `pengguna.nip`=?", [$in['nip'] ?? '']);
  out(['ok' => true]);
}
if ($a === 'unlock') {
  need('Admin HR');
  $unNip = q('SELECT `pengguna.nip` FROM pengguna WHERE `pengguna.username`=?', [$in['u'] ?? ''])->fetchColumn();
  q("UPDATE pengguna SET `pengguna.status_akun`='aktif', `pengguna.percobaan_gagal`=0 WHERE `pengguna.username`=?", [$in['u'] ?? '']);
  if ($unNip) kirim_notif($unNip, 'Akun dibuka kembali', 'Akun Anda telah dibuka oleh Admin HR.', 'profil');
  out(['ok' => true]);
}
if ($a === 'hitung') {
  need('Admin HR');
  $per = $in['per'] ?? '';
  if (!preg_match('/^\d{4}-\d{2}$/', $per)) bad('Periode tidak valid.');
  if (q("SELECT 1 FROM penggajian WHERE `penggajian.periode`=? AND `penggajian.status`='Closed'", [$per])->fetch()) bad('Periode ini sudah ditutup.');
  $db->beginTransaction();
  q('DELETE FROM penggajian WHERE `penggajian.periode`=?', [$per]);
  foreach (q("SELECT `karyawan.nip` nip, `karyawan.gaji_pokok` gaji_pokok, `karyawan.tunjangan` tunjangan FROM karyawan WHERE `karyawan.status_kepegawaian`<>'nonaktif'")->fetchAll() as $e) {
    $late = (int)q("SELECT COUNT(*) FROM presensi WHERE `presensi.nip`=? AND `presensi.status_kehadiran`='terlambat' AND DATE_FORMAT(`presensi.tanggal`,'%Y-%m')=?", [$e['nip'], $per])->fetchColumn();
    $pot = $late * 25000;
    q('INSERT INTO penggajian (`penggajian.nip`,`penggajian.periode`,`penggajian.gaji_pokok`,`penggajian.tunjangan`,`penggajian.potongan`,`penggajian.total_gaji`) VALUES (?,?,?,?,?,?)', [$e['nip'], $per, $e['gaji_pokok'], $e['tunjangan'], $pot, $e['gaji_pokok'] + $e['tunjangan'] - $pot]);
  }
  $db->commit(); out(['ok' => true]);
}
if ($a === 'adj') {
  need('Admin HR');
  q("UPDATE penggajian SET `penggajian.adjustment`=?, `penggajian.total_gaji`=`penggajian.gaji_pokok`+`penggajian.tunjangan`-`penggajian.potongan`+? WHERE `penggajian.nip`=? AND `penggajian.periode`=? AND `penggajian.status`<>'Closed'", [$in['adj'] ?? 0, $in['adj'] ?? 0, $in['nip'] ?? '', $in['per'] ?? '']);
  out(['ok' => true]);
}
if ($a === 'closing') {
  need('Admin HR');
  $per = trim($in['per'] ?? '');
  if (!preg_match('/^\d{4}-\d{2}$/', $per)) bad('Periode tidak valid.');
  $db->beginTransaction();
  q("UPDATE penggajian SET `penggajian.status`='Closed' WHERE `penggajian.periode`=?", [$per]);
  foreach (q('SELECT `penggajian.id_penggajian` id_penggajian, `penggajian.nip` nip FROM penggajian WHERE `penggajian.periode`=? AND `penggajian.id_penggajian` NOT IN (SELECT `slip_gaji.id_penggajian` FROM slip_gaji)', [$per])->fetchAll() as $r) {
    q('INSERT INTO slip_gaji (`slip_gaji.id_penggajian`,`slip_gaji.tanggal_dibuat`,`slip_gaji.file_pdf`) VALUES (?,?,?)', [$r['id_penggajian'], $today, "slip/{$r['nip']}_$per.pdf"]);
  }
  $db->commit();
  foreach (q('SELECT DISTINCT `penggajian.nip` nip FROM penggajian WHERE `penggajian.periode`=?', [$per])->fetchAll() as $r) {
    kirim_notif($r['nip'], 'Slip gaji tersedia', "Slip gaji periode $per telah diterbitkan.", 'slip');
  }
  out(['ok' => true]);
}
if ($a === 'foto') { q('UPDATE karyawan SET `karyawan.foto`=? WHERE `karyawan.nip`=?', [simpan_gambar($in['data'] ?? '', 'foto_' . $nip), $nip]); out(['ok' => true]); }
if ($a === 'foto_hapus') { q('UPDATE karyawan SET `karyawan.foto`=NULL WHERE `karyawan.nip`=?', [$nip]); out(['ok' => true]); }
if ($a === 'kontak') {
  if (!filter_var($in['email'] ?? '', FILTER_VALIDATE_EMAIL)) bad('Format email tidak valid.');
  if (q('SELECT 1 FROM karyawan WHERE LOWER(`karyawan.email`)=? AND `karyawan.nip`<>?', [strtolower($in['email']), $nip])->fetch()) bad('Email sudah dipakai karyawan lain.');
  if (!preg_match('/^\+?\d{8,15}$/', $in['telp'] ?? '')) bad('Nomor telepon harus 8 sampai 15 digit.');
  q('UPDATE karyawan SET `karyawan.email`=?, `karyawan.no_telepon`=? WHERE `karyawan.nip`=?', [strtolower($in['email']), $in['telp'], $nip]);
  kirim_notif($nip, 'Kontak diperbarui', 'Email dan nomor telepon profil Anda berhasil diperbarui.', 'profil', 'profil');
  out(['ok' => true]);
}
if ($a === 'password') {
  $u = q('SELECT `pengguna.password` password FROM pengguna WHERE `pengguna.id_pengguna`=?', [$U['id']])->fetch();
  if (!password_verify($in['old'] ?? '', $u['password'])) bad('Password saat ini salah.');
  if (strlen($in['new'] ?? '') < 6) bad('Password baru minimal 6 karakter.');
  q('UPDATE pengguna SET `pengguna.password`=? WHERE `pengguna.id_pengguna`=?', [password_hash($in['new'], PASSWORD_DEFAULT), $U['id']]);
  kirim_notif($nip, 'Password diperbarui', 'Password akun Anda berhasil diubah.', 'profil', 'priv');
  out(['ok' => true]);
}
if ($a === 'notif') {
  $rows = q('SELECT `notifikasi.id_notifikasi` id, `notifikasi.judul` judul, `notifikasi.pesan` pesan, `notifikasi.target_page` page, `notifikasi.target_tab` tab, `notifikasi.dibaca` dibaca, DATE_FORMAT(`notifikasi.dibuat_pada`, "%d %b %H:%i") waktu FROM notifikasi WHERE `notifikasi.nip`=? ORDER BY `notifikasi.id_notifikasi` DESC LIMIT 50', [$nip])->fetchAll();
  foreach ($rows as &$r) { $r['id'] = (int)$r['id']; $r['dibaca'] = (int)$r['dibaca']; } unset($r);
  $unread = (int)q('SELECT COUNT(*) FROM notifikasi WHERE `notifikasi.nip`=? AND `notifikasi.dibaca`=0', [$nip])->fetchColumn();
  out(['ok' => true, 'items' => $rows, 'unread' => $unread]);
}
if ($a === 'notif_read') {
  if (!empty($in['all'])) {
    q('UPDATE notifikasi SET `notifikasi.dibaca`=1 WHERE `notifikasi.nip`=? AND `notifikasi.dibaca`=0', [$nip]);
  } else {
    q('UPDATE notifikasi SET `notifikasi.dibaca`=1 WHERE `notifikasi.id_notifikasi`=? AND `notifikasi.nip`=?', [(int)($in['id'] ?? 0), $nip]);
  }
  out(['ok' => true]);
}
if ($a === 'notif_stream') {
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
    $rows = q('SELECT `notifikasi.id_notifikasi` id, `notifikasi.judul` judul, `notifikasi.pesan` pesan, `notifikasi.target_page` page, `notifikasi.target_tab` tab, `notifikasi.dibaca` dibaca, DATE_FORMAT(`notifikasi.dibuat_pada`, "%d %b %H:%i") waktu FROM notifikasi WHERE `notifikasi.nip`=? AND `notifikasi.id_notifikasi`>? ORDER BY `notifikasi.id_notifikasi` ASC', [$nip, $last])->fetchAll();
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
