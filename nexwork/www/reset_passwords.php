<?php
/**
 * Script darurat untuk reset password semua pengguna.
 * Password di-set ke nama lengkap karyawan masing-masing.
 * Akses: http://localhost:8000/reset_passwords.php
 * HAPUS file ini setelah selesai!
 */
require __DIR__ . '/koneksi.php';
header('Content-Type: text/plain; charset=utf-8');

$users = $db->query('SELECT p.nip, k.nama_lengkap FROM pengguna p JOIN karyawan k ON k.nip=p.nip')->fetchAll();
foreach ($users as $u) {
  $hash = password_hash($u['nama_lengkap'], PASSWORD_DEFAULT);
  $db->prepare('UPDATE pengguna SET password=?, percobaan_gagal=0, status_akun="aktif" WHERE nip=?')
     ->execute([$hash, $u['nip']]);
  echo "NIP {$u['nip']} ({$u['nama_lengkap']}): password di-reset ke nama lengkap\n";
}
echo "\nSelesai. Password semua user = nama lengkap masing-masing.\n";
echo "Login contoh: rina@nexwork.id / Rina Wulandari\n";
echo "\n⚠ HAPUS file reset_passwords.php setelah selesai!\n";
