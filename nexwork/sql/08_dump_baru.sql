DROP DATABASE IF EXISTS nexwork;
CREATE DATABASE nexwork CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE nexwork;

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

DELIMITER $$
CREATE DEFINER=`root`@`%` PROCEDURE `sp_hitung_gaji` (IN `p_periode` CHAR(7), IN `p_tarif_telat` DECIMAL(10,2))   BEGIN
  DECLARE v_awal DATE;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_periode NOT REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Format periode harus YYYY-MM.';
  END IF;
  IF EXISTS (SELECT 1 FROM penggajian WHERE periode = p_periode AND status = 'closed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Periode sudah ditutup (closed).';
  END IF;

  SET v_awal = STR_TO_DATE(CONCAT(p_periode, '-01'), '%Y-%m-%d');

  START TRANSACTION;

  DELETE FROM penggajian WHERE periode = p_periode;

  INSERT INTO penggajian (nip, periode, gaji_pokok, tunjangan, potongan)
  SELECT k.nip, p_periode, k.gaji_pokok, k.tunjangan,
         COALESCE(t.jml_telat, 0) * p_tarif_telat
    FROM karyawan k
    LEFT JOIN (SELECT nip, COUNT(*) AS jml_telat
                 FROM presensi
                WHERE status_kehadiran = 'terlambat'
                  AND tanggal >= v_awal
                  AND tanggal <  DATE_ADD(v_awal, INTERVAL 1 MONTH)
                GROUP BY nip) t ON t.nip = k.nip
   WHERE k.status_aktif = 'aktif';

  COMMIT;
END$$

CREATE DEFINER=`root`@`%` PROCEDURE `sp_putuskan_cuti` (IN `p_id_pengajuan` INT UNSIGNED, IN `p_setuju` TINYINT, IN `p_alasan` VARCHAR(255))   BEGIN
  DECLARE v_status  VARCHAR(30);
  DECLARE v_jenis   VARCHAR(20);
  DECLARE v_nip     VARCHAR(20);
  DECLARE v_mulai   DATE;
  DECLARE v_selesai DATE;
  DECLARE v_hari    INT;
  DECLARE v_sisa    INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT status, jenis_pengajuan, nip, tanggal_mulai, tanggal_selesai
    INTO v_status, v_jenis, v_nip, v_mulai, v_selesai
    FROM cuti_izin
   WHERE id_pengajuan = p_id_pengajuan
     FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengajuan tidak ditemukan.';
  END IF;

  SET v_hari = fn_lama_hari(v_mulai, v_selesai);

  IF v_status = 'menunggu' THEN
    IF p_setuju = 1 THEN
      IF v_jenis = 'Cuti' THEN
        SELECT sisa_cuti INTO v_sisa
          FROM saldo_cuti
         WHERE nip = v_nip AND tahun = YEAR(v_mulai)
           FOR UPDATE;
        IF v_sisa IS NULL OR v_sisa < v_hari THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo cuti tidak mencukupi.';
        END IF;
        UPDATE saldo_cuti SET sisa_cuti = sisa_cuti - v_hari
         WHERE nip = v_nip AND tahun = YEAR(v_mulai);
      END IF;
      UPDATE cuti_izin SET status = 'disetujui', alasan_penolakan = NULL
       WHERE id_pengajuan = p_id_pengajuan;
    ELSE
      UPDATE cuti_izin SET status = 'ditolak', alasan_penolakan = p_alasan
       WHERE id_pengajuan = p_id_pengajuan;
    END IF;

  ELSEIF v_status = 'menunggu pembatalan' THEN
    IF p_setuju = 1 THEN
      IF v_jenis = 'Cuti' THEN
        UPDATE saldo_cuti SET sisa_cuti = sisa_cuti + v_hari
         WHERE nip = v_nip AND tahun = YEAR(v_mulai);
      END IF;
      UPDATE cuti_izin SET status = 'dibatalkan' WHERE id_pengajuan = p_id_pengajuan;
    ELSE
      UPDATE cuti_izin SET status = 'disetujui' WHERE id_pengajuan = p_id_pengajuan;
    END IF;

  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengajuan sudah diproses.';
  END IF;

  COMMIT;
END$$

CREATE DEFINER=`root`@`%` PROCEDURE `sp_rekap_kehadiran` (IN `p_bulan` CHAR(7))   BEGIN
  DECLARE v_awal DATE;
  SET v_awal = STR_TO_DATE(CONCAT(p_bulan, '-01'), '%Y-%m-%d');

  SELECT d.nama_divisi AS divisi,
         COUNT(*)                                   AS total_presensi,
         SUM(p.status_kehadiran = 'hadir')          AS total_hadir,
         SUM(p.status_kehadiran = 'terlambat')      AS total_terlambat,
         SUM(p.status_kehadiran IN ('izin','cuti')) AS total_izin_cuti,
         SUM(p.status_kehadiran = 'alpha')          AS total_alpha
    FROM presensi p
    JOIN karyawan k ON k.nip = p.nip
    JOIN jabatan  j ON j.id_jabatan = k.id_jabatan
    JOIN divisi   d ON d.id_divisi  = j.id_divisi
   WHERE p.tanggal >= v_awal
     AND p.tanggal <  DATE_ADD(v_awal, INTERVAL 1 MONTH)
   GROUP BY d.id_divisi, d.nama_divisi
  HAVING COUNT(*) > 0
   ORDER BY total_presensi DESC;
END$$

CREATE DEFINER=`root`@`%` FUNCTION `fn_lama_hari` (`p_mulai` DATE, `p_selesai` DATE) RETURNS INT DETERMINISTIC BEGIN
  RETURN DATEDIFF(p_selesai, p_mulai) + 1;
END$$

DELIMITER ;

CREATE TABLE `cuti_izin` (
  `id_pengajuan` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_dokumen` int UNSIGNED DEFAULT NULL,
  `jenis_pengajuan` enum('Cuti','Izin','Izin Sakit') COLLATE utf8mb4_unicode_ci NOT NULL,
  `tanggal_mulai` date NOT NULL,
  `tanggal_selesai` date NOT NULL,
  `alasan` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` enum('menunggu','disetujui','ditolak','menunggu pembatalan','dibatalkan') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'menunggu',
  `alasan_penolakan` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `diajukan_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ;

INSERT INTO `cuti_izin` (`id_pengajuan`, `nip`, `id_dokumen`, `jenis_pengajuan`, `tanggal_mulai`, `tanggal_selesai`, `alasan`, `status`, `alasan_penolakan`, `diajukan_pada`) VALUES
(1, '1003', NULL, 'Cuti', '2026-11-30', '2026-12-01', 'Acara keluarga di luar kota', 'disetujui', NULL, '2026-11-20 10:15:00'),
(2, '1010', 16, 'Izin Sakit', '2026-11-24', '2026-11-24', 'Demam dan flu', 'disetujui', NULL, '2026-11-24 07:40:00'),
(3, '1005', NULL, 'Izin', '2026-11-26', '2026-11-26', 'Mengurus perpanjangan SIM', 'disetujui', NULL, '2026-11-23 09:10:00'),
(4, '1009', 17, 'Izin Sakit', '2026-11-18', '2026-11-19', 'Tipes, istirahat sesuai anjuran dokter', 'disetujui', NULL, '2026-11-18 07:25:00'),
(5, '1014', 18, 'Izin Sakit', '2026-11-05', '2026-11-06', 'Migrain berat', 'disetujui', NULL, '2026-11-05 07:50:00'),
(6, '1007', NULL, 'Cuti', '2026-12-10', '2026-12-12', 'Liburan keluarga akhir tahun', 'menunggu', NULL, '2026-11-30 14:20:00'),
(7, '1008', NULL, 'Izin', '2026-12-03', '2026-12-03', 'Perpanjang STNK kendaraan', 'disetujui', NULL, '2026-12-01 11:05:00'),
(8, '1006', NULL, 'Cuti', '2026-12-15', '2026-12-16', 'Menghadiri wisuda saudara', 'menunggu', NULL, '2026-12-02 09:30:00'),
(9, '1017', NULL, 'Izin', '2026-12-04', '2026-12-04', 'Bimbingan skripsi di kampus', 'menunggu', NULL, '2026-12-02 15:45:00'),
(10, '1004', NULL, 'Cuti', '2026-12-07', '2026-12-09', 'Pulang kampung', 'ditolak', 'Bertepatan dengan jadwal rilis aplikasi', '2026-11-25 10:00:00'),
(11, '1005', NULL, 'Cuti', '2026-11-09', '2026-11-10', 'Keperluan keluarga', 'disetujui', NULL, '2026-11-02 08:50:00'),
(12, '1006', NULL, 'Izin', '2026-11-12', '2026-11-12', 'Mengurus dokumen kependudukan', 'ditolak', 'Lampirkan bukti pengurusan terlebih dahulu', '2026-11-10 13:00:00'),
(13, '1014', NULL, 'Cuti', '2026-12-28', '2026-12-30', 'Liburan akhir tahun', 'disetujui', NULL, '2026-11-27 16:10:00'),
(14, '1008', NULL, 'Cuti', '2026-12-21', '2026-12-22', 'Menghadiri pernikahan kerabat', 'menunggu pembatalan', NULL, '2026-11-26 09:00:00'),
(15, '1003', NULL, 'Cuti', '2026-10-12', '2026-10-14', 'Keperluan pribadi', 'disetujui', NULL, '2026-10-01 09:20:00'),
(16, '1010', NULL, 'Cuti', '2026-12-18', '2026-12-19', 'Urusan keluarga', 'dibatalkan', NULL, '2026-11-27 10:30:00'),
(17, '1018', NULL, 'Cuti', '2026-10-26', '2026-10-28', 'Menjenguk keluarga', 'disetujui', NULL, '2026-10-15 09:40:00'),
(18, '1007', NULL, 'Izin', '2026-11-13', '2026-11-13', 'Kontrol kesehatan rutin', 'disetujui', NULL, '2026-11-11 10:20:00');

CREATE TABLE `divisi` (
  `id_divisi` smallint UNSIGNED NOT NULL,
  `nama_divisi` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `keterangan` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `divisi` (`id_divisi`, `nama_divisi`, `keterangan`) VALUES
(1, 'HR', 'Human Resources & Kepegawaian'),
(2, 'Teknologi', 'Teknologi Informasi & Rekayasa Perangkat Lunak'),
(3, 'Keuangan', 'Keuangan & Akuntansi'),
(4, 'Pemasaran', 'Pemasaran Digital & Komunikasi'),
(5, 'Operasional', 'Operasional Harian & Logistik'),
(6, 'Produk', 'Manajemen Produk & Riset UX');

CREATE TABLE `dokumen_pendukung` (
  `id_dokumen` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `jenis_dokumen` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_file` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `diunggah_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `dokumen_pendukung` (`id_dokumen`, `nip`, `jenis_dokumen`, `nama_file`, `diunggah_pada`) VALUES
(1, '1003', 'Kontrak Kerja', 'uploads/kontrak_1003.pdf', '2023-05-01 09:00:00'),
(2, '1004', 'Kontrak Kerja', 'uploads/kontrak_1004.pdf', '2023-06-01 09:00:00'),
(3, '1005', 'Kontrak Kerja', 'uploads/kontrak_1005.pdf', '2024-01-15 09:00:00'),
(4, '1006', 'Surat Magang', 'uploads/magang_1006.pdf', '2024-02-01 09:00:00'),
(5, '1007', 'Portofolio Desain', 'uploads/porto_1007.pdf', '2023-07-10 09:00:00'),
(6, '1008', 'Sertifikat QA', 'uploads/cert_qa_1008.pdf', '2023-08-15 09:00:00'),
(7, '1009', 'Sertifikat Cloud', 'uploads/cert_cloud_1009.jpg', '2023-09-01 09:00:00'),
(8, '1010', 'Ijazah', 'uploads/ijazah_1010.pdf', '2024-03-11 09:00:00'),
(9, '1012', 'SK Pengangkatan', 'uploads/sk_1012.pdf', '2023-04-05 09:00:00'),
(10, '1014', 'Kontrak Kerja', 'uploads/kontrak_1014.pdf', '2024-05-20 09:00:00'),
(11, '1017', 'Surat Magang', 'uploads/magang_1017.pdf', '2024-06-01 09:00:00'),
(12, '1018', 'Kontrak Kerja', 'uploads/kontrak_1018.pdf', '2024-07-15 09:00:00'),
(13, '1011', 'Brevet Pajak', 'uploads/brevet_1011.pdf', '2022-11-20 09:00:00'),
(14, '1013', 'SK Pengangkatan', 'uploads/sk_1013.pdf', '2022-05-12 09:00:00'),
(15, '1016', 'Ijazah', 'uploads/ijazah_1016.pdf', '2022-08-08 09:00:00'),
(16, '1010', 'Surat Dokter', 'uploads/surat_1010_1795506000.pdf', '2026-11-24 07:40:00'),
(17, '1009', 'Surat Dokter', 'uploads/surat_1009_1794986700.pdf', '2026-11-18 07:25:00'),
(18, '1014', 'Surat Dokter', 'uploads/surat_1014_1793865000.jpg', '2026-11-05 07:50:00');

CREATE TABLE `jabatan` (
  `id_jabatan` smallint UNSIGNED NOT NULL,
  `id_divisi` smallint UNSIGNED NOT NULL,
  `nama_jabatan` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `jabatan` (`id_jabatan`, `id_divisi`, `nama_jabatan`) VALUES
(1, 1, 'Admin HR'),
(2, 1, 'Manajer HR'),
(4, 1, 'Spesialis Rekrutmen'),
(3, 1, 'Staf HR'),
(7, 2, 'Backend Developer'),
(11, 2, 'Data Analyst'),
(10, 2, 'DevOps Engineer'),
(6, 2, 'Frontend Developer'),
(5, 2, 'Manajer Teknologi'),
(9, 2, 'QA Engineer'),
(8, 2, 'UI/UX Designer'),
(13, 3, 'Akuntan Senior'),
(12, 3, 'Manajer Keuangan'),
(14, 3, 'Staf Keuangan'),
(16, 4, 'Digital Marketer'),
(15, 4, 'Manajer Pemasaran'),
(17, 5, 'Koordinator Operasional'),
(18, 5, 'Staf Operasional'),
(19, 6, 'Product Manager');

CREATE TABLE `karyawan` (
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nik` char(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `npwp` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `nama_lengkap` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `no_telepon` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `id_jabatan` smallint UNSIGNED NOT NULL,
  `nip_atasan` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `tanggal_masuk` date NOT NULL,
  `status_kepegawaian` enum('tetap','kontrak','magang') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'kontrak',
  `status_aktif` enum('aktif','nonaktif') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `gaji_pokok` decimal(12,2) NOT NULL DEFAULT '0.00',
  `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `foto` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ;

INSERT INTO `karyawan` (`nip`, `nik`, `npwp`, `nama_lengkap`, `email`, `no_telepon`, `id_jabatan`, `nip_atasan`, `tanggal_masuk`, `status_kepegawaian`, `status_aktif`, `gaji_pokok`, `tunjangan`, `foto`) VALUES
('1001', '1871011403900001', '16.327.514.8-662.880', 'Rina Wulandari', 'rina@nexwork.id', '081234000001', 1, NULL, '2022-01-10', 'tetap', 'aktif', 8500000.00, 1200000.00, NULL),
('1002', '1871012107880002', '57.245.002.9-082.113', 'Dimas Prakoso', 'dimas@nexwork.id', '081234000002', 5, NULL, '2022-03-01', 'tetap', 'aktif', 12000000.00, 2000000.00, NULL),
('1003', '1871010511960003', '46.824.385.8-653.078', 'Sari Anggraini', 'sari@nexwork.id', '081234000003', 6, '1002', '2023-05-01', 'tetap', 'aktif', 7500000.00, 900000.00, NULL),
('1004', '1871011802970004', '04.868.727.5-372.472', 'Bagas Pratama', 'bagas@nexwork.id', '081234000004', 7, '1002', '2023-06-01', 'kontrak', 'aktif', 7800000.00, 900000.00, NULL),
('1005', '1871010909980005', '34.864.430.9-948.490', 'Putri Maharani', 'putri@nexwork.id', '081234000005', 14, '1011', '2024-01-15', 'kontrak', 'aktif', 6800000.00, 700000.00, NULL),
('1006', '1871012701020006', NULL, 'Andi Saputra', 'andi@nexwork.id', '081234000006', 3, '1012', '2024-02-01', 'magang', 'aktif', 6500000.00, 600000.00, NULL),
('1007', '1871013006970007', '90.490.824.6-443.207', 'Nadia Kusuma', 'nadia@nexwork.id', '081234000007', 8, '1002', '2023-07-10', 'tetap', 'aktif', 7500000.00, 900000.00, NULL),
('1008', '1871010212950008', '26.266.709.7-477.523', 'Reza Mahendra', 'reza@nexwork.id', '081234000008', 9, '1002', '2023-08-15', 'tetap', 'aktif', 7200000.00, 800000.00, NULL),
('1009', '1871011604940009', '55.862.745.7-962.065', 'Fajar Nugroho', 'fajar@nexwork.id', '081234000009', 10, '1002', '2023-09-01', 'tetap', 'aktif', 9000000.00, 1200000.00, NULL),
('1010', '1871012308980010', '01.462.594.8-954.856', 'Dewi Lestari', 'dewi@nexwork.id', '081234000010', 11, '1002', '2024-03-11', 'kontrak', 'aktif', 8000000.00, 1000000.00, NULL),
('1011', '1871011010870011', '20.005.320.9-588.787', 'Hendra Wijaya', 'hendra@nexwork.id', '081234000011', 12, NULL, '2022-11-20', 'tetap', 'aktif', 10500000.00, 1600000.00, NULL),
('1012', '1871011905910012', '11.427.684.2-957.138', 'Citra Ayu', 'citra@nexwork.id', '081234000012', 2, '1001', '2023-04-05', 'tetap', 'aktif', 10000000.00, 1500000.00, NULL),
('1013', '1871012501890013', '83.361.956.0-026.522', 'Bayu Setiawan', 'bayu@nexwork.id', '081234000013', 15, NULL, '2022-05-12', 'tetap', 'aktif', 11000000.00, 1800000.00, NULL),
('1014', '1871010303990014', '67.211.444.9-344.469', 'Larasati Putri', 'larasati@nexwork.id', '081234000014', 16, '1013', '2024-05-20', 'kontrak', 'aktif', 6800000.00, 750000.00, NULL),
('1015', '1871010707930015', '07.462.888.3-495.728', 'Rizky Ramadhan', 'rizky@nexwork.id', '081234000015', 17, NULL, '2023-01-18', 'tetap', 'aktif', 7500000.00, 850000.00, NULL),
('1016', '1871011212900016', '55.545.424.1-392.312', 'Tania Permata', 'tania@nexwork.id', '081234000016', 19, NULL, '2022-08-08', 'tetap', 'aktif', 11500000.00, 1900000.00, NULL),
('1017', '1871011402030017', NULL, 'Ilham Akbar', 'ilham@nexwork.id', '081234000017', 6, '1002', '2024-06-01', 'magang', 'aktif', 6200000.00, 500000.00, NULL),
('1018', '1871013110980018', '53.558.802.2-984.027', 'Sinta Dewi', 'sinta@nexwork.id', '081234000018', 7, '1002', '2024-07-15', 'kontrak', 'nonaktif', 7800000.00, 900000.00, NULL);

CREATE TABLE `koreksi_presensi` (
  `id_koreksi` int UNSIGNED NOT NULL,
  `id_presensi` int UNSIGNED NOT NULL,
  `jenis` enum('masuk','keluar') COLLATE utf8mb4_unicode_ci NOT NULL,
  `jam_koreksi` time NOT NULL,
  `alasan` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` enum('menunggu','disetujui','ditolak') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'menunggu',
  `tiket` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `diajukan_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `koreksi_presensi` (`id_koreksi`, `id_presensi`, `jenis`, `jam_koreksi`, `alasan`, `status`, `tiket`, `diajukan_pada`) VALUES
(1, 7, 'masuk', '07:55:37', 'Aplikasi error saat check-in', 'ditolak', 'KOR-20261117-001', '2026-11-17 10:48:00'),
(2, 22, 'keluar', '18:04:00', 'Aplikasi tertutup saat check-out', 'disetujui', 'KOR-20261119-001', '2026-11-19 09:41:00'),
(3, 31, 'keluar', '17:44:00', 'Aplikasi tertutup saat check-out', 'disetujui', 'KOR-20261120-001', '2026-11-20 08:01:00'),
(4, 32, 'keluar', '18:01:00', 'Lupa check-out, pulang setelah lembur', 'ditolak', 'KOR-20261120-002', '2026-11-20 10:48:00'),
(5, 48, 'masuk', '07:54:26', 'Aplikasi error saat check-in', 'ditolak', 'KOR-20261121-001', '2026-11-21 09:55:00'),
(6, 66, 'keluar', '17:41:00', 'Check-out tercatat sebelum lembur selesai', 'menunggu', 'KOR-20261125-001', '2026-11-25 09:11:00'),
(7, 70, 'keluar', '18:13:00', 'Check-out tercatat sebelum lembur selesai', 'disetujui', 'KOR-20261125-002', '2026-11-25 08:08:00'),
(8, 72, 'keluar', '17:52:00', 'Aplikasi tertutup saat check-out', 'menunggu', 'KOR-20261126-001', '2026-11-26 08:44:00'),
(9, 73, 'keluar', '18:40:00', 'Check-out tercatat sebelum lembur selesai', 'ditolak', 'KOR-20261126-002', '2026-11-26 09:42:00'),
(10, 74, 'keluar', '18:18:00', 'Check-out tercatat sebelum lembur selesai', 'menunggu', 'KOR-20261126-003', '2026-11-26 09:05:00'),
(11, 78, 'keluar', '17:27:00', 'Check-out tercatat sebelum lembur selesai', 'disetujui', 'KOR-20261126-004', '2026-11-26 09:15:00'),
(12, 87, 'masuk', '07:53:56', 'Jaringan internet bermasalah di lobi', 'disetujui', 'KOR-20261127-001', '2026-11-27 08:19:00'),
(13, 95, 'keluar', '18:04:00', 'Aplikasi tertutup saat check-out', 'disetujui', 'KOR-20261128-001', '2026-11-28 10:34:00'),
(14, 99, 'masuk', '07:50:21', 'GPS lambat saat check-in, sudah tiba di kantor tepat waktu', 'menunggu', 'KOR-20261128-002', '2026-11-28 09:58:00'),
(15, 112, 'masuk', '07:55:59', 'Jaringan internet bermasalah di lobi', 'disetujui', 'KOR-20261202-001', '2026-12-02 10:06:00');

CREATE TABLE `log_aktivitas` (
  `id_log` int UNSIGNED NOT NULL,
  `id_pengguna` int UNSIGNED NOT NULL,
  `jenis_aktivitas` enum('login','logout','kunci_akun','buka_akun') COLLATE utf8mb4_unicode_ci NOT NULL,
  `keterangan` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `waktu` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `log_aktivitas` (`id_log`, `id_pengguna`, `jenis_aktivitas`, `keterangan`, `waktu`) VALUES
(1, 18, 'kunci_akun', 'Akun dikunci karena karyawan dinonaktifkan', '2026-11-14 16:00:00'),
(2, 6, 'kunci_akun', 'Status akun: aktif -> terkunci', '2026-11-20 08:21:00'),
(3, 6, 'buka_akun', 'Status akun: terkunci -> aktif', '2026-11-20 09:05:00'),
(4, 1, 'login', NULL, '2026-12-01 07:55:00'),
(5, 3, 'login', NULL, '2026-12-01 07:58:00'),
(6, 4, 'login', NULL, '2026-12-01 08:02:00'),
(7, 7, 'login', NULL, '2026-12-01 08:03:00'),
(8, 2, 'login', NULL, '2026-12-01 08:30:00'),
(9, 11, 'login', NULL, '2026-12-01 09:10:00'),
(10, 1, 'logout', NULL, '2026-12-01 12:15:00'),
(11, 1, 'login', NULL, '2026-12-01 13:00:00'),
(12, 3, 'logout', NULL, '2026-12-01 17:10:00'),
(13, 4, 'logout', NULL, '2026-12-01 17:25:00'),
(14, 2, 'logout', NULL, '2026-12-01 17:40:00'),
(15, 8, 'login', NULL, '2026-12-02 07:50:00'),
(16, 1, 'login', NULL, '2026-12-02 07:59:00'),
(17, 5, 'login', NULL, '2026-12-02 08:05:00'),
(18, 13, 'login', NULL, '2026-12-02 08:40:00'),
(19, 17, 'login', NULL, '2026-12-02 15:45:00'),
(20, 8, 'logout', NULL, '2026-12-02 17:20:00');

CREATE TABLE `notifikasi` (
  `id_notifikasi` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `judul` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `pesan` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `target_page` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'home',
  `target_tab` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `dibaca` tinyint(1) NOT NULL DEFAULT '0',
  `dibuat_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `notifikasi` (`id_notifikasi`, `nip`, `judul`, `pesan`, `target_page`, `target_tab`, `dibaca`, `dibuat_pada`) VALUES
(1, '1002', 'Pengajuan Cuti baru', 'Sari Anggraini mengajukan Cuti (2026-10-12 s.d. 2026-10-14).', 'appr', NULL, 1, '2026-10-01 09:20:00'),
(2, '1003', 'Pengajuan Cuti disetujui', 'Pengajuan Cuti (2026-10-12 s.d. 2026-10-14) telah disetujui.', 'cuti', NULL, 1, '2026-10-02 10:20:00'),
(3, '1002', 'Pengajuan Cuti baru', 'Sinta Dewi mengajukan Cuti (2026-10-26 s.d. 2026-10-28).', 'appr', NULL, 1, '2026-10-15 09:40:00'),
(4, '1018', 'Pengajuan Cuti disetujui', 'Pengajuan Cuti (2026-10-26 s.d. 2026-10-28) telah disetujui.', 'cuti', NULL, 1, '2026-10-16 10:40:00'),
(5, '1011', 'Pengajuan Cuti baru', 'Putri Maharani mengajukan Cuti (2026-11-09 s.d. 2026-11-10).', 'appr', NULL, 1, '2026-11-02 08:50:00'),
(6, '1001', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(7, '1002', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(8, '1003', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 0, '2026-11-02 16:00:00'),
(9, '1004', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(10, '1005', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(11, '1006', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(12, '1007', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(13, '1008', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 0, '2026-11-02 16:00:00'),
(14, '1009', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(15, '1010', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(16, '1011', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(17, '1012', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(18, '1013', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(19, '1014', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(20, '1015', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(21, '1016', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(22, '1017', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(23, '1018', 'Slip gaji tersedia', 'Slip gaji periode 2026-10 telah diterbitkan.', 'slip', NULL, 1, '2026-11-02 16:00:00'),
(24, '1005', 'Pengajuan Cuti disetujui', 'Pengajuan Cuti (2026-11-09 s.d. 2026-11-10) telah disetujui.', 'cuti', NULL, 1, '2026-11-03 09:50:00'),
(25, '1013', 'Pengajuan Izin Sakit baru', 'Larasati Putri mengajukan Izin Sakit (2026-11-05 s.d. 2026-11-06).', 'appr', NULL, 1, '2026-11-05 07:50:00'),
(26, '1014', 'Pengajuan Izin Sakit disetujui', 'Pengajuan Izin Sakit (2026-11-05 s.d. 2026-11-06) telah disetujui.', 'cuti', NULL, 1, '2026-11-06 08:50:00'),
(27, '1012', 'Pengajuan Izin baru', 'Andi Saputra mengajukan Izin (2026-11-12 s.d. 2026-11-12).', 'appr', NULL, 1, '2026-11-10 13:00:00'),
(28, '1002', 'Pengajuan Izin baru', 'Nadia Kusuma mengajukan Izin (2026-11-13 s.d. 2026-11-13).', 'appr', NULL, 1, '2026-11-11 10:20:00'),
(29, '1006', 'Pengajuan Izin ditolak', 'Alasan: Lampirkan bukti pengurusan terlebih dahulu', 'cuti', NULL, 1, '2026-11-11 14:00:00'),
(30, '1007', 'Pengajuan Izin disetujui', 'Pengajuan Izin (2026-11-13 s.d. 2026-11-13) telah disetujui.', 'cuti', NULL, 1, '2026-11-12 11:20:00'),
(31, '1002', 'Pengajuan Izin Sakit baru', 'Fajar Nugroho mengajukan Izin Sakit (2026-11-18 s.d. 2026-11-19).', 'appr', NULL, 1, '2026-11-18 07:25:00'),
(32, '1009', 'Pengajuan Izin Sakit disetujui', 'Pengajuan Izin Sakit (2026-11-18 s.d. 2026-11-19) telah disetujui.', 'cuti', NULL, 1, '2026-11-19 08:25:00'),
(33, '1002', 'Pengajuan Cuti baru', 'Sari Anggraini mengajukan Cuti (2026-11-30 s.d. 2026-12-01).', 'appr', NULL, 1, '2026-11-20 10:15:00'),
(34, '1003', 'Pengajuan Cuti disetujui', 'Pengajuan Cuti (2026-11-30 s.d. 2026-12-01) telah disetujui.', 'cuti', NULL, 1, '2026-11-21 11:15:00'),
(35, '1011', 'Pengajuan Izin baru', 'Putri Maharani mengajukan Izin (2026-11-26 s.d. 2026-11-26).', 'appr', NULL, 1, '2026-11-23 09:10:00'),
(36, '1002', 'Pengajuan Izin Sakit baru', 'Dewi Lestari mengajukan Izin Sakit (2026-11-24 s.d. 2026-11-24).', 'appr', NULL, 1, '2026-11-24 07:40:00'),
(37, '1005', 'Pengajuan Izin disetujui', 'Pengajuan Izin (2026-11-26 s.d. 2026-11-26) telah disetujui.', 'cuti', NULL, 1, '2026-11-24 10:10:00'),
(38, '1010', 'Pengajuan Izin Sakit disetujui', 'Pengajuan Izin Sakit (2026-11-24 s.d. 2026-11-24) telah disetujui.', 'cuti', NULL, 1, '2026-11-25 08:40:00'),
(39, '1002', 'Pengajuan Cuti baru', 'Bagas Pratama mengajukan Cuti (2026-12-07 s.d. 2026-12-09).', 'appr', NULL, 1, '2026-11-25 10:00:00'),
(40, '1002', 'Pengajuan Cuti baru', 'Reza Mahendra mengajukan Cuti (2026-12-21 s.d. 2026-12-22).', 'appr', NULL, 1, '2026-11-26 09:00:00'),
(41, '1004', 'Pengajuan Cuti ditolak', 'Alasan: Bertepatan dengan jadwal rilis aplikasi', 'cuti', NULL, 1, '2026-11-26 11:00:00'),
(42, '1002', 'Pengajuan Cuti baru', 'Dewi Lestari mengajukan Cuti (2026-12-18 s.d. 2026-12-19).', 'appr', NULL, 1, '2026-11-27 10:30:00'),
(43, '1013', 'Pengajuan Cuti baru', 'Larasati Putri mengajukan Cuti (2026-12-28 s.d. 2026-12-30).', 'appr', NULL, 1, '2026-11-27 16:10:00'),
(44, '1002', 'Permintaan pembatalan cuti', 'Reza Mahendra mengajukan pembatalan cuti.', 'appr', NULL, 0, '2026-11-28 09:00:00'),
(45, '1014', 'Pengajuan Cuti disetujui', 'Pengajuan Cuti (2026-12-28 s.d. 2026-12-30) telah disetujui.', 'cuti', NULL, 1, '2026-11-28 17:10:00'),
(46, '1002', 'Permintaan pembatalan cuti', 'Dewi Lestari mengajukan pembatalan cuti.', 'appr', NULL, 1, '2026-11-29 10:30:00'),
(47, '1010', 'Pembatalan cuti disetujui', 'Pengajuan Cuti (2026-12-18 s.d. 2026-12-19) telah dibatalkan.', 'cuti', NULL, 1, '2026-11-30 10:30:00'),
(48, '1002', 'Pengajuan Cuti baru', 'Nadia Kusuma mengajukan Cuti (2026-12-10 s.d. 2026-12-12).', 'appr', NULL, 0, '2026-11-30 14:20:00'),
(49, '1002', 'Pengajuan Izin baru', 'Reza Mahendra mengajukan Izin (2026-12-03 s.d. 2026-12-03).', 'appr', NULL, 1, '2026-12-01 11:05:00'),
(50, '1012', 'Pengajuan Cuti baru', 'Andi Saputra mengajukan Cuti (2026-12-15 s.d. 2026-12-16).', 'appr', NULL, 0, '2026-12-02 09:30:00'),
(51, '1008', 'Pengajuan Izin disetujui', 'Pengajuan Izin (2026-12-03 s.d. 2026-12-03) telah disetujui.', 'cuti', NULL, 0, '2026-12-02 12:05:00'),
(52, '1002', 'Pengajuan Izin baru', 'Ilham Akbar mengajukan Izin (2026-12-04 s.d. 2026-12-04).', 'appr', NULL, 0, '2026-12-02 15:45:00');

CREATE TABLE `penggajian` (
  `id_penggajian` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `periode` char(7) COLLATE utf8mb4_unicode_ci NOT NULL,
  `gaji_pokok` decimal(12,2) NOT NULL,
  `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `potongan` decimal(12,2) NOT NULL DEFAULT '0.00',
  `adjustment` decimal(12,2) NOT NULL DEFAULT '0.00',
  `keterangan_adjustment` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `total_gaji` decimal(13,2) GENERATED ALWAYS AS ((((`gaji_pokok` + `tunjangan`) - `potongan`) + `adjustment`)) STORED,
  `status` enum('draft','final','closed') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'draft'
) ;

INSERT INTO `penggajian` (`id_penggajian`, `nip`, `periode`, `gaji_pokok`, `tunjangan`, `potongan`, `adjustment`, `keterangan_adjustment`, `status`) VALUES
(1, '1001', '2026-10', 8500000.00, 1200000.00, 0.00, 0.00, NULL, 'closed'),
(2, '1002', '2026-10', 12000000.00, 2000000.00, 0.00, 0.00, NULL, 'closed'),
(3, '1003', '2026-10', 7500000.00, 900000.00, 50000.00, 0.00, NULL, 'closed'),
(4, '1004', '2026-10', 7800000.00, 900000.00, 25000.00, 500000.00, 'Bonus penyelesaian modul', 'closed'),
(5, '1005', '2026-10', 6800000.00, 700000.00, 75000.00, 0.00, NULL, 'closed'),
(6, '1006', '2026-10', 6500000.00, 600000.00, 0.00, 0.00, NULL, 'closed'),
(7, '1007', '2026-10', 7500000.00, 900000.00, 0.00, 0.00, NULL, 'closed'),
(8, '1008', '2026-10', 7200000.00, 800000.00, 0.00, 0.00, NULL, 'closed'),
(9, '1009', '2026-10', 9000000.00, 1200000.00, 50000.00, -150000.00, 'Koreksi kelebihan bayar bulan lalu', 'closed'),
(10, '1010', '2026-10', 8000000.00, 1000000.00, 0.00, 0.00, NULL, 'closed'),
(11, '1011', '2026-10', 10500000.00, 1600000.00, 0.00, 0.00, NULL, 'closed'),
(12, '1012', '2026-10', 10000000.00, 1500000.00, 0.00, 0.00, NULL, 'closed'),
(13, '1013', '2026-10', 11000000.00, 1800000.00, 0.00, 0.00, NULL, 'closed'),
(14, '1014', '2026-10', 6800000.00, 750000.00, 25000.00, 0.00, NULL, 'closed'),
(15, '1015', '2026-10', 7500000.00, 850000.00, 0.00, 0.00, NULL, 'closed'),
(16, '1016', '2026-10', 11500000.00, 1900000.00, 0.00, 0.00, NULL, 'closed'),
(17, '1017', '2026-10', 6200000.00, 500000.00, 0.00, 0.00, NULL, 'closed'),
(18, '1018', '2026-10', 7800000.00, 900000.00, 0.00, 0.00, NULL, 'closed'),
(19, '1001', '2026-11', 8500000.00, 1200000.00, 0.00, 0.00, NULL, 'draft'),
(20, '1002', '2026-11', 12000000.00, 2000000.00, 0.00, 0.00, NULL, 'draft'),
(21, '1003', '2026-11', 7500000.00, 900000.00, 25000.00, 250000.00, 'Lembur akhir pekan', 'draft'),
(22, '1004', '2026-11', 7800000.00, 900000.00, 25000.00, 0.00, NULL, 'draft'),
(23, '1005', '2026-11', 6800000.00, 700000.00, 25000.00, 0.00, NULL, 'draft'),
(24, '1006', '2026-11', 6500000.00, 600000.00, 100000.00, 0.00, NULL, 'draft'),
(25, '1007', '2026-11', 7500000.00, 900000.00, 25000.00, 0.00, NULL, 'draft'),
(26, '1008', '2026-11', 7200000.00, 800000.00, 25000.00, 0.00, NULL, 'draft'),
(27, '1009', '2026-11', 9000000.00, 1200000.00, 50000.00, 0.00, NULL, 'draft'),
(28, '1010', '2026-11', 8000000.00, 1000000.00, 75000.00, 0.00, NULL, 'draft'),
(29, '1011', '2026-11', 10500000.00, 1600000.00, 0.00, 0.00, NULL, 'draft'),
(30, '1012', '2026-11', 10000000.00, 1500000.00, 0.00, 0.00, NULL, 'draft'),
(31, '1013', '2026-11', 11000000.00, 1800000.00, 0.00, 0.00, NULL, 'draft'),
(32, '1014', '2026-11', 6800000.00, 750000.00, 100000.00, 0.00, NULL, 'draft'),
(33, '1015', '2026-11', 7500000.00, 850000.00, 0.00, 0.00, NULL, 'draft'),
(34, '1016', '2026-11', 11500000.00, 1900000.00, 0.00, 0.00, NULL, 'draft'),
(35, '1017', '2026-11', 6200000.00, 500000.00, 50000.00, 0.00, NULL, 'draft');

DELIMITER $$
CREATE TRIGGER `trg_penggajian_kunci_bu` BEFORE UPDATE ON `penggajian` FOR EACH ROW BEGIN
  IF OLD.status = 'closed' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Data penggajian yang sudah closed tidak dapat diubah.';
  END IF;
END
$$
DELIMITER ;

CREATE TABLE `pengguna` (
  `id_pengguna` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `username` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` enum('Admin HR','Manajer','Karyawan') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Karyawan',
  `status_akun` enum('aktif','terkunci') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'aktif',
  `percobaan_gagal` tinyint UNSIGNED NOT NULL DEFAULT '0'
) ;

INSERT INTO `pengguna` (`id_pengguna`, `nip`, `username`, `password`, `role`, `status_akun`, `percobaan_gagal`) VALUES
(1, '1001', 'admin', '$2y$10$RkUavkMaNaoB06FZgNuGEu/fY8BmMsNdSCKwNDLD20TbjqZ.B1ety', 'Admin HR', 'aktif', 0),
(2, '1002', 'manajer', '$2y$10$izQgHcA2zSIhSApJF9N20Oxl2Y4HQCtAKSv0wkKHwlEcw2ktcp3Ju', 'Manajer', 'aktif', 0),
(3, '1003', 'karyawan', '$2y$10$.I16edGhbJe6Cbupr3uwGePTW4p1TwrMR/gghyWB9Dm.QdZ9IVg5i', 'Karyawan', 'aktif', 0),
(4, '1004', 'bagas', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(5, '1005', 'putri', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(6, '1006', 'andi', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(7, '1007', 'nadia', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(8, '1008', 'reza', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(9, '1009', 'fajar', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(10, '1010', 'dewi', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(11, '1011', 'hendra', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Manajer', 'aktif', 0),
(12, '1012', 'citra', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Manajer', 'aktif', 0),
(13, '1013', 'bayu', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Manajer', 'aktif', 0),
(14, '1014', 'larasati', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(15, '1015', 'rizky', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Manajer', 'aktif', 0),
(16, '1016', 'tania', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Manajer', 'aktif', 0),
(17, '1017', 'ilham', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'aktif', 0),
(18, '1018', 'sinta', '$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW', 'Karyawan', 'terkunci', 0);

DELIMITER $$
CREATE TRIGGER `trg_pengguna_log_au` AFTER UPDATE ON `pengguna` FOR EACH ROW BEGIN
  IF OLD.status_akun <> NEW.status_akun THEN
    INSERT INTO log_aktivitas (id_pengguna, jenis_aktivitas, keterangan)
    VALUES (NEW.id_pengguna,
            IF(NEW.status_akun = 'terkunci', 'kunci_akun', 'buka_akun'),
            CONCAT('Status akun: ', OLD.status_akun, ' -> ', NEW.status_akun));
  END IF;
END
$$
DELIMITER ;

CREATE TABLE `presensi` (
  `id_presensi` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tanggal` date NOT NULL,
  `jam_check_in` time DEFAULT NULL,
  `jam_check_out` time DEFAULT NULL,
  `latitude` decimal(9,6) DEFAULT NULL,
  `longitude` decimal(9,6) DEFAULT NULL,
  `selfie` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status_kehadiran` enum('hadir','terlambat','izin','cuti','alpha') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'hadir'
) ;

INSERT INTO `presensi` (`id_presensi`, `nip`, `tanggal`, `jam_check_in`, `jam_check_out`, `latitude`, `longitude`, `selfie`, `status_kehadiran`) VALUES
(1, '1003', '2026-11-16', '08:13:25', '17:18:18', -5.364464, 105.242806, 'uploads/selfie_1003_20261116_081325.jpg', 'hadir'),
(2, '1004', '2026-11-16', '07:41:34', '17:29:46', -5.364863, 105.243248, 'uploads/selfie_1004_20261116_074134.jpg', 'hadir'),
(3, '1005', '2026-11-16', '07:47:39', '17:44:05', -5.364496, 105.243105, 'uploads/selfie_1005_20261116_074739.jpg', 'hadir'),
(4, '1006', '2026-11-16', '07:39:21', '17:19:52', -5.364255, 105.242829, 'uploads/selfie_1006_20261116_073921.jpg', 'hadir'),
(5, '1007', '2026-11-16', '07:35:56', '17:28:06', -5.364307, 105.243424, 'uploads/selfie_1007_20261116_073556.jpg', 'hadir'),
(6, '1008', '2026-11-16', '07:36:03', '17:03:54', -5.364923, 105.242718, 'uploads/selfie_1008_20261116_073603.jpg', 'hadir'),
(7, '1009', '2026-11-16', '08:54:18', '17:39:21', -5.364210, 105.243386, 'uploads/selfie_1009_20261116_085418.jpg', 'terlambat'),
(8, '1010', '2026-11-16', '08:06:07', '17:41:27', -5.364499, 105.243271, 'uploads/selfie_1010_20261116_080607.jpg', 'hadir'),
(9, '1014', '2026-11-16', '08:43:35', '17:21:34', -5.364514, 105.243175, 'uploads/selfie_1014_20261116_084335.jpg', 'terlambat'),
(10, '1017', '2026-11-16', '07:43:09', '17:25:32', -5.364311, 105.243245, 'uploads/selfie_1017_20261116_074309.jpg', 'hadir'),
(11, '1003', '2026-11-17', '08:01:33', '17:19:55', -5.364242, 105.242985, 'uploads/selfie_1003_20261117_080133.jpg', 'hadir'),
(12, '1004', '2026-11-17', '08:04:48', '17:01:36', -5.364775, 105.242964, 'uploads/selfie_1004_20261117_080448.jpg', 'hadir'),
(13, '1005', '2026-11-17', '07:43:21', '17:20:16', -5.364386, 105.242955, 'uploads/selfie_1005_20261117_074321.jpg', 'hadir'),
(14, '1006', '2026-11-17', '08:12:00', '17:23:22', -5.364842, 105.242745, 'uploads/selfie_1006_20261117_081200.jpg', 'hadir'),
(15, '1007', '2026-11-17', '07:46:04', '17:42:15', -5.364902, 105.242730, 'uploads/selfie_1007_20261117_074604.jpg', 'hadir'),
(16, '1008', '2026-11-17', '07:55:37', '17:01:57', -5.364660, 105.242801, 'uploads/selfie_1008_20261117_075537.jpg', 'hadir'),
(17, '1009', '2026-11-17', '08:00:44', '17:16:20', -5.364379, 105.243230, 'uploads/selfie_1009_20261117_080044.jpg', 'hadir'),
(18, '1010', '2026-11-17', '07:47:31', '17:37:03', -5.364977, 105.243274, 'uploads/selfie_1010_20261117_074731.jpg', 'hadir'),
(19, '1014', '2026-11-17', '08:12:52', '17:27:05', -5.364289, 105.243329, 'uploads/selfie_1014_20261117_081252.jpg', 'hadir'),
(20, '1017', '2026-11-17', '07:36:07', '17:18:53', -5.364567, 105.243034, 'uploads/selfie_1017_20261117_073607.jpg', 'hadir'),
(21, '1003', '2026-11-18', '07:44:27', '17:42:47', -5.364525, 105.243372, 'uploads/selfie_1003_20261118_074427.jpg', 'hadir'),
(22, '1004', '2026-11-18', '08:10:05', '18:04:00', -5.364727, 105.243116, 'uploads/selfie_1004_20261118_081005.jpg', 'hadir'),
(23, '1005', '2026-11-18', '07:38:50', '17:44:54', -5.364327, 105.243202, 'uploads/selfie_1005_20261118_073850.jpg', 'hadir'),
(24, '1006', '2026-11-18', '07:38:58', '17:15:08', -5.364457, 105.243390, 'uploads/selfie_1006_20261118_073858.jpg', 'hadir'),
(25, '1007', '2026-11-18', '08:02:14', '17:24:34', -5.364239, 105.242886, 'uploads/selfie_1007_20261118_080214.jpg', 'hadir'),
(26, '1008', '2026-11-18', '07:58:27', '17:13:43', -5.364700, 105.243067, 'uploads/selfie_1008_20261118_075827.jpg', 'hadir'),
(27, '1009', '2026-11-18', NULL, NULL, NULL, NULL, NULL, 'izin'),
(28, '1010', '2026-11-18', '08:07:21', '17:39:38', -5.364750, 105.242827, 'uploads/selfie_1010_20261118_080721.jpg', 'hadir'),
(29, '1014', '2026-11-18', '08:08:05', '17:00:21', -5.364240, 105.243351, 'uploads/selfie_1014_20261118_080805.jpg', 'hadir'),
(30, '1017', '2026-11-18', '08:02:52', '17:02:33', -5.364489, 105.242767, 'uploads/selfie_1017_20261118_080252.jpg', 'hadir'),
(31, '1003', '2026-11-19', '07:53:05', '17:44:00', -5.364428, 105.242781, 'uploads/selfie_1003_20261119_075305.jpg', 'hadir'),
(32, '1004', '2026-11-19', '08:11:24', '17:14:49', -5.364320, 105.243256, 'uploads/selfie_1004_20261119_081124.jpg', 'hadir'),
(33, '1005', '2026-11-19', '07:38:02', '17:26:50', -5.364696, 105.243471, 'uploads/selfie_1005_20261119_073802.jpg', 'hadir'),
(34, '1006', '2026-11-19', '07:45:47', '17:34:43', -5.364916, 105.242814, 'uploads/selfie_1006_20261119_074547.jpg', 'hadir'),
(35, '1007', '2026-11-19', '08:12:22', '17:17:50', -5.364752, 105.243290, 'uploads/selfie_1007_20261119_081222.jpg', 'hadir'),
(36, '1008', '2026-11-19', '07:47:57', '17:11:04', -5.364281, 105.242936, 'uploads/selfie_1008_20261119_074757.jpg', 'hadir'),
(37, '1009', '2026-11-19', NULL, NULL, NULL, NULL, NULL, 'izin'),
(38, '1010', '2026-11-19', '07:44:08', '17:26:31', -5.364849, 105.243298, 'uploads/selfie_1010_20261119_074408.jpg', 'hadir'),
(39, '1014', '2026-11-19', '08:57:21', '17:44:13', -5.364616, 105.243038, 'uploads/selfie_1014_20261119_085721.jpg', 'terlambat'),
(40, '1017', '2026-11-19', '08:11:41', '17:11:39', -5.364422, 105.242724, 'uploads/selfie_1017_20261119_081141.jpg', 'hadir'),
(41, '1003', '2026-11-20', '07:44:52', '17:11:11', -5.364977, 105.242793, 'uploads/selfie_1003_20261120_074452.jpg', 'hadir'),
(42, '1004', '2026-11-20', '07:35:08', '17:25:34', -5.364949, 105.242942, 'uploads/selfie_1004_20261120_073508.jpg', 'hadir'),
(43, '1005', '2026-11-20', '07:51:56', '17:08:38', -5.364915, 105.242961, 'uploads/selfie_1005_20261120_075156.jpg', 'hadir'),
(44, '1006', '2026-11-20', '08:20:59', '17:26:01', -5.364790, 105.242941, 'uploads/selfie_1006_20261120_082059.jpg', 'terlambat'),
(45, '1007', '2026-11-20', '08:48:23', '17:34:02', -5.364903, 105.243115, 'uploads/selfie_1007_20261120_084823.jpg', 'terlambat'),
(46, '1008', '2026-11-20', '08:06:07', '17:39:57', -5.364724, 105.242755, 'uploads/selfie_1008_20261120_080607.jpg', 'hadir'),
(47, '1009', '2026-11-20', '08:08:46', '17:21:18', -5.364788, 105.243230, 'uploads/selfie_1009_20261120_080846.jpg', 'hadir'),
(48, '1010', '2026-11-20', '08:45:31', '17:34:33', -5.364551, 105.242958, 'uploads/selfie_1010_20261120_084531.jpg', 'terlambat'),
(49, '1014', '2026-11-20', '08:08:40', '17:27:30', -5.364749, 105.242857, 'uploads/selfie_1014_20261120_080840.jpg', 'hadir'),
(50, '1017', '2026-11-20', '07:58:47', '17:23:54', -5.364672, 105.243343, 'uploads/selfie_1017_20261120_075847.jpg', 'hadir'),
(51, '1003', '2026-11-23', '07:45:32', '17:30:09', -5.364406, 105.243225, 'uploads/selfie_1003_20261123_074532.jpg', 'hadir'),
(52, '1004', '2026-11-23', '08:34:16', '17:22:27', -5.364331, 105.242956, 'uploads/selfie_1004_20261123_083416.jpg', 'terlambat'),
(53, '1005', '2026-11-23', '08:05:20', '17:17:59', -5.364884, 105.243202, 'uploads/selfie_1005_20261123_080520.jpg', 'hadir'),
(54, '1006', '2026-11-23', '07:44:47', '17:38:19', -5.364382, 105.242914, 'uploads/selfie_1006_20261123_074447.jpg', 'hadir'),
(55, '1007', '2026-11-23', '08:02:23', '17:27:16', -5.364983, 105.243273, 'uploads/selfie_1007_20261123_080223.jpg', 'hadir'),
(56, '1008', '2026-11-23', '07:57:59', '17:06:29', -5.364457, 105.243438, 'uploads/selfie_1008_20261123_075759.jpg', 'hadir'),
(57, '1009', '2026-11-23', '08:12:18', '17:35:16', -5.364832, 105.242982, 'uploads/selfie_1009_20261123_081218.jpg', 'hadir'),
(58, '1010', '2026-11-23', '08:02:17', '17:11:48', -5.364992, 105.243147, 'uploads/selfie_1010_20261123_080217.jpg', 'hadir'),
(59, '1014', '2026-11-23', '07:57:48', '17:39:31', -5.364485, 105.243032, 'uploads/selfie_1014_20261123_075748.jpg', 'hadir'),
(60, '1017', '2026-11-23', '08:07:29', '17:32:58', -5.364729, 105.242730, 'uploads/selfie_1017_20261123_080729.jpg', 'hadir'),
(61, '1003', '2026-11-24', '07:43:14', '17:18:20', -5.364739, 105.243324, 'uploads/selfie_1003_20261124_074314.jpg', 'hadir'),
(62, '1004', '2026-11-24', '08:10:09', '17:18:54', -5.364502, 105.242996, 'uploads/selfie_1004_20261124_081009.jpg', 'hadir'),
(63, '1005', '2026-11-24', '07:47:48', '17:36:47', -5.364385, 105.243486, 'uploads/selfie_1005_20261124_074748.jpg', 'hadir'),
(64, '1006', '2026-11-24', '08:30:58', '17:31:38', -5.364835, 105.243239, 'uploads/selfie_1006_20261124_083058.jpg', 'terlambat'),
(65, '1007', '2026-11-24', '07:40:45', '17:38:44', -5.364666, 105.243117, 'uploads/selfie_1007_20261124_074045.jpg', 'hadir'),
(66, '1008', '2026-11-24', '07:44:05', '17:07:22', -5.364977, 105.243451, 'uploads/selfie_1008_20261124_074405.jpg', 'hadir'),
(67, '1009', '2026-11-24', '08:53:33', '17:35:02', -5.364209, 105.243491, 'uploads/selfie_1009_20261124_085333.jpg', 'terlambat'),
(68, '1010', '2026-11-24', NULL, NULL, NULL, NULL, NULL, 'izin'),
(69, '1014', '2026-11-24', '07:58:17', '17:23:27', -5.364722, 105.243185, 'uploads/selfie_1014_20261124_075817.jpg', 'hadir'),
(70, '1017', '2026-11-24', '07:57:19', '18:13:00', -5.364971, 105.243092, 'uploads/selfie_1017_20261124_075719.jpg', 'hadir'),
(71, '1003', '2026-11-25', '08:40:59', '17:17:19', -5.364331, 105.243073, 'uploads/selfie_1003_20261125_084059.jpg', 'terlambat'),
(72, '1004', '2026-11-25', '08:09:58', '17:27:18', -5.364757, 105.243165, 'uploads/selfie_1004_20261125_080958.jpg', 'hadir'),
(73, '1005', '2026-11-25', '07:39:24', '17:44:03', -5.364471, 105.243246, 'uploads/selfie_1005_20261125_073924.jpg', 'hadir'),
(74, '1006', '2026-11-25', '07:55:23', '17:32:56', -5.364507, 105.243382, 'uploads/selfie_1006_20261125_075523.jpg', 'hadir'),
(75, '1007', '2026-11-25', '07:57:11', '17:33:23', -5.364746, 105.242972, 'uploads/selfie_1007_20261125_075711.jpg', 'hadir'),
(76, '1008', '2026-11-25', '08:54:22', '17:11:54', -5.364393, 105.243471, 'uploads/selfie_1008_20261125_085422.jpg', 'terlambat'),
(77, '1009', '2026-11-25', '08:11:02', '17:35:32', -5.364305, 105.243204, 'uploads/selfie_1009_20261125_081102.jpg', 'hadir'),
(78, '1010', '2026-11-25', '07:49:39', '17:27:00', -5.364629, 105.242868, 'uploads/selfie_1010_20261125_074939.jpg', 'hadir'),
(79, '1014', '2026-11-25', '08:10:56', '17:08:38', -5.364589, 105.243333, 'uploads/selfie_1014_20261125_081056.jpg', 'hadir'),
(80, '1017', '2026-11-25', NULL, NULL, NULL, NULL, NULL, 'alpha'),
(81, '1003', '2026-11-26', '08:08:21', '17:09:19', -5.364553, 105.243372, 'uploads/selfie_1003_20261126_080821.jpg', 'hadir'),
(82, '1004', '2026-11-26', '08:01:45', '17:36:21', -5.364508, 105.243131, 'uploads/selfie_1004_20261126_080145.jpg', 'hadir'),
(83, '1005', '2026-11-26', NULL, NULL, NULL, NULL, NULL, 'izin'),
(84, '1006', '2026-11-26', '08:53:38', '17:10:27', -5.364417, 105.242805, 'uploads/selfie_1006_20261126_085338.jpg', 'terlambat'),
(85, '1007', '2026-11-26', '07:39:10', '17:02:21', -5.364776, 105.242939, 'uploads/selfie_1007_20261126_073910.jpg', 'hadir'),
(86, '1008', '2026-11-26', '07:44:30', '17:18:15', -5.364230, 105.243254, 'uploads/selfie_1008_20261126_074430.jpg', 'hadir'),
(87, '1009', '2026-11-26', '07:53:56', '17:12:44', -5.364446, 105.243301, 'uploads/selfie_1009_20261126_082729.jpg', 'hadir'),
(88, '1010', '2026-11-26', '08:03:15', '17:43:46', -5.364502, 105.243430, 'uploads/selfie_1010_20261126_080315.jpg', 'hadir'),
(89, '1014', '2026-11-26', '07:55:31', '17:15:04', -5.364588, 105.243410, 'uploads/selfie_1014_20261126_075531.jpg', 'hadir'),
(90, '1017', '2026-11-26', '08:43:46', '17:10:34', -5.364280, 105.242817, 'uploads/selfie_1017_20261126_084346.jpg', 'terlambat'),
(91, '1003', '2026-11-27', '08:07:08', '17:00:30', -5.364953, 105.242982, 'uploads/selfie_1003_20261127_080708.jpg', 'hadir'),
(92, '1004', '2026-11-27', '07:52:33', '17:22:26', -5.364395, 105.242831, 'uploads/selfie_1004_20261127_075233.jpg', 'hadir'),
(93, '1005', '2026-11-27', '08:22:08', '17:28:51', -5.364469, 105.242860, 'uploads/selfie_1005_20261127_082208.jpg', 'terlambat'),
(94, '1006', '2026-11-27', '07:51:27', '17:15:20', -5.364471, 105.243096, 'uploads/selfie_1006_20261127_075127.jpg', 'hadir'),
(95, '1007', '2026-11-27', '08:11:34', '18:04:00', -5.364423, 105.243068, 'uploads/selfie_1007_20261127_081134.jpg', 'hadir'),
(96, '1008', '2026-11-27', '07:49:16', '17:21:04', -5.364497, 105.243052, 'uploads/selfie_1008_20261127_074916.jpg', 'hadir'),
(97, '1009', '2026-11-27', '08:07:53', '17:06:15', -5.364297, 105.242869, 'uploads/selfie_1009_20261127_080753.jpg', 'hadir'),
(98, '1010', '2026-11-27', '08:21:22', '17:24:09', -5.364428, 105.243198, 'uploads/selfie_1010_20261127_082122.jpg', 'terlambat'),
(99, '1014', '2026-11-27', '08:27:45', '17:13:53', -5.364487, 105.242851, 'uploads/selfie_1014_20261127_082745.jpg', 'terlambat'),
(100, '1017', '2026-11-27', '08:04:12', '17:02:04', -5.364562, 105.242816, 'uploads/selfie_1017_20261127_080412.jpg', 'hadir'),
(101, '1003', '2026-11-30', NULL, NULL, NULL, NULL, NULL, 'cuti'),
(102, '1004', '2026-11-30', '07:53:20', '17:19:36', -5.364409, 105.243019, 'uploads/selfie_1004_20261130_075320.jpg', 'hadir'),
(103, '1005', '2026-11-30', '08:06:24', '17:18:38', -5.364328, 105.243091, 'uploads/selfie_1005_20261130_080624.jpg', 'hadir'),
(104, '1006', '2026-11-30', '08:25:49', '17:38:12', -5.364822, 105.242987, 'uploads/selfie_1006_20261130_082549.jpg', 'terlambat'),
(105, '1007', '2026-11-30', '07:38:17', '17:38:14', -5.364739, 105.242904, 'uploads/selfie_1007_20261130_073817.jpg', 'hadir'),
(106, '1008', '2026-11-30', '08:06:28', '17:31:59', -5.364723, 105.243361, 'uploads/selfie_1008_20261130_080628.jpg', 'hadir'),
(107, '1009', '2026-11-30', '08:11:12', '17:06:42', -5.364349, 105.242937, 'uploads/selfie_1009_20261130_081112.jpg', 'hadir'),
(108, '1010', '2026-11-30', '08:18:51', '17:04:47', -5.364578, 105.243062, 'uploads/selfie_1010_20261130_081851.jpg', 'terlambat'),
(109, '1014', '2026-11-30', '08:55:15', '17:31:11', -5.364509, 105.243133, 'uploads/selfie_1014_20261130_085515.jpg', 'terlambat'),
(110, '1017', '2026-11-30', '08:37:44', '17:09:10', -5.364979, 105.243013, 'uploads/selfie_1017_20261130_083744.jpg', 'terlambat'),
(111, '1003', '2026-12-01', NULL, NULL, NULL, NULL, NULL, 'cuti'),
(112, '1004', '2026-12-01', '07:55:59', '17:01:14', -5.364223, 105.243299, 'uploads/selfie_1004_20261201_083324.jpg', 'hadir'),
(113, '1005', '2026-12-01', '08:57:05', '17:35:33', -5.364904, 105.243471, 'uploads/selfie_1005_20261201_085705.jpg', 'terlambat'),
(114, '1006', '2026-12-01', '07:45:27', '17:20:57', -5.364233, 105.242894, 'uploads/selfie_1006_20261201_074527.jpg', 'hadir'),
(115, '1007', '2026-12-01', '08:06:59', '17:16:33', -5.364680, 105.243111, 'uploads/selfie_1007_20261201_080659.jpg', 'hadir'),
(116, '1008', '2026-12-01', '08:03:35', '17:02:49', -5.364609, 105.243177, 'uploads/selfie_1008_20261201_080335.jpg', 'hadir'),
(117, '1009', '2026-12-01', '07:42:45', '17:40:09', -5.364619, 105.243005, 'uploads/selfie_1009_20261201_074245.jpg', 'hadir'),
(118, '1010', '2026-12-01', '08:09:03', '17:14:55', -5.364692, 105.242727, 'uploads/selfie_1010_20261201_080903.jpg', 'hadir'),
(119, '1014', '2026-12-01', '07:44:34', '17:20:06', -5.364807, 105.243117, 'uploads/selfie_1014_20261201_074434.jpg', 'hadir'),
(120, '1017', '2026-12-01', '08:04:28', '17:39:37', -5.364979, 105.243182, 'uploads/selfie_1017_20261201_080428.jpg', 'hadir'),
(121, '1003', '2026-12-02', '08:11:12', '17:08:20', -5.364550, 105.243345, 'uploads/selfie_1003_20261202_081112.jpg', 'hadir'),
(122, '1004', '2026-12-02', '08:12:51', '17:11:36', -5.364634, 105.243346, 'uploads/selfie_1004_20261202_081251.jpg', 'hadir'),
(123, '1005', '2026-12-02', '08:03:23', '17:27:22', -5.364219, 105.242895, 'uploads/selfie_1005_20261202_080323.jpg', 'hadir'),
(124, '1006', '2026-12-02', '08:27:32', '17:35:49', -5.364787, 105.242999, 'uploads/selfie_1006_20261202_082732.jpg', 'terlambat'),
(125, '1007', '2026-12-02', '07:37:28', '17:14:55', -5.364435, 105.243205, 'uploads/selfie_1007_20261202_073728.jpg', 'hadir'),
(126, '1008', '2026-12-02', '07:42:53', '17:30:32', -5.364560, 105.242728, 'uploads/selfie_1008_20261202_074253.jpg', 'hadir'),
(127, '1009', '2026-12-02', '08:06:52', '17:35:11', -5.364496, 105.242728, 'uploads/selfie_1009_20261202_080652.jpg', 'hadir'),
(128, '1010', '2026-12-02', '07:47:58', '17:44:24', -5.364479, 105.243085, 'uploads/selfie_1010_20261202_074758.jpg', 'hadir'),
(129, '1014', '2026-12-02', '07:46:29', '17:44:30', -5.364948, 105.242864, 'uploads/selfie_1014_20261202_074629.jpg', 'hadir'),
(130, '1017', '2026-12-02', '07:37:58', '17:32:10', -5.364260, 105.242757, 'uploads/selfie_1017_20261202_073758.jpg', 'hadir');

DELIMITER $$
CREATE TRIGGER `trg_presensi_status_bi` BEFORE INSERT ON `presensi` FOR EACH ROW BEGIN
  IF NEW.jam_check_in IS NOT NULL AND NEW.status_kehadiran IN ('hadir','terlambat') THEN
    IF NEW.jam_check_in > '08:15:00' THEN
      SET NEW.status_kehadiran = 'terlambat';
    ELSE
      SET NEW.status_kehadiran = 'hadir';
    END IF;
  END IF;
END
$$
DELIMITER ;

CREATE TABLE `rekening_karyawan` (
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_bank` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `no_rekening` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_pemilik` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL
) ;

INSERT INTO `rekening_karyawan` (`nip`, `nama_bank`, `no_rekening`, `nama_pemilik`) VALUES
('1001', 'BCA', '1399869879', 'Rina Wulandari'),
('1002', 'BCA', '4170753645', 'Dimas Prakoso'),
('1003', 'BCA', '5188447294', 'Sari Anggraini'),
('1004', 'Mandiri', '6169871689768', 'Bagas Pratama'),
('1005', 'BNI', '8809320819', 'Putri Maharani'),
('1006', 'BRI', '672731778486488', 'Andi Saputra'),
('1007', 'BCA', '4400297875', 'Nadia Kusuma'),
('1008', 'Mandiri', '7680457178472', 'Reza Mahendra'),
('1009', 'BCA', '4751362701', 'Fajar Nugroho'),
('1010', 'BNI', '1933190845', 'Dewi Lestari'),
('1011', 'BCA', '7283792984', 'Hendra Wijaya'),
('1012', 'BRI', '948662836016105', 'Citra Ayu'),
('1013', 'Mandiri', '7547517799229', 'Bayu Setiawan'),
('1014', 'BCA', '9318603208', 'Larasati Putri'),
('1015', 'BNI', '0283822264', 'Rizky Ramadhan'),
('1016', 'BCA', '2524776472', 'Tania Permata'),
('1017', 'BRI', '587718841330175', 'Ilham Akbar'),
('1018', 'Mandiri', '5258983194893', 'Sinta Dewi');

CREATE TABLE `saldo_cuti` (
  `id_saldo` int UNSIGNED NOT NULL,
  `nip` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tahun` year NOT NULL,
  `jatah_cuti` tinyint UNSIGNED NOT NULL DEFAULT '12',
  `sisa_cuti` tinyint UNSIGNED NOT NULL DEFAULT '12'
) ;

INSERT INTO `saldo_cuti` (`id_saldo`, `nip`, `tahun`, `jatah_cuti`, `sisa_cuti`) VALUES
(1, '1001', '2026', 12, 12),
(2, '1002', '2026', 12, 12),
(3, '1003', '2026', 12, 7),
(4, '1004', '2026', 12, 12),
(5, '1005', '2026', 12, 10),
(6, '1006', '2026', 12, 12),
(7, '1007', '2026', 12, 12),
(8, '1008', '2026', 12, 10),
(9, '1009', '2026', 12, 12),
(10, '1010', '2026', 12, 12),
(11, '1011', '2026', 12, 12),
(12, '1012', '2026', 12, 12),
(13, '1013', '2026', 12, 12),
(14, '1014', '2026', 12, 9),
(15, '1015', '2026', 12, 12),
(16, '1016', '2026', 12, 12),
(17, '1017', '2026', 12, 12),
(18, '1018', '2026', 12, 9);

CREATE TABLE `slip_gaji` (
  `id_slip` int UNSIGNED NOT NULL,
  `id_penggajian` int UNSIGNED NOT NULL,
  `tanggal_dibuat` date NOT NULL,
  `file_pdf` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `slip_gaji` (`id_slip`, `id_penggajian`, `tanggal_dibuat`, `file_pdf`) VALUES
(1, 1, '2026-11-02', 'slip/1001_2026-10.pdf'),
(2, 2, '2026-11-02', 'slip/1002_2026-10.pdf'),
(3, 3, '2026-11-02', 'slip/1003_2026-10.pdf'),
(4, 4, '2026-11-02', 'slip/1004_2026-10.pdf'),
(5, 5, '2026-11-02', 'slip/1005_2026-10.pdf'),
(6, 6, '2026-11-02', 'slip/1006_2026-10.pdf'),
(7, 7, '2026-11-02', 'slip/1007_2026-10.pdf'),
(8, 8, '2026-11-02', 'slip/1008_2026-10.pdf'),
(9, 9, '2026-11-02', 'slip/1009_2026-10.pdf'),
(10, 10, '2026-11-02', 'slip/1010_2026-10.pdf'),
(11, 11, '2026-11-02', 'slip/1011_2026-10.pdf'),
(12, 12, '2026-11-02', 'slip/1012_2026-10.pdf'),
(13, 13, '2026-11-02', 'slip/1013_2026-10.pdf'),
(14, 14, '2026-11-02', 'slip/1014_2026-10.pdf'),
(15, 15, '2026-11-02', 'slip/1015_2026-10.pdf'),
(16, 16, '2026-11-02', 'slip/1016_2026-10.pdf'),
(17, 17, '2026-11-02', 'slip/1017_2026-10.pdf'),
(18, 18, '2026-11-02', 'slip/1018_2026-10.pdf');

ALTER TABLE `cuti_izin`
  ADD PRIMARY KEY (`id_pengajuan`),
  ADD KEY `idx_cuti_nip` (`nip`),
  ADD KEY `idx_cuti_status` (`status`),
  ADD KEY `idx_cuti_dokumen` (`id_dokumen`);

ALTER TABLE `divisi`
  ADD PRIMARY KEY (`id_divisi`),
  ADD UNIQUE KEY `uq_divisi_nama` (`nama_divisi`);

ALTER TABLE `dokumen_pendukung`
  ADD PRIMARY KEY (`id_dokumen`),
  ADD KEY `idx_dokumen_nip` (`nip`);

ALTER TABLE `jabatan`
  ADD PRIMARY KEY (`id_jabatan`),
  ADD UNIQUE KEY `uq_jabatan_divisi_nama` (`id_divisi`,`nama_jabatan`);

ALTER TABLE `karyawan`
  ADD PRIMARY KEY (`nip`),
  ADD UNIQUE KEY `uq_karyawan_nik` (`nik`),
  ADD UNIQUE KEY `uq_karyawan_npwp` (`npwp`),
  ADD UNIQUE KEY `uq_karyawan_email` (`email`),
  ADD KEY `fk_karyawan_jabatan` (`id_jabatan`),
  ADD KEY `fk_karyawan_atasan` (`nip_atasan`);

ALTER TABLE `koreksi_presensi`
  ADD PRIMARY KEY (`id_koreksi`),
  ADD UNIQUE KEY `uq_koreksi_tiket` (`tiket`),
  ADD KEY `idx_koreksi_presensi` (`id_presensi`);

ALTER TABLE `log_aktivitas`
  ADD PRIMARY KEY (`id_log`),
  ADD KEY `idx_log_pengguna_waktu` (`id_pengguna`,`waktu`);

ALTER TABLE `notifikasi`
  ADD PRIMARY KEY (`id_notifikasi`),
  ADD KEY `idx_notif_nip_id` (`nip`,`id_notifikasi`);

ALTER TABLE `penggajian`
  ADD PRIMARY KEY (`id_penggajian`),
  ADD UNIQUE KEY `uq_penggajian_nip_periode` (`nip`,`periode`),
  ADD KEY `idx_penggajian_periode` (`periode`);

ALTER TABLE `pengguna`
  ADD PRIMARY KEY (`id_pengguna`),
  ADD UNIQUE KEY `uq_pengguna_nip` (`nip`),
  ADD UNIQUE KEY `uq_pengguna_username` (`username`);

ALTER TABLE `presensi`
  ADD PRIMARY KEY (`id_presensi`),
  ADD UNIQUE KEY `uq_presensi_nip_tanggal` (`nip`,`tanggal`),
  ADD KEY `idx_presensi_tanggal` (`tanggal`);

ALTER TABLE `rekening_karyawan`
  ADD PRIMARY KEY (`nip`),
  ADD UNIQUE KEY `uq_rekening_bank_no` (`nama_bank`,`no_rekening`);

ALTER TABLE `saldo_cuti`
  ADD PRIMARY KEY (`id_saldo`),
  ADD UNIQUE KEY `uq_saldo_nip_tahun` (`nip`,`tahun`);

ALTER TABLE `slip_gaji`
  ADD PRIMARY KEY (`id_slip`),
  ADD UNIQUE KEY `uq_slip_penggajian` (`id_penggajian`);

ALTER TABLE `cuti_izin` MODIFY `id_pengajuan` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;
ALTER TABLE `divisi` MODIFY `id_divisi` smallint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;
ALTER TABLE `dokumen_pendukung` MODIFY `id_dokumen` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;
ALTER TABLE `jabatan` MODIFY `id_jabatan` smallint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;
ALTER TABLE `koreksi_presensi` MODIFY `id_koreksi` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;
ALTER TABLE `log_aktivitas` MODIFY `id_log` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;
ALTER TABLE `notifikasi` MODIFY `id_notifikasi` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;
ALTER TABLE `penggajian` MODIFY `id_penggajian` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=36;
ALTER TABLE `pengguna` MODIFY `id_pengguna` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;
ALTER TABLE `presensi` MODIFY `id_presensi` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=131;
ALTER TABLE `saldo_cuti` MODIFY `id_saldo` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;
ALTER TABLE `slip_gaji` MODIFY `id_slip` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`%` SQL SECURITY DEFINER VIEW `v_karyawan` AS SELECT `k`.`nip` AS `nip`, `k`.`nik` AS `nik`, `k`.`npwp` AS `npwp`, `k`.`nama_lengkap` AS `nama_lengkap`, `k`.`email` AS `email`, `k`.`no_telepon` AS `no_telepon`, `k`.`id_jabatan` AS `id_jabatan`, `j`.`nama_jabatan` AS `jabatan`, `d`.`id_divisi` AS `id_divisi`, `d`.`nama_divisi` AS `divisi`, `k`.`nip_atasan` AS `nip_atasan`, coalesce(`a`.`nama_lengkap`,'-') AS `atasan_langsung`, `k`.`tanggal_masuk` AS `tanggal_masuk`, `k`.`status_kepegawaian` AS `status_kepegawaian`, `k`.`status_aktif` AS `status_aktif`, `r`.`nama_bank` AS `nama_bank`, `r`.`no_rekening` AS `no_rekening`, `r`.`nama_pemilik` AS `nama_pemilik_rekening`, `k`.`gaji_pokok` AS `gaji_pokok`, `k`.`tunjangan` AS `tunjangan`, `k`.`foto` AS `foto` FROM ((((`karyawan` `k` join `jabatan` `j` on((`j`.`id_jabatan` = `k`.`id_jabatan`))) join `divisi` `d` on((`d`.`id_divisi` = `j`.`id_divisi`))) left join `karyawan` `a` on((`a`.`nip` = `k`.`nip_atasan`))) left join `rekening_karyawan` `r` on((`r`.`nip` = `k`.`nip`)));

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`%` SQL SECURITY DEFINER VIEW `v_pengajuan_cuti` AS SELECT `c`.`id_pengajuan` AS `id_pengajuan`, `c`.`nip` AS `nip`, `k`.`nama_lengkap` AS `nama_lengkap`, `d`.`nama_divisi` AS `divisi`, `j`.`nama_jabatan` AS `jabatan`, `c`.`jenis_pengajuan` AS `jenis_pengajuan`, `c`.`tanggal_mulai` AS `tanggal_mulai`, `c`.`tanggal_selesai` AS `tanggal_selesai`, `fn_lama_hari`(`c`.`tanggal_mulai`,`c`.`tanggal_selesai`) AS `lama_hari`, `c`.`alasan` AS `alasan`, `c`.`status` AS `status`, `c`.`alasan_penolakan` AS `alasan_penolakan`, `dp`.`nama_file` AS `file_dokumen`, `c`.`diajukan_pada` AS `diajukan_pada` FROM ((((`cuti_izin` `c` join `karyawan` `k` on((`k`.`nip` = `c`.`nip`))) join `jabatan` `j` on((`j`.`id_jabatan` = `k`.`id_jabatan`))) join `divisi` `d` on((`d`.`id_divisi` = `j`.`id_divisi`))) left join `dokumen_pendukung` `dp` on((`dp`.`id_dokumen` = `c`.`id_dokumen`)));

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`%` SQL SECURITY DEFINER VIEW `v_rekap_presensi_bulanan` AS SELECT date_format(`p`.`tanggal`,'%Y-%m') AS `bulan`, `d`.`nama_divisi` AS `divisi`, count(0) AS `total_presensi`, sum((`p`.`status_kehadiran` = 'hadir')) AS `total_hadir`, sum((`p`.`status_kehadiran` = 'terlambat')) AS `total_terlambat`, sum((`p`.`status_kehadiran` in ('izin','cuti'))) AS `total_izin_cuti`, sum((`p`.`status_kehadiran` = 'alpha')) AS `total_alpha` FROM (((`presensi` `p` join `karyawan` `k` on((`k`.`nip` = `p`.`nip`))) join `jabatan` `j` on((`j`.`id_jabatan` = `k`.`id_jabatan`))) join `divisi` `d` on((`d`.`id_divisi` = `j`.`id_divisi`))) GROUP BY date_format(`p`.`tanggal`,'%Y-%m'), `d`.`id_divisi`, `d`.`nama_divisi`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`%` SQL SECURITY DEFINER VIEW `v_slip_gaji` AS SELECT `s`.`id_slip` AS `id_slip`, `k`.`nip` AS `nip`, `k`.`nama_lengkap` AS `nama_lengkap`, `d`.`nama_divisi` AS `divisi`, `j`.`nama_jabatan` AS `jabatan`, `g`.`periode` AS `periode`, `g`.`gaji_pokok` AS `gaji_pokok`, `g`.`tunjangan` AS `tunjangan`, `g`.`potongan` AS `potongan`, `g`.`adjustment` AS `adjustment`, `g`.`total_gaji` AS `total_gaji`, `s`.`tanggal_dibuat` AS `tanggal_dibuat`, `s`.`file_pdf` AS `file_pdf` FROM ((((`slip_gaji` `s` join `penggajian` `g` on((`g`.`id_penggajian` = `s`.`id_penggajian`))) join `karyawan` `k` on((`k`.`nip` = `g`.`nip`))) join `jabatan` `j` on((`j`.`id_jabatan` = `k`.`id_jabatan`))) join `divisi` `d` on((`d`.`id_divisi` = `j`.`id_divisi`)));

ALTER TABLE `cuti_izin`
  ADD CONSTRAINT `fk_cuti_dokumen` FOREIGN KEY (`id_dokumen`) REFERENCES `dokumen_pendukung` (`id_dokumen`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_cuti_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `dokumen_pendukung`
  ADD CONSTRAINT `fk_dokumen_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `jabatan`
  ADD CONSTRAINT `fk_jabatan_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `karyawan`
  ADD CONSTRAINT `fk_karyawan_atasan` FOREIGN KEY (`nip_atasan`) REFERENCES `karyawan` (`nip`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_karyawan_jabatan` FOREIGN KEY (`id_jabatan`) REFERENCES `jabatan` (`id_jabatan`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `koreksi_presensi`
  ADD CONSTRAINT `fk_koreksi_presensi` FOREIGN KEY (`id_presensi`) REFERENCES `presensi` (`id_presensi`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `log_aktivitas`
  ADD CONSTRAINT `fk_log_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `notifikasi`
  ADD CONSTRAINT `fk_notif_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `penggajian`
  ADD CONSTRAINT `fk_penggajian_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `pengguna`
  ADD CONSTRAINT `fk_pengguna_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `presensi`
  ADD CONSTRAINT `fk_presensi_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `rekening_karyawan`
  ADD CONSTRAINT `fk_rekening_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `saldo_cuti`
  ADD CONSTRAINT `fk_saldo_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `slip_gaji`
  ADD CONSTRAINT `fk_slip_penggajian` FOREIGN KEY (`id_penggajian`) REFERENCES `penggajian` (`id_penggajian`) ON DELETE RESTRICT ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
