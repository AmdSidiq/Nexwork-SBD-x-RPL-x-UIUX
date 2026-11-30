<?php
// Pengaturan koneksi dibaca dari environment (docker compose). Nilai bawaan untuk pengembangan lokal.
$h = getenv('DB_HOST') ?: 'db';
$n = getenv('DB_NAME') ?: 'nexwork';
$u = getenv('DB_USER') ?: 'root';
$p = getenv('DB_PASS') !== false ? getenv('DB_PASS') : 'root';
$db = new PDO("mysql:host=$h;dbname=$n;charset=utf8mb4", $u, $p, [
  PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
  PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);
