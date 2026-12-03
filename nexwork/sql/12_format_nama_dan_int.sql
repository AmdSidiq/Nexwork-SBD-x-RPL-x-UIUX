USE nexwork;

-- 1. Drop all Foreign Keys temporarily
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
ALTER TABLE `rekening_karyawan` DROP FOREIGN KEY `fk_rekening_karyawan`;
ALTER TABLE `saldo_cuti` DROP FOREIGN KEY `fk_saldo_karyawan`;
ALTER TABLE `slip_gaji` DROP FOREIGN KEY `fk_slip_penggajian`;

-- 2. Rename all columns to [table].[column] and convert int/smallint/tinyint (unsigned/signed) to INT
ALTER TABLE `admin_hr`
  CHANGE COLUMN `id_admin` `admin_hr.id_admin` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `id_pengguna` `admin_hr.id_pengguna` INT NOT NULL,
  CHANGE COLUMN `tingkat_akses` `admin_hr.tingkat_akses` varchar(30) NOT NULL DEFAULT 'Super Admin',
  CHANGE COLUMN `keterangan` `admin_hr.keterangan` varchar(120) NULL DEFAULT 'Administrator HR & Kepegawaian';

ALTER TABLE `audit_log`
  CHANGE COLUMN `id_log` `audit_log.id_log` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nama_tabel` `audit_log.nama_tabel` varchar(40) NOT NULL,
  CHANGE COLUMN `aksi` `audit_log.aksi` enum('INSERT','UPDATE','DELETE') NOT NULL,
  CHANGE COLUMN `id_referensi` `audit_log.id_referensi` varchar(30) NOT NULL,
  CHANGE COLUMN `keterangan` `audit_log.keterangan` text NOT NULL,
  CHANGE COLUMN `waktu_ubah` `audit_log.waktu_ubah` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `cuti_izin`
  CHANGE COLUMN `id_pengajuan` `cuti_izin.id_pengajuan` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `cuti_izin.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `jenis_pengajuan` `cuti_izin.jenis_pengajuan` enum('Cuti','Izin','Izin Sakit') NOT NULL,
  CHANGE COLUMN `tanggal_mulai` `cuti_izin.tanggal_mulai` date NOT NULL,
  CHANGE COLUMN `tanggal_selesai` `cuti_izin.tanggal_selesai` date NOT NULL,
  CHANGE COLUMN `alasan` `cuti_izin.alasan` text NULL DEFAULT NULL,
  CHANGE COLUMN `status` `cuti_izin.status` enum('menunggu','disetujui','ditolak','menunggu pembatalan','dibatalkan') NOT NULL DEFAULT 'menunggu',
  CHANGE COLUMN `alasan_penolakan` `cuti_izin.alasan_penolakan` varchar(255) NULL DEFAULT NULL,
  CHANGE COLUMN `disetujui_oleh` `cuti_izin.disetujui_oleh` INT NULL DEFAULT NULL,
  CHANGE COLUMN `diproses_pada` `cuti_izin.diproses_pada` datetime NULL DEFAULT NULL;

ALTER TABLE `divisi`
  CHANGE COLUMN `id_divisi` `divisi.id_divisi` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nama_divisi` `divisi.nama_divisi` varchar(50) NOT NULL,
  CHANGE COLUMN `keterangan` `divisi.keterangan` varchar(150) NULL DEFAULT NULL;

ALTER TABLE `dokumen_pendukung`
  CHANGE COLUMN `id_dokumen` `dokumen_pendukung.id_dokumen` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `id_pengajuan` `dokumen_pendukung.id_pengajuan` INT NOT NULL,
  CHANGE COLUMN `jenis_dokumen` `dokumen_pendukung.jenis_dokumen` varchar(50) NOT NULL,
  CHANGE COLUMN `nama_file` `dokumen_pendukung.nama_file` varchar(150) NOT NULL,
  CHANGE COLUMN `format_file` `dokumen_pendukung.format_file` enum('pdf','jpg','jpeg','png') NOT NULL,
  CHANGE COLUMN `tanggal_file` `dokumen_pendukung.tanggal_file` date NULL DEFAULT NULL;

ALTER TABLE `jabatan`
  CHANGE COLUMN `id_jabatan` `jabatan.id_jabatan` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `id_divisi` `jabatan.id_divisi` INT NOT NULL,
  CHANGE COLUMN `nama_jabatan` `jabatan.nama_jabatan` varchar(60) NOT NULL,
  CHANGE COLUMN `gaji_standar` `jabatan.gaji_standar` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `tunjangan_standar` `jabatan.tunjangan_standar` decimal(12,2) NOT NULL DEFAULT '0.00';

ALTER TABLE `jam_kerja`
  CHANGE COLUMN `id_jam_kerja` `jam_kerja.id_jam_kerja` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nama_shift` `jam_kerja.nama_shift` varchar(30) NOT NULL,
  CHANGE COLUMN `jam_masuk` `jam_kerja.jam_masuk` time NOT NULL,
  CHANGE COLUMN `jam_pulang` `jam_kerja.jam_pulang` time NOT NULL,
  CHANGE COLUMN `batas_terlambat` `jam_kerja.batas_terlambat` time NOT NULL,
  CHANGE COLUMN `keterangan` `jam_kerja.keterangan` varchar(100) NULL DEFAULT NULL;

ALTER TABLE `karyawan`
  CHANGE COLUMN `nip` `karyawan.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `nik` `karyawan.nik` varchar(16) NULL DEFAULT NULL,
  CHANGE COLUMN `npwp` `karyawan.npwp` varchar(20) NULL DEFAULT NULL,
  CHANGE COLUMN `nama_lengkap` `karyawan.nama_lengkap` varchar(100) NOT NULL,
  CHANGE COLUMN `email` `karyawan.email` varchar(100) NULL DEFAULT NULL,
  CHANGE COLUMN `no_telepon` `karyawan.no_telepon` varchar(15) NULL DEFAULT NULL,
  CHANGE COLUMN `id_jabatan` `karyawan.id_jabatan` INT NOT NULL,
  CHANGE COLUMN `nip_atasan` `karyawan.nip_atasan` varchar(16) NULL DEFAULT NULL,
  CHANGE COLUMN `tanggal_masuk` `karyawan.tanggal_masuk` date NOT NULL,
  CHANGE COLUMN `status_kepegawaian` `karyawan.status_kepegawaian` enum('tetap','kontrak','magang','nonaktif') NOT NULL DEFAULT 'kontrak',
  CHANGE COLUMN `gaji_pokok` `karyawan.gaji_pokok` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `tunjangan` `karyawan.tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `foto` `karyawan.foto` varchar(150) NULL DEFAULT NULL;

ALTER TABLE `manajer`
  CHANGE COLUMN `id_manajer` `manajer.id_manajer` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `id_pengguna` `manajer.id_pengguna` INT NOT NULL,
  CHANGE COLUMN `id_divisi` `manajer.id_divisi` INT NOT NULL,
  CHANGE COLUMN `keterangan` `manajer.keterangan` varchar(120) NULL DEFAULT 'Manajer Divisi';

ALTER TABLE `notifikasi`
  CHANGE COLUMN `id_notifikasi` `notifikasi.id_notifikasi` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `notifikasi.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `judul` `notifikasi.judul` varchar(100) NOT NULL,
  CHANGE COLUMN `pesan` `notifikasi.pesan` varchar(255) NOT NULL,
  CHANGE COLUMN `target_page` `notifikasi.target_page` varchar(30) NOT NULL DEFAULT 'home',
  CHANGE COLUMN `target_tab` `notifikasi.target_tab` varchar(30) NULL DEFAULT NULL,
  CHANGE COLUMN `dibaca` `notifikasi.dibaca` INT NOT NULL DEFAULT '0',
  CHANGE COLUMN `dibuat_pada` `notifikasi.dibuat_pada` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `penggajian`
  CHANGE COLUMN `id_penggajian` `penggajian.id_penggajian` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `penggajian.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `periode` `penggajian.periode` char(7) NOT NULL,
  CHANGE COLUMN `gaji_pokok` `penggajian.gaji_pokok` decimal(12,2) NOT NULL,
  CHANGE COLUMN `tunjangan` `penggajian.tunjangan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `potongan` `penggajian.potongan` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `adjustment` `penggajian.adjustment` decimal(12,2) NOT NULL DEFAULT '0.00',
  CHANGE COLUMN `total_gaji` `penggajian.total_gaji` decimal(12,2) NOT NULL,
  CHANGE COLUMN `status` `penggajian.status` enum('draft','final','Closed') NOT NULL DEFAULT 'draft';

ALTER TABLE `pengguna`
  CHANGE COLUMN `id_pengguna` `pengguna.id_pengguna` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `pengguna.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `username` `pengguna.username` varchar(30) NOT NULL,
  CHANGE COLUMN `password` `pengguna.password` varchar(255) NOT NULL,
  CHANGE COLUMN `status_akun` `pengguna.status_akun` enum('aktif','terkunci') NOT NULL DEFAULT 'aktif',
  CHANGE COLUMN `percobaan_gagal` `pengguna.percobaan_gagal` INT NOT NULL DEFAULT '0';

ALTER TABLE `presensi`
  CHANGE COLUMN `id_presensi` `presensi.id_presensi` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `presensi.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `id_jam_kerja` `presensi.id_jam_kerja` INT NOT NULL DEFAULT '1',
  CHANGE COLUMN `tanggal` `presensi.tanggal` date NOT NULL,
  CHANGE COLUMN `jam_check_in` `presensi.jam_check_in` time NULL DEFAULT NULL,
  CHANGE COLUMN `jam_check_out` `presensi.jam_check_out` time NULL DEFAULT NULL,
  CHANGE COLUMN `lokasi` `presensi.lokasi` varchar(50) NULL DEFAULT NULL,
  CHANGE COLUMN `selfie` `presensi.selfie` varchar(150) NULL DEFAULT NULL,
  CHANGE COLUMN `status_kehadiran` `presensi.status_kehadiran` enum('hadir','terlambat','alpha') NOT NULL DEFAULT 'hadir';

ALTER TABLE `rekening_karyawan`
  CHANGE COLUMN `id_rekening` `rekening_karyawan.id_rekening` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `rekening_karyawan.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `nama_bank` `rekening_karyawan.nama_bank` varchar(30) NOT NULL,
  CHANGE COLUMN `no_rekening` `rekening_karyawan.no_rekening` varchar(25) NOT NULL,
  CHANGE COLUMN `nama_pemilik` `rekening_karyawan.nama_pemilik` varchar(100) NOT NULL;

ALTER TABLE `saldo_cuti`
  CHANGE COLUMN `id_saldo` `saldo_cuti.id_saldo` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `nip` `saldo_cuti.nip` varchar(16) NOT NULL,
  CHANGE COLUMN `tahun` `saldo_cuti.tahun` INT NOT NULL,
  CHANGE COLUMN `jatah_cuti` `saldo_cuti.jatah_cuti` INT NOT NULL DEFAULT '12',
  CHANGE COLUMN `sisa_cuti` `saldo_cuti.sisa_cuti` INT NOT NULL DEFAULT '12';

ALTER TABLE `slip_gaji`
  CHANGE COLUMN `id_slip` `slip_gaji.id_slip` INT NOT NULL AUTO_INCREMENT,
  CHANGE COLUMN `id_penggajian` `slip_gaji.id_penggajian` INT NOT NULL,
  CHANGE COLUMN `tanggal_dibuat` `slip_gaji.tanggal_dibuat` date NOT NULL,
  CHANGE COLUMN `file_pdf` `slip_gaji.file_pdf` varchar(120) NOT NULL;

-- 3. Re-add all Foreign Keys referencing new [table].[column] names
ALTER TABLE `admin_hr` ADD CONSTRAINT `fk_admin_pengguna` FOREIGN KEY (`admin_hr.id_pengguna`) REFERENCES `pengguna` (`pengguna.id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `cuti_izin` ADD CONSTRAINT `fk_cuti_karyawan` FOREIGN KEY (`cuti_izin.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `cuti_izin` ADD CONSTRAINT `fk_cuti_pengguna` FOREIGN KEY (`cuti_izin.disetujui_oleh`) REFERENCES `pengguna` (`pengguna.id_pengguna`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `dokumen_pendukung` ADD CONSTRAINT `fk_dokumen_cuti` FOREIGN KEY (`dokumen_pendukung.id_pengajuan`) REFERENCES `cuti_izin` (`cuti_izin.id_pengajuan`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `jabatan` ADD CONSTRAINT `fk_jabatan_divisi` FOREIGN KEY (`jabatan.id_divisi`) REFERENCES `divisi` (`divisi.id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `karyawan` ADD CONSTRAINT `fk_karyawan_atasan` FOREIGN KEY (`karyawan.nip_atasan`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `karyawan` ADD CONSTRAINT `fk_karyawan_jabatan` FOREIGN KEY (`karyawan.id_jabatan`) REFERENCES `jabatan` (`jabatan.id_jabatan`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `manajer` ADD CONSTRAINT `fk_manajer_divisi` FOREIGN KEY (`manajer.id_divisi`) REFERENCES `divisi` (`divisi.id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `manajer` ADD CONSTRAINT `fk_manajer_pengguna` FOREIGN KEY (`manajer.id_pengguna`) REFERENCES `pengguna` (`pengguna.id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `notifikasi` ADD CONSTRAINT `fk_notifikasi_karyawan` FOREIGN KEY (`notifikasi.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `penggajian` ADD CONSTRAINT `fk_penggajian_karyawan` FOREIGN KEY (`penggajian.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `pengguna` ADD CONSTRAINT `fk_pengguna_karyawan` FOREIGN KEY (`pengguna.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `presensi` ADD CONSTRAINT `fk_presensi_jam_kerja` FOREIGN KEY (`presensi.id_jam_kerja`) REFERENCES `jam_kerja` (`jam_kerja.id_jam_kerja`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `presensi` ADD CONSTRAINT `fk_presensi_karyawan` FOREIGN KEY (`presensi.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `rekening_karyawan` ADD CONSTRAINT `fk_rekening_karyawan` FOREIGN KEY (`rekening_karyawan.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `saldo_cuti` ADD CONSTRAINT `fk_saldo_karyawan` FOREIGN KEY (`saldo_cuti.nip`) REFERENCES `karyawan` (`karyawan.nip`) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `slip_gaji` ADD CONSTRAINT `fk_slip_penggajian` FOREIGN KEY (`slip_gaji.id_penggajian`) REFERENCES `penggajian` (`penggajian.id_penggajian`) ON DELETE CASCADE ON UPDATE CASCADE;

-- 4. Update Views (v_karyawan & v_pengguna) menggunakan nama kolom baru
CREATE OR REPLACE VIEW `v_karyawan` AS
SELECT
  `k`.`karyawan.nip` AS `nip`,
  COALESCE(`k`.`karyawan.nik`, `k`.`karyawan.nip`) AS `nik`,
  `k`.`karyawan.npwp` AS `npwp`,
  `k`.`karyawan.nama_lengkap` AS `nama_lengkap`,
  `k`.`karyawan.email` AS `email`,
  `k`.`karyawan.no_telepon` AS `no_telepon`,
  `k`.`karyawan.id_jabatan` AS `id_jabatan`,
  `j`.`jabatan.nama_jabatan` AS `jabatan`,
  `d`.`divisi.id_divisi` AS `id_divisi`,
  `d`.`divisi.nama_divisi` AS `divisi`,
  `k`.`karyawan.nip_atasan` AS `nip_atasan`,
  COALESCE(`ka`.`karyawan.nama_lengkap`, '-') AS `atasan_langsung`,
  `k`.`karyawan.tanggal_masuk` AS `tanggal_masuk`,
  `k`.`karyawan.status_kepegawaian` AS `status_kepegawaian`,
  `rk`.`rekening_karyawan.nama_bank` AS `nama_bank`,
  `rk`.`rekening_karyawan.no_rekening` AS `no_rekening`,
  `rk`.`rekening_karyawan.nama_pemilik` AS `nama_pemilik_rekening`,
  `k`.`karyawan.gaji_pokok` AS `gaji_pokok`,
  `k`.`karyawan.tunjangan` AS `tunjangan`,
  `k`.`karyawan.foto` AS `foto`
FROM `karyawan` `k`
JOIN `jabatan` `j` ON `j`.`jabatan.id_jabatan` = `k`.`karyawan.id_jabatan`
JOIN `divisi` `d` ON `d`.`divisi.id_divisi` = `j`.`jabatan.id_divisi`
LEFT JOIN `karyawan` `ka` ON `ka`.`karyawan.nip` = `k`.`karyawan.nip_atasan`
LEFT JOIN `rekening_karyawan` `rk` ON `rk`.`rekening_karyawan.nip` = `k`.`karyawan.nip`;

CREATE OR REPLACE VIEW `v_pengguna` AS
SELECT
  `p`.`pengguna.id_pengguna` AS `id_pengguna`,
  `p`.`pengguna.nip` AS `nip`,
  `p`.`pengguna.username` AS `username`,
  `p`.`pengguna.password` AS `password`,
  `p`.`pengguna.status_akun` AS `status_akun`,
  `p`.`pengguna.percobaan_gagal` AS `percobaan_gagal`,
  `dm`.`divisi.nama_divisi` AS `divisi_kelola`,
  CASE
    WHEN `a`.`admin_hr.id_admin` IS NOT NULL THEN 'Admin HR'
    WHEN `m`.`manajer.id_manajer` IS NOT NULL THEN 'Manajer'
    ELSE 'Karyawan'
  END AS `role`
FROM `pengguna` `p`
LEFT JOIN `admin_hr` `a` ON `a`.`admin_hr.id_pengguna` = `p`.`pengguna.id_pengguna`
LEFT JOIN `manajer` `m` ON `m`.`manajer.id_pengguna` = `p`.`pengguna.id_pengguna`
LEFT JOIN `divisi` `dm` ON `dm`.`divisi.id_divisi` = `m`.`manajer.id_divisi`;

-- 5. Update Triggers & Stored Procedures
DROP TRIGGER IF EXISTS `trg_audit_karyawan_update`;
DROP TRIGGER IF EXISTS `trg_audit_cuti_status`;
DROP PROCEDURE IF EXISTS `sp_rekap_gaji_divisi`;
DROP PROCEDURE IF EXISTS `sp_rekap_kehadiran_divisi`;

DELIMITER $$

CREATE TRIGGER `trg_audit_karyawan_update` AFTER UPDATE ON `karyawan` FOR EACH ROW
BEGIN
  IF OLD.`karyawan.gaji_pokok` <> NEW.`karyawan.gaji_pokok`
     OR OLD.`karyawan.tunjangan` <> NEW.`karyawan.tunjangan`
     OR OLD.`karyawan.id_jabatan` <> NEW.`karyawan.id_jabatan`
     OR OLD.`karyawan.status_kepegawaian` <> NEW.`karyawan.status_kepegawaian` THEN
    INSERT INTO `audit_log` (`audit_log.nama_tabel`, `audit_log.aksi`, `audit_log.id_referensi`, `audit_log.keterangan`)
    VALUES (
      'karyawan',
      'UPDATE',
      NEW.`karyawan.nip`,
      CONCAT(
        'Perubahan data karyawan ', NEW.`karyawan.nama_lengkap`,
        ' | Jabatan: ', OLD.`karyawan.id_jabatan`, '->', NEW.`karyawan.id_jabatan`,
        ' | Gaji: ', OLD.`karyawan.gaji_pokok`, '->', NEW.`karyawan.gaji_pokok`,
        ' | Status: ', OLD.`karyawan.status_kepegawaian`, '->', NEW.`karyawan.status_kepegawaian`
      )
    );
  END IF;
END$$

CREATE TRIGGER `trg_audit_cuti_status` AFTER UPDATE ON `cuti_izin` FOR EACH ROW
BEGIN
  IF OLD.`cuti_izin.status` <> NEW.`cuti_izin.status` THEN
    INSERT INTO `audit_log` (`audit_log.nama_tabel`, `audit_log.aksi`, `audit_log.id_referensi`, `audit_log.keterangan`)
    VALUES (
      'cuti_izin',
      'UPDATE',
      CAST(NEW.`cuti_izin.id_pengajuan` AS CHAR),
      CONCAT('Status pengajuan NIP ', NEW.`cuti_izin.nip`, ' berubah: ', OLD.`cuti_izin.status`, ' -> ', NEW.`cuti_izin.status`)
    );
  END IF;
END$$

CREATE PROCEDURE `sp_rekap_gaji_divisi` (IN `p_periode` CHAR(7))
BEGIN
  SELECT
    vk.divisi,
    COUNT(pg.`penggajian.id_penggajian`) AS jumlah_karyawan,
    SUM(pg.`penggajian.total_gaji`) AS total_pengeluaran_gaji,
    ROUND(AVG(pg.`penggajian.total_gaji`), 2) AS rata_rata_gaji,
    MIN(pg.`penggajian.total_gaji`) AS gaji_terendah,
    MAX(pg.`penggajian.total_gaji`) AS gaji_tertinggi
  FROM penggajian pg
  JOIN v_karyawan vk ON vk.nip = pg.`penggajian.nip`
  WHERE pg.`penggajian.periode` = p_periode
  GROUP BY vk.divisi
  HAVING SUM(pg.`penggajian.total_gaji`) > 0
  ORDER BY total_pengeluaran_gaji DESC;
END$$

CREATE PROCEDURE `sp_rekap_kehadiran_divisi` (IN `p_bulan` CHAR(7))
BEGIN
  SELECT
    vk.divisi,
    COUNT(p.`presensi.id_presensi`) AS total_presensi,
    SUM(CASE WHEN p.`presensi.status_kehadiran` = 'hadir' THEN 1 ELSE 0 END) AS total_hadir,
    SUM(CASE WHEN p.`presensi.status_kehadiran` = 'terlambat' THEN 1 ELSE 0 END) AS total_terlambat,
    SUM(CASE WHEN p.`presensi.status_kehadiran` = 'alpha' THEN 1 ELSE 0 END) AS total_alpha
  FROM presensi p
  JOIN v_karyawan vk ON vk.nip = p.`presensi.nip`
  WHERE DATE_FORMAT(p.`presensi.tanggal`, '%Y-%m') = p_bulan
  GROUP BY vk.divisi
  HAVING COUNT(p.`presensi.id_presensi`) > 0
  ORDER BY total_presensi DESC;
END$$

DELIMITER ;
