DROP DATABASE IF EXISTS nexwork;
CREATE DATABASE nexwork CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE nexwork;

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+07:00";

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

-- 1. Tabel `divisi`
CREATE TABLE `divisi` (
  `id_divisi` smallint UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama_divisi` varchar(50) NOT NULL,
  `keterangan` varchar(150) DEFAULT NULL,
  PRIMARY KEY (`id_divisi`),
  UNIQUE KEY `uq_divisi_nama` (`nama_divisi`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `divisi` (`id_divisi`, `nama_divisi`, `keterangan`) VALUES
(1, 'HR', 'Human Resources & Kepegawaian'),
(2, 'Teknologi', 'Teknologi Informasi & Rekayasa Perangkat Lunak'),
(3, 'Keuangan', 'Keuangan & Akuntansi'),
(4, 'Pemasaran', 'Pemasaran Digital & Komunikasi'),
(5, 'Operasional', 'Operasional Harian & Logistik'),
(6, 'Produk', 'Manajemen Produk & Riset UX'),
(7, 'Pengocok', NULL);

-- 2. Tabel `jabatan`
CREATE TABLE `jabatan` (
  `id_jabatan` smallint UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_divisi` smallint UNSIGNED NOT NULL,
  `nama_jabatan` varchar(60) NOT NULL,
  `gaji_standar` decimal(12,2) NOT NULL DEFAULT '0.00',
  `tunjangan_standar` decimal(12,2) NOT NULL DEFAULT '0.00',
  PRIMARY KEY (`id_jabatan`),
  UNIQUE KEY `uq_jabatan_divisi` (`id_divisi`, `nama_jabatan`),
  CONSTRAINT `fk_jabatan_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `jabatan` (`id_jabatan`, `id_divisi`, `nama_jabatan`, `gaji_standar`, `tunjangan_standar`) VALUES
(1, 1, 'Admin HR', 8500000.00, 1200000.00),
(2, 1, 'Staf HR', 6500000.00, 600000.00),
(3, 2, 'Manajer Teknologi', 12000000.00, 2000000.00),
(4, 2, 'Frontend Developer', 7500000.00, 900000.00),
(5, 2, 'Backend Developer', 7800000.00, 900000.00),
(6, 3, 'Staf Keuangan', 6800000.00, 700000.00),
(8, 1, 'Spesialis Rekrutmen', 6800000.00, 750000.00),
(9, 2, 'UI/UX Designer', 7500000.00, 900000.00),
(10, 2, 'QA Engineer', 7200000.00, 800000.00),
(11, 2, 'DevOps Engineer', 9000000.00, 1200000.00),
(12, 2, 'Data Analyst', 8000000.00, 1000000.00),
(13, 3, 'Akuntan Senior', 8200000.00, 1000000.00),
(14, 4, 'Manajer Pemasaran', 11000000.00, 1800000.00),
(15, 4, 'Digital Marketer', 6800000.00, 750000.00),
(16, 5, 'Koordinator Operasional', 7500000.00, 850000.00),
(17, 6, 'Product Manager', 11500000.00, 1900000.00),
(18, 7, 'ob', 2000.00, 0.00);

-- 3. Tabel `karyawan`
CREATE TABLE `karyawan` (
  `nip` varchar(16) NOT NULL,
  `nik` varchar(16) DEFAULT NULL,
  `npwp` varchar(20) DEFAULT NULL,
  `nama_lengkap` varchar(100) NOT NULL,
  `email` varchar(100) DEFAULT NULL,
  `no_telepon` varchar(15) DEFAULT NULL,
  `id_jabatan` smallint UNSIGNED NOT NULL,
  `nip_atasan` varchar(16) DEFAULT NULL,
  `tanggal_masuk` date NOT NULL,
  `status_kepegawaian` enum('tetap','kontrak','magang','nonaktif') NOT NULL DEFAULT 'kontrak',
  `gaji_pokok` decimal(12,2) NOT NULL DEFAULT '0.00',
  `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `foto` varchar(150) DEFAULT NULL,
  PRIMARY KEY (`nip`),
  UNIQUE KEY `uq_karyawan_nik` (`nik`),
  UNIQUE KEY `uq_karyawan_npwp` (`npwp`),
  UNIQUE KEY `uq_karyawan_email` (`email`),
  KEY `idx_karyawan_jabatan` (`id_jabatan`),
  KEY `idx_karyawan_atasan` (`nip_atasan`),
  CONSTRAINT `fk_karyawan_jabatan` FOREIGN KEY (`id_jabatan`) REFERENCES `jabatan` (`id_jabatan`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_karyawan_atasan` FOREIGN KEY (`nip_atasan`) REFERENCES `karyawan` (`nip`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `karyawan` (`nip`, `nik`, `npwp`, `nama_lengkap`, `email`, `no_telepon`, `id_jabatan`, `nip_atasan`, `tanggal_masuk`, `status_kepegawaian`, `gaji_pokok`, `tunjangan`, `foto`) VALUES
('1001', '3201000000000001', NULL, 'Rina Wulandari', 'rina@nexwork.id', '081234000001', 1, NULL, '2022-01-10', 'tetap', 8500000.00, 1200000.00, NULL),
('1002', '3201000000000002', NULL, 'Dimas Prakoso', 'dimas@nexwork.id', '081234000002', 3, NULL, '2022-03-01', 'tetap', 12000000.00, 2000000.00, NULL),
('1003', '3201000000000003', NULL, 'Sari Anggraini', 'sari@nexwork.id', '081234000003', 4, '1002', '2023-05-01', 'tetap', 7500000.00, 900000.00, NULL),
('1004', '3201000000000004', '09.254.294.3-407.004', 'Bagas Pratama', 'bagas@nexwork.id', '081234000004', 5, '1002', '2023-06-01', 'kontrak', 7800000.00, 900000.00, NULL),
('1005', '3201000000000005', '09.254.294.3-407.005', 'Putri Maharani', 'putri@nexwork.id', '081234000005', 6, NULL, '2024-01-15', 'kontrak', 6800000.00, 700000.00, NULL),
('1006', '3201000000000006', NULL, 'Andi Saputra', 'andi@nexwork.id', '081234000006', 2, '1001', '2024-02-01', 'magang', 6500000.00, 600000.00, NULL),
('1007', '3201000000000007', '09.254.294.3-407.007', 'Nadia Kusuma', 'nadia@nexwork.id', '081234000007', 9, '1002', '2023-07-10', 'tetap', 7500000.00, 900000.00, NULL),
('1008', '3201000000000008', '09.254.294.3-407.008', 'Reza Mahendra', 'reza@nexwork.id', '081234000008', 10, '1002', '2023-08-15', 'tetap', 7200000.00, 800000.00, NULL),
('1009', '3201000000000009', '09.254.294.3-407.009', 'Fajar Nugroho', 'fajar@nexwork.id', '081234000009', 11, '1002', '2023-09-01', 'tetap', 9000000.00, 1200000.00, NULL),
('1010', '3201000000000010', '09.254.294.3-407.010', 'Dewi Lestari', 'dewi@nexwork.id', '081234000010', 12, '1002', '2024-03-11', 'kontrak', 8000000.00, 1000000.00, NULL),
('1011', '3201000000000011', '09.254.294.3-407.011', 'Hendra Wijaya', 'hendra@nexwork.id', '081234000011', 13, NULL, '2022-11-20', 'tetap', 8200000.00, 1000000.00, NULL),
('1012', '3201000000000012', '09.254.294.3-407.012', 'Citra Ayu', 'citra@nexwork.id', '081234000012', 8, '1001', '2024-04-05', 'kontrak', 6800000.00, 750000.00, NULL),
('1013', '3201000000000013', '09.254.294.3-407.013', 'Bayu Setiawan', 'bayu@nexwork.id', '081234000013', 14, NULL, '2022-05-12', 'tetap', 11000000.00, 1800000.00, NULL),
('1014', '3201000000000014', '09.254.294.3-407.014', 'Larasati Putri', 'larasati@nexwork.id', '081234000014', 15, '1013', '2024-05-20', 'kontrak', 6800000.00, 750000.00, NULL),
('1015', '3201000000000015', '09.254.294.3-407.015', 'Rizky Ramadhan', 'rizky@nexwork.id', '081234000015', 16, NULL, '2023-01-18', 'tetap', 7500000.00, 850000.00, NULL),
('1016', '3201000000000016', '09.254.294.3-407.016', 'Tania Permata', 'tania@nexwork.id', '081234000016', 17, NULL, '2022-08-08', 'tetap', 11500000.00, 1900000.00, NULL),
('1017', '3201000000000017', NULL, 'Ilham Akbar', 'ilham@nexwork.id', '081234000017', 4, '1002', '2024-06-01', 'magang', 6200000.00, 500000.00, NULL),
('1018', '3201000000000018', '09.254.294.3-407.018', 'Sinta Dewi', 'sinta@nexwork.id', '081234000018', 5, '1002', '2024-07-15', 'kontrak', 7800000.00, 900000.00, NULL),
('234234452', '234234452', NULL, 'alwise', 'alwisesipengocok@gmail.com', NULL, 18, NULL, '2026-12-03', 'kontrak', 2000.00, 0.00, NULL);

-- 4. Tabel `rekening_karyawan`
CREATE TABLE `rekening_karyawan` (
  `id_rekening` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `nama_bank` varchar(30) NOT NULL,
  `no_rekening` varchar(25) NOT NULL,
  `nama_pemilik` varchar(100) NOT NULL,
  PRIMARY KEY (`id_rekening`),
  UNIQUE KEY `uq_rekening_nip` (`nip`),
  UNIQUE KEY `uq_rekening_nomor` (`no_rekening`),
  CONSTRAINT `fk_rekening_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rekening_karyawan` (`id_rekening`, `nip`, `nama_bank`, `no_rekening`, `nama_pemilik`) VALUES
(1, '1001', 'BCA', '1230000001', 'Rina Wulandari'),
(2, '1002', 'BCA', '1230000002', 'Dimas Prakoso'),
(3, '1003', 'BCA', '1230000003', 'Sari Anggraini'),
(4, '1004', 'Mandiri', '1230000004', 'Bagas Pratama'),
(5, '1005', 'BNI', '1230000005', 'Putri Maharani'),
(6, '1006', 'BRI', '1230000006', 'Andi Saputra'),
(7, '1007', 'BCA', '1230000007', 'Nadia Kusuma'),
(8, '1008', 'Mandiri', '1230000008', 'Reza Mahendra'),
(9, '1009', 'BCA', '1230000009', 'Fajar Nugroho'),
(10, '1010', 'BNI', '1230000010', 'Dewi Lestari'),
(11, '1011', 'BCA', '1230000011', 'Hendra Wijaya'),
(12, '1012', 'BRI', '1230000012', 'Citra Ayu'),
(13, '1013', 'Mandiri', '1230000013', 'Bayu Setiawan'),
(14, '1014', 'BCA', '1230000014', 'Larasati Putri'),
(15, '1015', 'BNI', '1230000015', 'Rizky Ramadhan'),
(16, '1016', 'BCA', '1230000016', 'Tania Permata'),
(17, '1017', 'BRI', '1230000017', 'Ilham Akbar'),
(18, '1018', 'Mandiri', '1230000018', 'Sinta Dewi');

-- 5. Tabel `pengguna`
CREATE TABLE `pengguna` (
  `id_pengguna` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `username` varchar(30) NOT NULL,
  `password` varchar(255) NOT NULL,
  `status_akun` enum('aktif','terkunci') NOT NULL DEFAULT 'aktif',
  `percobaan_gagal` tinyint UNSIGNED NOT NULL DEFAULT '0',
  PRIMARY KEY (`id_pengguna`),
  UNIQUE KEY `uq_pengguna_nip` (`nip`),
  UNIQUE KEY `uq_pengguna_username` (`username`),
  CONSTRAINT `fk_pengguna_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `pengguna` (`id_pengguna`, `nip`, `username`, `password`, `status_akun`, `percobaan_gagal`) VALUES
(1, '1001', 'admin', '$2y$10$RkUavkMaNaoB06FZgNuGEu/fY8BmMsNdSCKwNDLD20TbjqZ.B1ety', 'aktif', 0),
(2, '1002', 'manajer', '$2y$10$izQgHcA2zSIhSApJF9N20Oxl2Y4HQCtAKSv0wkKHwlEcw2ktcp3Ju', 'aktif', 0),
(3, '1003', 'karyawan', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'aktif', 0),
(6, '1004', 'bagas', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(7, '1005', 'putri', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(8, '1006', 'andi', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(9, '1007', 'nadia', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(10, '1008', 'reza', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(11, '1009', 'fajar', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(12, '1010', 'dewi', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(13, '1011', 'hendra', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(14, '1012', 'citra', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(15, '1013', 'bayu', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(16, '1014', 'larasati', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(17, '1015', 'rizky', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(18, '1016', 'tania', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(19, '1017', 'ilham', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(20, '1018', 'sinta', '$2y$10$0k6HubK1bR4BMvrHFlspE.Syu9ghicWD8RH/eAsrlOxdMhgt3Cj4u', 'aktif', 0),
(21, '234234452', '234234452', '$2y$10$/X7oS2nwwRAUVRO6ohWj/eoFCc5UuEr2kMogjS2qyCA.f3I8suFvW', 'aktif', 0);

-- 6. Tabel Role Terpisah
CREATE TABLE `admin_hr` (
  `id_admin` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_pengguna` int UNSIGNED NOT NULL,
  `tingkat_akses` varchar(30) NOT NULL DEFAULT 'Super Admin',
  `keterangan` varchar(120) DEFAULT 'Administrator HR & Kepegawaian',
  PRIMARY KEY (`id_admin`),
  UNIQUE KEY `uq_admin_pengguna` (`id_pengguna`),
  CONSTRAINT `fk_admin_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `admin_hr` (`id_admin`, `id_pengguna`, `tingkat_akses`, `keterangan`) VALUES
(1, 1, 'Super Admin', 'Administrator HR');

CREATE TABLE `manajer` (
  `id_manajer` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_pengguna` int UNSIGNED NOT NULL,
  `id_divisi` smallint UNSIGNED NOT NULL,
  `keterangan` varchar(120) DEFAULT 'Manajer Divisi',
  PRIMARY KEY (`id_manajer`),
  UNIQUE KEY `uq_manajer_pengguna` (`id_pengguna`),
  KEY `idx_manajer_divisi` (`id_divisi`),
  CONSTRAINT `fk_manajer_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_manajer_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `manajer` (`id_manajer`, `id_pengguna`, `id_divisi`, `keterangan`) VALUES
(1, 2, 2, 'Manajer Divisi Teknologi'),
(2, 15, 4, 'Manajer Divisi Pemasaran');

-- 7. Tabel `jam_kerja`
CREATE TABLE `jam_kerja` (
  `id_jam_kerja` tinyint UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama_shift` varchar(30) NOT NULL,
  `jam_masuk` time NOT NULL,
  `jam_pulang` time NOT NULL,
  `batas_terlambat` time NOT NULL,
  `keterangan` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`id_jam_kerja`),
  UNIQUE KEY `uq_jam_kerja_nama` (`nama_shift`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `jam_kerja` (`id_jam_kerja`, `nama_shift`, `jam_masuk`, `jam_pulang`, `batas_terlambat`, `keterangan`) VALUES
(1, 'Reguler', '08:00:00', '17:00:00', '08:15:00', 'Jam kerja standar kantor');

-- 8. Tabel `presensi`
CREATE TABLE `presensi` (
  `id_presensi` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `id_jam_kerja` tinyint UNSIGNED NOT NULL DEFAULT '1',
  `tanggal` date NOT NULL,
  `jam_check_in` time DEFAULT NULL,
  `jam_check_out` time DEFAULT NULL,
  `lokasi` varchar(50) DEFAULT NULL,
  `selfie` varchar(150) DEFAULT NULL,
  `status_kehadiran` enum('hadir','terlambat','alpha') NOT NULL DEFAULT 'hadir',
  PRIMARY KEY (`id_presensi`),
  UNIQUE KEY `uq_presensi_nip_tanggal` (`nip`, `tanggal`),
  KEY `idx_presensi_jam_kerja` (`id_jam_kerja`),
  CONSTRAINT `fk_presensi_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_presensi_jam_kerja` FOREIGN KEY (`id_jam_kerja`) REFERENCES `jam_kerja` (`id_jam_kerja`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `presensi` (`id_presensi`, `nip`, `id_jam_kerja`, `tanggal`, `jam_check_in`, `jam_check_out`, `lokasi`, `selfie`, `status_kehadiran`) VALUES
(1, '1001', 1, '2026-10-22', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(2, '1001', 1, '2026-10-23', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(3, '1001', 1, '2026-10-24', '08:32:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(4, '1001', 1, '2026-10-25', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(5, '1001', 1, '2026-10-26', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(6, '1002', 1, '2026-10-22', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(7, '1002', 1, '2026-10-23', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(8, '1002', 1, '2026-10-24', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(9, '1002', 1, '2026-10-25', '08:32:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(10, '1002', 1, '2026-10-26', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(11, '1003', 1, '2026-10-22', '08:32:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(12, '1003', 1, '2026-10-23', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(13, '1003', 1, '2026-10-24', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(14, '1003', 1, '2026-10-25', '07:55:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(15, '1003', 1, '2026-10-26', '08:00:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(36, '1001', 1, '2026-10-30', '20:51:49', NULL, '-5.360733290964116,105.23252511802853', 'uploads/selfie_1001_20261030_205149.jpg', 'terlambat'),
(37, '1001', 1, '2026-11-18', '21:00:43', '21:01:10', '-5.360785188221708,105.23252883487298', 'uploads/selfie_1001_20261118_210043.jpg', 'terlambat'),
(38, '1004', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(39, '1005', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(40, '1006', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(41, '1007', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(42, '1008', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(43, '1009', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(44, '1010', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(45, '1011', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(46, '1012', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(47, '1013', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(48, '1014', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(49, '1015', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(50, '1016', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(51, '1017', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(52, '1018', 1, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', NULL, 'hadir'),
(53, '1004', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(54, '1005', 1, '2026-11-26', '08:25:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(55, '1006', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(56, '1007', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(57, '1008', 1, '2026-11-26', '08:25:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(58, '1009', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(59, '1010', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(60, '1011', 1, '2026-11-26', '08:25:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(61, '1012', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(62, '1013', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(63, '1014', 1, '2026-11-26', '08:25:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(64, '1015', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(65, '1016', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(66, '1017', 1, '2026-11-26', '08:25:00', '17:05:00', '-5.3646,105.2431', NULL, 'terlambat'),
(67, '1018', 1, '2026-11-26', '07:50:00', '17:05:00', '-5.3646,105.2431', NULL, 'hadir'),
(68, '1003', 1, '2026-12-01', '20:39:14', '20:39:31', '-5.3607969,105.2325705', 'uploads/selfie_1003_20261201_203914.jpg', 'terlambat');

-- 9. Tabel `saldo_cuti`
CREATE TABLE `saldo_cuti` (
  `id_saldo` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `tahun` smallint UNSIGNED NOT NULL,
  `jatah_cuti` tinyint UNSIGNED NOT NULL DEFAULT '12',
  `sisa_cuti` tinyint UNSIGNED NOT NULL DEFAULT '12',
  PRIMARY KEY (`id_saldo`),
  UNIQUE KEY `uq_saldo_nip_tahun` (`nip`, `tahun`),
  CONSTRAINT `fk_saldo_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `saldo_cuti` (`id_saldo`, `nip`, `tahun`, `jatah_cuti`, `sisa_cuti`) VALUES
(1, '1001', 2026, 12, 12),
(2, '1002', 2026, 12, 12),
(3, '1003', 2026, 12, 12),
(9, '1006', 2026, 12, 12),
(10, '1017', 2026, 12, 12),
(11, '1004', 2026, 12, 12),
(12, '1018', 2026, 12, 9),
(13, '1005', 2026, 12, 12),
(14, '1012', 2026, 12, 12),
(15, '1007', 2026, 12, 9),
(16, '1008', 2026, 12, 12),
(17, '1009', 2026, 12, 12),
(18, '1010', 2026, 12, 9),
(19, '1011', 2026, 12, 12),
(20, '1013', 2026, 12, 12),
(21, '1014', 2026, 12, 12),
(22, '1015', 2026, 12, 12),
(23, '1016', 2026, 12, 12),
(24, '234234452', 2026, 12, 12);

-- 10. Tabel `cuti_izin`
CREATE TABLE `cuti_izin` (
  `id_pengajuan` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `jenis_pengajuan` enum('Cuti','Izin','Izin Sakit') NOT NULL,
  `tanggal_mulai` date NOT NULL,
  `tanggal_selesai` date NOT NULL,
  `alasan` text,
  `status` enum('menunggu','disetujui','ditolak','menunggu pembatalan','dibatalkan') NOT NULL DEFAULT 'menunggu',
  `alasan_penolakan` varchar(255) DEFAULT NULL,
  `disetujui_oleh` int UNSIGNED DEFAULT NULL,
  `diproses_pada` datetime DEFAULT NULL,
  PRIMARY KEY (`id_pengajuan`),
  KEY `idx_cuti_nip` (`nip`),
  KEY `idx_cuti_approver` (`disetujui_oleh`),
  CONSTRAINT `fk_cuti_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_cuti_pengguna` FOREIGN KEY (`disetujui_oleh`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `cuti_izin` (`id_pengajuan`, `nip`, `jenis_pengajuan`, `tanggal_mulai`, `tanggal_selesai`, `alasan`, `status`, `alasan_penolakan`, `disetujui_oleh`, `diproses_pada`) VALUES
(1, '1003', 'Cuti', '2026-11-03', '2026-11-05', 'Acara keluarga', 'dibatalkan', 'lah katanya mau cuti', 2, '2026-12-01 15:26:00'),
(3, '1003', 'Cuti', '2026-11-06', '2026-11-08', 'cape kerja bos', 'dibatalkan', NULL, 2, '2026-12-01 15:26:00'),
(4, '1003', 'Cuti', '2026-11-04', '2026-11-08', 'mau healing', 'dibatalkan', NULL, 2, '2026-12-01 21:31:37'),
(5, '1003', 'Cuti', '2026-11-02', '2026-11-06', 'mau healing', 'menunggu pembatalan', NULL, 2, '2026-12-01 15:26:00'),
(6, '1002', 'Cuti', '2026-11-12', '2026-11-19', 'sibuk css', 'menunggu', NULL, NULL, NULL),
(7, '1003', 'Cuti', '2026-11-01', '2026-11-02', 'bingung', 'ditolak', 'ga ada cuti cuti. kerjaan kamu masih banyak.', 2, '2026-12-01 15:26:39'),
(8, '1003', 'Cuti', '2026-11-01', '2026-11-02', 'apa', 'menunggu pembatalan', NULL, 2, '2026-12-01 15:26:11'),
(9, '1003', 'Cuti', '2026-11-01', '2026-11-02', '1212', 'dibatalkan', NULL, 2, '2026-12-01 15:26:00'),
(10, '1002', 'Cuti', '2026-11-06', '2026-11-07', 'mau healing', 'menunggu', NULL, NULL, NULL),
(11, '1003', 'Cuti', '2026-12-01', '2026-12-02', 'Liburan', 'disetujui', NULL, 2, '2026-12-01 15:26:11'),
(12, '1007', 'Cuti', '2026-12-10', '2026-12-12', 'Liburan keluarga akhir tahun', 'disetujui', NULL, 2, '2026-12-01 15:26:10'),
(13, '1008', 'Izin', '2026-12-03', '2026-12-03', 'Perpanjang STNK kendaraan', 'disetujui', NULL, 2, '2026-12-01 15:26:10'),
(14, '1009', 'Izin Sakit', '2026-11-18', '2026-11-19', 'Demam tinggi', 'disetujui', NULL, 2, '2026-12-01 15:26:10'),
(15, '1010', 'Cuti', '2026-12-20', '2026-12-22', 'Pulang kampung', 'disetujui', NULL, 2, '2026-12-01 15:26:10'),
(16, '1011', 'Izin', '2026-11-28', '2026-11-28', 'Keperluan keluarga', 'disetujui', NULL, 1, '2026-12-01 15:26:10'),
(17, '1012', 'Cuti', '2026-12-15', '2026-12-16', 'Acara wisuda adik', 'menunggu', NULL, NULL, NULL),
(18, '1014', 'Izin Sakit', '2026-11-05', '2026-11-06', 'Migrain berat', 'disetujui', NULL, 15, '2026-12-01 15:26:10'),
(19, '1017', 'Izin', '2026-12-04', '2026-12-04', 'Bimbingan skripsi di kampus', 'disetujui', NULL, 2, '2026-12-01 15:26:10'),
(20, '1018', 'Cuti', '2026-12-24', '2026-12-26', 'Natal bersama keluarga', 'disetujui', NULL, 2, '2026-12-01 15:26:09');

-- 11. Tabel `dokumen_pendukung`
CREATE TABLE `dokumen_pendukung` (
  `id_dokumen` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_pengajuan` int UNSIGNED NOT NULL,
  `jenis_dokumen` varchar(50) NOT NULL,
  `nama_file` varchar(150) NOT NULL,
  `format_file` enum('pdf','jpg','jpeg','png') NOT NULL,
  `tanggal_file` date DEFAULT NULL,
  PRIMARY KEY (`id_dokumen`),
  KEY `idx_dokumen_pengajuan` (`id_pengajuan`),
  CONSTRAINT `fk_dokumen_cuti` FOREIGN KEY (`id_pengajuan`) REFERENCES `cuti_izin` (`id_pengajuan`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `dokumen_pendukung` (`id_dokumen`, `id_pengajuan`, `jenis_dokumen`, `nama_file`, `format_file`, `tanggal_file`) VALUES
(1, 14, 'Surat Dokter', 'surat_sakit_1009.pdf', 'pdf', '2026-11-18'),
(2, 18, 'Surat Dokter', 'surat_sakit_1014.jpg', 'jpg', '2026-11-05');

-- 12. Tabel `penggajian`
CREATE TABLE `penggajian` (
  `id_penggajian` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `periode` char(7) NOT NULL,
  `gaji_pokok` decimal(12,2) NOT NULL,
  `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `potongan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `adjustment` decimal(12,2) NOT NULL DEFAULT '0.00',
  `total_gaji` decimal(12,2) NOT NULL,
  `status` enum('draft','final','Closed') NOT NULL DEFAULT 'draft',
  PRIMARY KEY (`id_penggajian`),
  UNIQUE KEY `uq_penggajian_nip_periode` (`nip`, `periode`),
  CONSTRAINT `fk_penggajian_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `penggajian` (`id_penggajian`, `nip`, `periode`, `gaji_pokok`, `tunjangan`, `potongan`, `adjustment`, `total_gaji`, `status`) VALUES
(146, '1001', '2026-02', 8500000.00, 1200000.00, 0.00, 0.00, 9700000.00, 'Closed'),
(147, '1002', '2026-02', 12000000.00, 2000000.00, 0.00, 0.00, 14000000.00, 'Closed'),
(148, '1003', '2026-02', 7500000.00, 900000.00, 0.00, 0.00, 8400000.00, 'Closed'),
(149, '1004', '2026-02', 7800000.00, 900000.00, 0.00, 0.00, 8700000.00, 'Closed'),
(150, '1005', '2026-02', 6800000.00, 700000.00, 0.00, 0.00, 7500000.00, 'Closed'),
(151, '1006', '2026-02', 6500000.00, 600000.00, 0.00, 0.00, 7100000.00, 'Closed'),
(152, '1007', '2026-02', 7500000.00, 900000.00, 0.00, 0.00, 8400000.00, 'Closed'),
(153, '1008', '2026-02', 7200000.00, 800000.00, 0.00, 0.00, 8000000.00, 'Closed'),
(154, '1009', '2026-02', 9000000.00, 1200000.00, 0.00, 0.00, 10200000.00, 'Closed'),
(155, '1010', '2026-02', 8000000.00, 1000000.00, 0.00, 0.00, 9000000.00, 'Closed'),
(156, '1011', '2026-02', 8200000.00, 1000000.00, 0.00, 0.00, 9200000.00, 'Closed'),
(157, '1012', '2026-02', 6800000.00, 750000.00, 0.00, 0.00, 7550000.00, 'Closed'),
(158, '1013', '2026-02', 11000000.00, 1800000.00, 0.00, 0.00, 12800000.00, 'Closed'),
(159, '1014', '2026-02', 6800000.00, 750000.00, 0.00, 0.00, 7550000.00, 'Closed'),
(160, '1015', '2026-02', 7500000.00, 850000.00, 0.00, 0.00, 8350000.00, 'Closed'),
(161, '1016', '2026-02', 11500000.00, 1900000.00, 0.00, 0.00, 13400000.00, 'Closed'),
(162, '1017', '2026-02', 6200000.00, 500000.00, 0.00, 0.00, 6700000.00, 'Closed'),
(163, '1018', '2026-02', 7800000.00, 900000.00, 0.00, 0.00, 8700000.00, 'Closed'),
(164, '234234452', '2026-02', 2000.00, 0.00, 0.00, 0.00, 2000.00, 'Closed'),
(165, '1001', '2026-05', 8500000.00, 1200000.00, 0.00, 0.00, 9700000.00, 'draft'),
(166, '1002', '2026-05', 12000000.00, 2000000.00, 0.00, 0.00, 14000000.00, 'draft'),
(167, '1003', '2026-05', 7500000.00, 900000.00, 0.00, 0.00, 8400000.00, 'draft'),
(168, '1004', '2026-05', 7800000.00, 900000.00, 0.00, 0.00, 8700000.00, 'draft'),
(169, '1005', '2026-05', 6800000.00, 700000.00, 0.00, 0.00, 7500000.00, 'draft'),
(170, '1006', '2026-05', 6500000.00, 600000.00, 0.00, 0.00, 7100000.00, 'draft'),
(171, '1007', '2026-05', 7500000.00, 900000.00, 0.00, 0.00, 8400000.00, 'draft'),
(172, '1008', '2026-05', 7200000.00, 800000.00, 0.00, 0.00, 8000000.00, 'draft'),
(173, '1009', '2026-05', 9000000.00, 1200000.00, 0.00, 0.00, 10200000.00, 'draft'),
(174, '1010', '2026-05', 8000000.00, 1000000.00, 0.00, 0.00, 9000000.00, 'draft'),
(175, '1011', '2026-05', 8200000.00, 1000000.00, 0.00, 0.00, 9200000.00, 'draft'),
(176, '1012', '2026-05', 6800000.00, 750000.00, 0.00, 0.00, 7550000.00, 'draft'),
(177, '1013', '2026-05', 11000000.00, 1800000.00, 0.00, 0.00, 12800000.00, 'draft'),
(178, '1014', '2026-05', 6800000.00, 750000.00, 0.00, 0.00, 7550000.00, 'draft'),
(179, '1015', '2026-05', 7500000.00, 850000.00, 0.00, 0.00, 8350000.00, 'draft'),
(180, '1016', '2026-05', 11500000.00, 1900000.00, 0.00, 0.00, 13400000.00, 'draft'),
(181, '1017', '2026-05', 6200000.00, 500000.00, 0.00, 0.00, 6700000.00, 'draft'),
(182, '1018', '2026-05', 7800000.00, 900000.00, 0.00, 0.00, 8700000.00, 'draft'),
(183, '234234452', '2026-05', 2000.00, 0.00, 0.00, 0.00, 2000.00, 'draft');

-- 13. Tabel `slip_gaji`
CREATE TABLE `slip_gaji` (
  `id_slip` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_penggajian` int UNSIGNED NOT NULL,
  `tanggal_dibuat` date NOT NULL,
  `file_pdf` varchar(120) NOT NULL,
  PRIMARY KEY (`id_slip`),
  UNIQUE KEY `uq_slip_penggajian` (`id_penggajian`),
  CONSTRAINT `fk_slip_penggajian` FOREIGN KEY (`id_penggajian`) REFERENCES `penggajian` (`id_penggajian`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `slip_gaji` (`id_slip`, `id_penggajian`, `tanggal_dibuat`, `file_pdf`) VALUES
(43, 146, '2026-12-03', 'slip/1001_2026-02.pdf'),
(44, 147, '2026-12-03', 'slip/1002_2026-02.pdf'),
(45, 148, '2026-12-03', 'slip/1003_2026-02.pdf'),
(46, 149, '2026-12-03', 'slip/1004_2026-02.pdf'),
(47, 150, '2026-12-03', 'slip/1005_2026-02.pdf'),
(48, 151, '2026-12-03', 'slip/1006_2026-02.pdf'),
(49, 152, '2026-12-03', 'slip/1007_2026-02.pdf'),
(50, 153, '2026-12-03', 'slip/1008_2026-02.pdf'),
(51, 154, '2026-12-03', 'slip/1009_2026-02.pdf'),
(52, 155, '2026-12-03', 'slip/1010_2026-02.pdf'),
(53, 156, '2026-12-03', 'slip/1011_2026-02.pdf'),
(54, 157, '2026-12-03', 'slip/1012_2026-02.pdf'),
(55, 158, '2026-12-03', 'slip/1013_2026-02.pdf'),
(56, 159, '2026-12-03', 'slip/1014_2026-02.pdf'),
(57, 160, '2026-12-03', 'slip/1015_2026-02.pdf'),
(58, 161, '2026-12-03', 'slip/1016_2026-02.pdf'),
(59, 162, '2026-12-03', 'slip/1017_2026-02.pdf'),
(60, 163, '2026-12-03', 'slip/1018_2026-02.pdf'),
(61, 164, '2026-12-03', 'slip/234234452_2026-02.pdf');

-- 14. Tabel `notifikasi`
CREATE TABLE `notifikasi` (
  `id_notifikasi` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nip` varchar(16) NOT NULL,
  `judul` varchar(100) NOT NULL,
  `pesan` varchar(255) NOT NULL,
  `target_page` varchar(30) NOT NULL DEFAULT 'home',
  `target_tab` varchar(30) DEFAULT NULL,
  `dibaca` tinyint(1) NOT NULL DEFAULT '0',
  `dibuat_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_notifikasi`),
  KEY `idx_notif_nip_id` (`nip`, `id_notifikasi`),
  CONSTRAINT `fk_notifikasi_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `notifikasi` (`id_notifikasi`, `nip`, `judul`, `pesan`, `target_page`, `target_tab`, `dibaca`, `dibuat_pada`) VALUES
(2, '1002', 'Permintaan pembatalan cuti', 'Sari Anggraini mengajukan pembatalan cuti.', 'appr', NULL, 1, '2026-12-02 18:57:52'),
(3, '1002', 'Permintaan pembatalan cuti', 'Sari Anggraini mengajukan pembatalan cuti.', 'appr', NULL, 1, '2026-12-02 18:57:52'),
(5, '1001', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 1, '2026-12-02 19:07:03'),
(6, '1002', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 1, '2026-12-02 19:07:03'),
(7, '1003', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 1, '2026-12-02 19:07:03'),
(8, '1004', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 1, '2026-12-02 19:07:03'),
(9, '1005', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(10, '1006', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(11, '1007', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(12, '1008', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(13, '1009', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(14, '1010', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(15, '1011', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(16, '1012', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(17, '1013', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(18, '1014', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(19, '1015', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(20, '1016', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(21, '1017', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(22, '1018', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-02 19:07:03'),
(23, '1001', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 1, '2026-12-03 11:50:01'),
(24, '1002', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(25, '1003', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(26, '1004', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(27, '1005', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(28, '1006', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(29, '1007', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(30, '1008', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(31, '1009', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(32, '1010', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(33, '1011', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(34, '1012', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(35, '1013', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(36, '1014', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(37, '1015', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(38, '1016', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(39, '1017', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(40, '1018', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01'),
(41, '234234452', 'Slip gaji tersedia', 'Slip gaji periode 2026-02 telah diterbitkan.', 'slip', NULL, 0, '2026-12-03 11:50:01');

-- 15. Tabel `audit_log`
CREATE TABLE `audit_log` (
  `id_log` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama_tabel` varchar(40) NOT NULL,
  `aksi` enum('INSERT','UPDATE','DELETE') NOT NULL,
  `id_referensi` varchar(30) NOT NULL,
  `keterangan` text NOT NULL,
  `waktu_ubah` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_log`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `audit_log` (`id_log`, `nama_tabel`, `aksi`, `id_referensi`, `keterangan`, `waktu_ubah`) VALUES
(1, 'cuti_izin', 'UPDATE', '20', 'Status pengajuan NIP 1018 berubah: menunggu -> disetujui', '2026-12-01 15:26:09'),
(2, 'cuti_izin', 'UPDATE', '19', 'Status pengajuan NIP 1017 berubah: menunggu -> disetujui', '2026-12-01 15:26:10'),
(3, 'cuti_izin', 'UPDATE', '15', 'Status pengajuan NIP 1010 berubah: menunggu -> disetujui', '2026-12-01 15:26:10'),
(4, 'cuti_izin', 'UPDATE', '12', 'Status pengajuan NIP 1007 berubah: menunggu -> disetujui', '2026-12-01 15:26:10'),
(5, 'cuti_izin', 'UPDATE', '11', 'Status pengajuan NIP 1003 berubah: menunggu -> disetujui', '2026-12-01 15:26:11'),
(6, 'cuti_izin', 'UPDATE', '8', 'Status pengajuan NIP 1003 berubah: menunggu -> disetujui', '2026-12-01 15:26:11'),
(7, 'cuti_izin', 'UPDATE', '7', 'Status pengajuan NIP 1003 berubah: menunggu -> ditolak', '2026-12-01 15:26:39'),
(8, 'cuti_izin', 'UPDATE', '8', 'Status pengajuan NIP 1003 berubah: disetujui -> menunggu pembatalan', '2026-12-01 21:04:30'),
(9, 'cuti_izin', 'UPDATE', '4', 'Status pengajuan NIP 1003 berubah: menunggu pembatalan -> dibatalkan', '2026-12-01 21:31:37');

-- 16. Views
CREATE OR REPLACE VIEW `v_karyawan` AS
SELECT
  `k`.`nip`,
  COALESCE(`k`.`nik`, `k`.`nip`) AS `nik`,
  `k`.`npwp`,
  `k`.`nama_lengkap`,
  `k`.`email`,
  `k`.`no_telepon`,
  `k`.`id_jabatan`,
  `j`.`nama_jabatan` AS `jabatan`,
  `d`.`id_divisi`,
  `d`.`nama_divisi` AS `divisi`,
  `k`.`nip_atasan`,
  COALESCE(`ka`.`nama_lengkap`, '-') AS `atasan_langsung`,
  `k`.`tanggal_masuk`,
  `k`.`status_kepegawaian`,
  `rk`.`nama_bank`,
  `rk`.`no_rekening`,
  `rk`.`nama_pemilik` AS `nama_pemilik_rekening`,
  `k`.`gaji_pokok`,
  `k`.`tunjangan`,
  `k`.`foto`
FROM `karyawan` `k`
JOIN `jabatan` `j` ON `j`.`id_jabatan` = `k`.`id_jabatan`
JOIN `divisi` `d` ON `d`.`id_divisi` = `j`.`id_divisi`
LEFT JOIN `karyawan` `ka` ON `ka`.`nip` = `k`.`nip_atasan`
LEFT JOIN `rekening_karyawan` `rk` ON `rk`.`nip` = `k`.`nip`;

CREATE OR REPLACE VIEW `v_pengguna` AS
SELECT
  `p`.`id_pengguna`,
  `p`.`nip`,
  `p`.`username`,
  `p`.`password`,
  `p`.`status_akun`,
  `p`.`percobaan_gagal`,
  `dm`.`nama_divisi` AS `divisi_kelola`,
  CASE
    WHEN `a`.`id_admin` IS NOT NULL THEN 'Admin HR'
    WHEN `m`.`id_manajer` IS NOT NULL THEN 'Manajer'
    ELSE 'Karyawan'
  END AS `role`
FROM `pengguna` `p`
LEFT JOIN `admin_hr` `a` ON `a`.`id_pengguna` = `p`.`id_pengguna`
LEFT JOIN `manajer` `m` ON `m`.`id_pengguna` = `p`.`id_pengguna`
LEFT JOIN `divisi` `dm` ON `dm`.`id_divisi` = `m`.`id_divisi`;

-- 17. Triggers, Function, & Stored Procedures
DELIMITER $$

CREATE TRIGGER `trg_audit_karyawan_update` AFTER UPDATE ON `karyawan` FOR EACH ROW
BEGIN
  IF OLD.gaji_pokok <> NEW.gaji_pokok
     OR OLD.tunjangan <> NEW.tunjangan
     OR OLD.id_jabatan <> NEW.id_jabatan
     OR OLD.status_kepegawaian <> NEW.status_kepegawaian THEN
    INSERT INTO `audit_log` (`nama_tabel`, `aksi`, `id_referensi`, `keterangan`)
    VALUES (
      'karyawan',
      'UPDATE',
      NEW.nip,
      CONCAT(
        'Perubahan data karyawan ', NEW.nama_lengkap,
        ' | Jabatan: ', OLD.id_jabatan, '->', NEW.id_jabatan,
        ' | Gaji: ', OLD.gaji_pokok, '->', NEW.gaji_pokok,
        ' | Status: ', OLD.status_kepegawaian, '->', NEW.status_kepegawaian
      )
    );
  END IF;
END$$

CREATE TRIGGER `trg_audit_cuti_status` AFTER UPDATE ON `cuti_izin` FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO `audit_log` (`nama_tabel`, `aksi`, `id_referensi`, `keterangan`)
    VALUES (
      'cuti_izin',
      'UPDATE',
      CAST(NEW.id_pengajuan AS CHAR),
      CONCAT('Status pengajuan NIP ', NEW.nip, ' berubah: ', OLD.status, ' -> ', NEW.status)
    );
  END IF;
END$$

CREATE FUNCTION `fn_hitung_lama_cuti` (`p_mulai` DATE, `p_selesai` DATE) RETURNS INT DETERMINISTIC
BEGIN
  RETURN DATEDIFF(p_selesai, p_mulai) + 1;
END$$

CREATE PROCEDURE `sp_rekap_gaji_divisi` (IN `p_periode` CHAR(7))
BEGIN
  SELECT
    vk.divisi,
    COUNT(pg.id_penggajian) AS jumlah_karyawan,
    SUM(pg.total_gaji) AS total_pengeluaran_gaji,
    ROUND(AVG(pg.total_gaji), 2) AS rata_rata_gaji,
    MIN(pg.total_gaji) AS gaji_terendah,
    MAX(pg.total_gaji) AS gaji_tertinggi
  FROM penggajian pg
  JOIN v_karyawan vk ON vk.nip = pg.nip
  WHERE pg.periode = p_periode
  GROUP BY vk.divisi
  HAVING SUM(pg.total_gaji) > 0
  ORDER BY total_pengeluaran_gaji DESC;
END$$

CREATE PROCEDURE `sp_rekap_kehadiran_divisi` (IN `p_bulan` CHAR(7))
BEGIN
  SELECT
    vk.divisi,
    COUNT(p.id_presensi) AS total_presensi,
    SUM(CASE WHEN p.status_kehadiran = 'hadir' THEN 1 ELSE 0 END) AS total_hadir,
    SUM(CASE WHEN p.status_kehadiran = 'terlambat' THEN 1 ELSE 0 END) AS total_terlambat,
    SUM(CASE WHEN p.status_kehadiran = 'alpha' THEN 1 ELSE 0 END) AS total_alpha
  FROM presensi p
  JOIN v_karyawan vk ON vk.nip = p.nip
  WHERE DATE_FORMAT(p.tanggal, '%Y-%m') = p_bulan
  GROUP BY vk.divisi
  HAVING COUNT(p.id_presensi) > 0
  ORDER BY total_presensi DESC;
END$$

DELIMITER ;

COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
