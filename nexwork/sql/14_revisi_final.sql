USE nexwork;

-- 1. Drop all FKs temporarily
ALTER TABLE `admin_hr` DROP FOREIGN KEY `fk_admin_pengguna`;
ALTER TABLE `cuti_izin` DROP FOREIGN KEY `fk_cuti_karyawan`;
ALTER TABLE `cuti_izin` DROP FOREIGN KEY `fk_cuti_pengguna`;
ALTER TABLE `dokumen_pendukung` DROP FOREIGN KEY `fk_dokumen_cuti`;
ALTER TABLE `jabatan` DROP FOREIGN KEY `fk_jabatan_divisi`;
ALTER TABLE `karyawan` DROP FOREIGN KEY `fk_karyawan_atasan`;
ALTER TABLE `karyawan` DROP FOREIGN KEY `fk_karyawan_jabatan`;
ALTER TABLE `manajer` DROP FOREIGN KEY `fk_manajer_divisi`;
ALTER TABLE `manajer` DROP FOREIGN KEY `fk_manajer_pengguna`;
ALTER TABLE `notifikasi` DROP FOREIGN KEY `fk_notifikasi_karyawan`;
ALTER TABLE `penggajian` DROP FOREIGN KEY `fk_penggajian_karyawan`;
ALTER TABLE `pengguna` DROP FOREIGN KEY `fk_pengguna_karyawan`;
ALTER TABLE `presensi` DROP FOREIGN KEY `fk_presensi_jam_kerja`;
ALTER TABLE `presensi` DROP FOREIGN KEY `fk_presensi_karyawan`;
ALTER TABLE `saldo_cuti` DROP FOREIGN KEY `fk_saldo_karyawan`;
ALTER TABLE `slip_gaji` DROP FOREIGN KEY `fk_slip_penggajian`;

-- 2. Rename all columns back from [table].[col] to [col]
ALTER TABLE `admin_hr`
  CHANGE COLUMN `admin_hr.id_admin` `id_admin` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `admin_hr.id_pengguna` `id_pengguna` int NOT NULL,
  CHANGE COLUMN `admin_hr.tingkat_akses` `tingkat_akses` varchar(30) NOT NULL DEFAULT 'Super Admin',
  CHANGE COLUMN `admin_hr.keterangan` `keterangan` varchar(50) NULL DEFAULT 'Administrator HR & Kepegawaian';

ALTER TABLE `audit_log`
  CHANGE COLUMN `audit_log.id_log` `id_log` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `audit_log.nama_tabel` `nama_tabel` varchar(40) NOT NULL,
  CHANGE COLUMN `audit_log.aksi` `aksi` enum('INSERT','UPDATE','DELETE') NOT NULL,
  CHANGE COLUMN `audit_log.id_referensi` `id_referensi` varchar(30) NOT NULL,
  CHANGE COLUMN `audit_log.keterangan` `keterangan` text NOT NULL,
  CHANGE COLUMN `audit_log.waktu_ubah` `waktu_ubah` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `cuti_izin`
  CHANGE COLUMN `cuti_izin.id_pengajuan` `id_pengajuan` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `cuti_izin.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `cuti_izin.jenis_pengajuan` `jenis_pengajuan` enum('Cuti','Izin','Izin Sakit') NOT NULL,
  CHANGE COLUMN `cuti_izin.tanggal_mulai` `tanggal_mulai` date NOT NULL,
  CHANGE COLUMN `cuti_izin.tanggal_selesai` `tanggal_selesai` date NOT NULL,
  CHANGE COLUMN `cuti_izin.alasan` `alasan` varchar(50) NULL DEFAULT NULL,
  CHANGE COLUMN `cuti_izin.status` `status` enum('menunggu','disetujui','ditolak','menunggu pembatalan','dibatalkan') NOT NULL DEFAULT 'menunggu',
  CHANGE COLUMN `cuti_izin.alasan_penolakan` `alasan_penolakan` varchar(100) NULL DEFAULT NULL,
  CHANGE COLUMN `cuti_izin.disetujui_oleh` `disetujui_oleh` int NULL DEFAULT NULL,
  CHANGE COLUMN `cuti_izin.diproses_pada` `diproses_pada` datetime NULL DEFAULT NULL;

ALTER TABLE `divisi`
  CHANGE COLUMN `divisi.id_divisi` `id_divisi` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `divisi.nama_divisi` `nama_divisi` varchar(50) NOT NULL,
  CHANGE COLUMN `divisi.keterangan` `keterangan` varchar(50) NULL DEFAULT NULL;

ALTER TABLE `dokumen_pendukung`
  CHANGE COLUMN `dokumen_pendukung.id_dokumen` `id_dokumen` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `dokumen_pendukung.id_pengajuan` `id_pengajuan` int NOT NULL,
  CHANGE COLUMN `dokumen_pendukung.jenis_dokumen` `jenis_dokumen` varchar(50) NOT NULL,
  CHANGE COLUMN `dokumen_pendukung.nama_file` `nama_file` varchar(150) NOT NULL,
  CHANGE COLUMN `dokumen_pendukung.format_file` `format_file` enum('pdf','jpg','jpeg','png') NOT NULL,
  CHANGE COLUMN `dokumen_pendukung.tanggal_file` `tanggal_file` date NULL DEFAULT NULL;

ALTER TABLE `jabatan`
  CHANGE COLUMN `jabatan.id_jabatan` `id_jabatan` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `jabatan.id_divisi` `id_divisi` int NOT NULL,
  CHANGE COLUMN `jabatan.nama_jabatan` `nama_jabatan` varchar(60) NOT NULL,
  CHANGE COLUMN `jabatan.gaji_standar` `gaji_standar` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `jabatan.tunjangan_standar` `tunjangan_standar` decimal(12,2) NOT NULL DEFAULT '0.00';

ALTER TABLE `jam_kerja`
  CHANGE COLUMN `jam_kerja.id_jam_kerja` `id_jam_kerja` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `jam_kerja.nama_shift` `nama_shift` varchar(30) NOT NULL,
  CHANGE COLUMN `jam_kerja.jam_masuk` `jam_masuk` time NOT NULL,
  CHANGE COLUMN `jam_kerja.jam_pulang` `jam_pulang` time NOT NULL,
  CHANGE COLUMN `jam_kerja.batas_terlambat` `batas_terlambat` time NOT NULL,
  CHANGE COLUMN `jam_kerja.keterangan` `keterangan` varchar(100) NULL DEFAULT NULL;

ALTER TABLE `karyawan`
  CHANGE COLUMN `karyawan.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `karyawan.nik` `nik` varchar(16) NULL DEFAULT NULL,
  CHANGE COLUMN `karyawan.npwp` `npwp` varchar(20) NULL DEFAULT NULL,
  CHANGE COLUMN `karyawan.nama_lengkap` `nama_lengkap` varchar(100) NOT NULL,
  CHANGE COLUMN `karyawan.email` `email` varchar(100) NULL DEFAULT NULL,
  CHANGE COLUMN `karyawan.no_telepon` `no_telepon` varchar(15) NULL DEFAULT NULL,
  CHANGE COLUMN `karyawan.id_jabatan` `id_jabatan` int NOT NULL,
  CHANGE COLUMN `karyawan.nip_atasan` `nip_atasan` varchar(16) NULL DEFAULT NULL,
  CHANGE COLUMN `karyawan.tanggal_masuk` `tanggal_masuk` date NOT NULL,
  CHANGE COLUMN `karyawan.status_kepegawaian` `status_kepegawaian` enum('tetap','kontrak','magang','nonaktif') NOT NULL DEFAULT 'kontrak',
  CHANGE COLUMN `karyawan.gaji_pokok` `gaji_pokok` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `karyawan.tunjangan` `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `karyawan.foto` `foto` varchar(150) NULL DEFAULT NULL;

ALTER TABLE `manajer`
  CHANGE COLUMN `manajer.id_manajer` `id_manajer` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `manajer.id_pengguna` `id_pengguna` int NOT NULL,
  CHANGE COLUMN `manajer.id_divisi` `id_divisi` int NOT NULL,
  CHANGE COLUMN `manajer.keterangan` `keterangan` varchar(50) NULL DEFAULT 'Manajer Divisi';

ALTER TABLE `notifikasi`
  CHANGE COLUMN `notifikasi.id_notifikasi` `id_notifikasi` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `notifikasi.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `notifikasi.judul` `judul` varchar(100) NOT NULL,
  CHANGE COLUMN `notifikasi.pesan` `pesan` varchar(100) NOT NULL,
  CHANGE COLUMN `notifikasi.target_page` `target_page` varchar(30) NOT NULL DEFAULT 'home',
  CHANGE COLUMN `notifikasi.target_tab` `target_tab` varchar(30) NULL DEFAULT NULL,
  CHANGE COLUMN `notifikasi.dibaca` `dibaca` int NOT NULL DEFAULT '0',
  CHANGE COLUMN `notifikasi.dibuat_pada` `dibuat_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `penggajian`
  CHANGE COLUMN `penggajian.id_penggajian` `id_penggajian` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `penggajian.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `penggajian.periode` `periode` char(7) NOT NULL,
  CHANGE COLUMN `penggajian.gaji_pokok` `gaji_pokok` decimal(12,2) NOT NULL,
  CHANGE COLUMN `penggajian.tunjangan` `tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `penggajian.potongan` `potongan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `penggajian.adjustment` `adjustment` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `penggajian.total_gaji` `total_gaji` decimal(12,2) NOT NULL,
  CHANGE COLUMN `penggajian.status` `status` enum('draft','final','Closed') NOT NULL DEFAULT 'draft';

ALTER TABLE `pengguna`
  CHANGE COLUMN `pengguna.id_pengguna` `id_pengguna` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `pengguna.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `pengguna.username` `username` varchar(30) NOT NULL,
  CHANGE COLUMN `pengguna.password` `password` varchar(255) NOT NULL,
  CHANGE COLUMN `pengguna.status_akun` `status_akun` enum('aktif','terkunci') NOT NULL DEFAULT 'aktif',
  CHANGE COLUMN `pengguna.percobaan_gagal` `percobaan_gagal` int NOT NULL DEFAULT '0';

ALTER TABLE `presensi`
  CHANGE COLUMN `presensi.id_presensi` `id_presensi` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `presensi.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `presensi.id_jam_kerja` `id_jam_kerja` int NOT NULL DEFAULT '1',
  CHANGE COLUMN `presensi.tanggal` `tanggal` date NOT NULL,
  CHANGE COLUMN `presensi.jam_check_in` `jam_check_in` time NULL DEFAULT NULL,
  CHANGE COLUMN `presensi.jam_check_out` `jam_check_out` time NULL DEFAULT NULL,
  CHANGE COLUMN `presensi.lokasi` `lokasi` varchar(50) NULL DEFAULT NULL,
  CHANGE COLUMN `presensi.selfie` `selfie` varchar(150) NULL DEFAULT NULL,
  CHANGE COLUMN `presensi.status_kehadiran` `status_kehadiran` enum('hadir','terlambat','alpha') NOT NULL DEFAULT 'hadir';

ALTER TABLE `saldo_cuti`
  CHANGE COLUMN `saldo_cuti.id_saldo` `id_saldo` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `saldo_cuti.nip` `nip` varchar(16) NOT NULL,
  CHANGE COLUMN `saldo_cuti.tahun` `tahun` int NOT NULL,
  CHANGE COLUMN `saldo_cuti.jatah_cuti` `jatah_cuti` int NOT NULL DEFAULT '12',
  CHANGE COLUMN `saldo_cuti.sisa_cuti` `sisa_cuti` int NOT NULL DEFAULT '12';

ALTER TABLE `slip_gaji`
  CHANGE COLUMN `slip_gaji.id_slip` `id_slip` int NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `slip_gaji.id_penggajian` `id_penggajian` int NOT NULL,
  CHANGE COLUMN `slip_gaji.tanggal_dibuat` `tanggal_dibuat` date NOT NULL,
  CHANGE COLUMN `slip_gaji.file_pdf` `file_pdf` varchar(120) NOT NULL;

-- 3. Re-add all FKs with clean column names
ALTER TABLE `admin_hr` ADD CONSTRAINT `fk_admin_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `cuti_izin` ADD CONSTRAINT `fk_cuti_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `cuti_izin` ADD CONSTRAINT `fk_cuti_pengguna` FOREIGN KEY (`disetujui_oleh`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `dokumen_pendukung` ADD CONSTRAINT `fk_dokumen_cuti` FOREIGN KEY (`id_pengajuan`) REFERENCES `cuti_izin` (`id_pengajuan`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `jabatan` ADD CONSTRAINT `fk_jabatan_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `karyawan` ADD CONSTRAINT `fk_karyawan_atasan` FOREIGN KEY (`nip_atasan`) REFERENCES `karyawan` (`nip`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `karyawan` ADD CONSTRAINT `fk_karyawan_jabatan` FOREIGN KEY (`id_jabatan`) REFERENCES `jabatan` (`id_jabatan`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `manajer` ADD CONSTRAINT `fk_manajer_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `manajer` ADD CONSTRAINT `fk_manajer_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `notifikasi` ADD CONSTRAINT `fk_notifikasi_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `penggajian` ADD CONSTRAINT `fk_penggajian_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `pengguna` ADD CONSTRAINT `fk_pengguna_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `presensi` ADD CONSTRAINT `fk_presensi_jam_kerja` FOREIGN KEY (`id_jam_kerja`) REFERENCES `jam_kerja` (`id_jam_kerja`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `presensi` ADD CONSTRAINT `fk_presensi_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `saldo_cuti` ADD CONSTRAINT `fk_saldo_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan` (`nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `slip_gaji` ADD CONSTRAINT `fk_slip_penggajian` FOREIGN KEY (`id_penggajian`) REFERENCES `penggajian` (`id_penggajian`) ON DELETE CASCADE ON UPDATE CASCADE;

-- ============================================================================
-- PART 2: REVISI STRUKTUR & PENYESUAIAN FINAL
-- ============================================================================

-- 2. Buat kembali tabel log_aktivitas
CREATE TABLE IF NOT EXISTS `log_aktivitas` (
  `id_log` INT NOT NULL AUTO_INCREMENT,
  `id_pengguna` INT NOT NULL,
  `jenis_aktivitas` ENUM('login','logout','kunci_akun','buka_akun') NOT NULL,
  `keterangan` VARCHAR(100) DEFAULT NULL,
  `waktu` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_log`),
  KEY `idx_log_pengguna_waktu` (`id_pengguna`, `waktu`),
  CONSTRAINT `fk_log_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3 & 9. cuti_izin: tambah diajukan_pada & ubah disetujui_oleh -> diproses_oleh
ALTER TABLE `cuti_izin` DROP FOREIGN KEY `fk_cuti_pengguna`;
ALTER TABLE `cuti_izin`
  CHANGE COLUMN `disetujui_oleh` `diproses_oleh` INT DEFAULT NULL,
  ADD COLUMN `diajukan_pada` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER `diproses_pada`;
ALTER TABLE `cuti_izin`
  ADD CONSTRAINT `fk_cuti_pengguna` FOREIGN KEY (`diproses_oleh`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE SET NULL ON UPDATE CASCADE;

-- 4 & 9. penggajian: tambah keterangan_adjustment & seragamkan status 'closed' huruf kecil
ALTER TABLE `penggajian`
  ADD COLUMN `keterangan_adjustment` VARCHAR(100) DEFAULT NULL AFTER `adjustment`,
  MODIFY COLUMN `status` VARCHAR(20) NOT NULL DEFAULT 'draft';
UPDATE `penggajian` SET `status` = 'closed' WHERE LOWER(`status`) = 'closed';
ALTER TABLE `penggajian`
  MODIFY COLUMN `status` ENUM('draft','final','closed') NOT NULL DEFAULT 'draft';

-- 5. karyawan: pisahkan nonaktif ke kolom status_aktif
ALTER TABLE `karyawan`
  ADD COLUMN `status_aktif` ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif' AFTER `status_kepegawaian`;
UPDATE `karyawan` SET `status_aktif` = 'nonaktif', `status_kepegawaian` = 'kontrak' WHERE `status_kepegawaian` = 'nonaktif';
ALTER TABLE `karyawan`
  MODIFY COLUMN `status_kepegawaian` ENUM('tetap','kontrak','magang') NOT NULL DEFAULT 'kontrak';

-- 7. pengguna: tambah kolom peran & sinkronkan dari admin_hr / manajer
ALTER TABLE `pengguna`
  ADD COLUMN `peran` ENUM('Admin HR','Manajer','Karyawan') NOT NULL DEFAULT 'Karyawan' AFTER `password`;
UPDATE `pengguna` p
LEFT JOIN `admin_hr` a ON a.`id_pengguna` = p.`id_pengguna`
LEFT JOIN `manajer` m ON m.`id_pengguna` = p.`id_pengguna`
SET p.`peran` = CASE
  WHEN a.`id_admin` IS NOT NULL THEN 'Admin HR'
  WHEN m.`id_manajer` IS NOT NULL THEN 'Manajer'
  ELSE 'Karyawan'
END;

-- 8. presensi: hilangkan kolom lokasi (absensi tidak mengecek radius kantor)
ALTER TABLE `presensi`
  DROP COLUMN `lokasi`;

-- 9. notifikasi: dibaca pakai TINYINT(1)
ALTER TABLE `notifikasi`
  MODIFY COLUMN `dibaca` TINYINT(1) NOT NULL DEFAULT 0;

-- ============================================================================
-- PART 3: PERBARUI VIEWS, TRIGGERS, & STORED PROCEDURES
-- ============================================================================
CREATE OR REPLACE VIEW `v_karyawan` AS
SELECT
  k.`nip`,
  COALESCE(k.`nik`, k.`nip`) AS `nik`,
  k.`npwp`,
  k.`nama_lengkap`,
  k.`email`,
  k.`no_telepon`,
  k.`id_jabatan`,
  j.`nama_jabatan` AS `jabatan`,
  d.`id_divisi`,
  d.`nama_divisi` AS `divisi`,
  k.`nip_atasan`,
  COALESCE(ka.`nama_lengkap`, '-') AS `atasan_langsung`,
  k.`tanggal_masuk`,
  k.`status_kepegawaian`,
  k.`status_aktif`,
  k.`gaji_pokok`,
  k.`tunjangan`,
  k.`foto`
FROM `karyawan` k
JOIN `jabatan` j ON j.`id_jabatan` = k.`id_jabatan`
JOIN `divisi` d ON d.`id_divisi` = j.`id_divisi`
LEFT JOIN `karyawan` ka ON ka.`nip` = k.`nip_atasan`;

CREATE OR REPLACE VIEW `v_pengguna` AS
SELECT
  p.`id_pengguna`,
  p.`nip`,
  p.`username`,
  p.`password`,
  p.`peran`,
  p.`peran` AS `role`,
  p.`status_akun`,
  p.`percobaan_gagal`,
  dm.`nama_divisi` AS `divisi_kelola`
FROM `pengguna` p
LEFT JOIN `manajer` m ON m.`id_pengguna` = p.`id_pengguna`
LEFT JOIN `divisi` dm ON dm.`id_divisi` = m.`id_divisi`;

DROP TRIGGER IF EXISTS `trg_audit_karyawan_update`;
DROP TRIGGER IF EXISTS `trg_audit_cuti_status`;
DROP TRIGGER IF EXISTS `trg_pengguna_log_au`;
DROP PROCEDURE IF EXISTS `sp_rekap_gaji_divisi`;
DROP PROCEDURE IF EXISTS `sp_rekap_kehadiran_divisi`;

DELIMITER $$

CREATE TRIGGER `trg_audit_karyawan_update` AFTER UPDATE ON `karyawan` FOR EACH ROW
BEGIN
  IF OLD.`gaji_pokok` <> NEW.`gaji_pokok`
     OR OLD.`tunjangan` <> NEW.`tunjangan`
     OR OLD.`id_jabatan` <> NEW.`id_jabatan`
     OR OLD.`status_kepegawaian` <> NEW.`status_kepegawaian`
     OR OLD.`status_aktif` <> NEW.`status_aktif` THEN
    INSERT INTO `audit_log` (`nama_tabel`, `aksi`, `id_referensi`, `keterangan`)
    VALUES (
      'karyawan',
      'UPDATE',
      NEW.`nip`,
      CONCAT(
        'Perubahan data karyawan ', NEW.`nama_lengkap`,
        ' | Jabatan: ', OLD.`id_jabatan`, '->', NEW.`id_jabatan`,
        ' | Gaji: ', OLD.`gaji_pokok`, '->', NEW.`gaji_pokok`,
        ' | Status: ', OLD.`status_kepegawaian`, '/', OLD.`status_aktif`, '->', NEW.`status_kepegawaian`, '/', NEW.`status_aktif`
      )
    );
  END IF;
END$$

CREATE TRIGGER `trg_audit_cuti_status` AFTER UPDATE ON `cuti_izin` FOR EACH ROW
BEGIN
  IF OLD.`status` <> NEW.`status` THEN
    INSERT INTO `audit_log` (`nama_tabel`, `aksi`, `id_referensi`, `keterangan`)
    VALUES (
      'cuti_izin',
      'UPDATE',
      CAST(NEW.`id_pengajuan` AS CHAR),
      CONCAT('Status pengajuan NIP ', NEW.`nip`, ' berubah: ', OLD.`status`, ' -> ', NEW.`status`)
    );
  END IF;
END$$

CREATE TRIGGER `trg_pengguna_log_au` AFTER UPDATE ON `pengguna` FOR EACH ROW
BEGIN
  IF OLD.`status_akun` <> NEW.`status_akun` THEN
    INSERT INTO `log_aktivitas` (`id_pengguna`, `jenis_aktivitas`, `keterangan`)
    VALUES (
      NEW.`id_pengguna`,
      IF(NEW.`status_akun` = 'terkunci', 'kunci_akun', 'buka_akun'),
      CONCAT('Status akun: ', OLD.`status_akun`, ' -> ', NEW.`status_akun`)
    );
  END IF;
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
