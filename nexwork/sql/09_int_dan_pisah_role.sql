USE nexwork;

-- Lepas sementara FK yang terhubung ke kolom INT UNSIGNED
ALTER TABLE `cuti_izin` DROP FOREIGN KEY `fk_cuti_dokumen`;
ALTER TABLE `log_aktivitas` DROP FOREIGN KEY `fk_log_pengguna`;
ALTER TABLE `slip_gaji` DROP FOREIGN KEY `fk_slip_penggajian`;

-- 1. Ubah semua kolom INT UNSIGNED menjadi INT
ALTER TABLE `cuti_izin`
  MODIFY `id_pengajuan` INT NOT NULL AUTO_INCREMENT,
  MODIFY `id_dokumen` INT DEFAULT NULL;

ALTER TABLE `dokumen_pendukung`
  MODIFY `id_dokumen` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `log_aktivitas`
  MODIFY `id_log` INT NOT NULL AUTO_INCREMENT,
  MODIFY `id_pengguna` INT NOT NULL;

ALTER TABLE `notifikasi`
  MODIFY `id_notifikasi` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `penggajian`
  MODIFY `id_penggajian` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `pengguna`
  MODIFY `id_pengguna` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `presensi`
  MODIFY `id_presensi` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `saldo_cuti`
  MODIFY `id_saldo` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `slip_gaji`
  MODIFY `id_slip` INT NOT NULL AUTO_INCREMENT,
  MODIFY `id_penggajian` INT NOT NULL;

-- Pasang kembali FK dengan tipe INT yang sudah seragam
ALTER TABLE `cuti_izin`
  ADD CONSTRAINT `fk_cuti_dokumen` FOREIGN KEY (`id_dokumen`) REFERENCES `dokumen_pendukung` (`id_dokumen`) ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE `log_aktivitas`
  ADD CONSTRAINT `fk_log_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna` (`id_pengguna`) ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE `slip_gaji`
  ADD CONSTRAINT `fk_slip_penggajian` FOREIGN KEY (`id_penggajian`) REFERENCES `penggajian` (`id_penggajian`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- Perbarui tipe parameter pada sp_putuskan_cuti agar seragam INT
DROP PROCEDURE IF EXISTS `sp_putuskan_cuti`;
DELIMITER $$
CREATE DEFINER=`root`@`%` PROCEDURE `sp_putuskan_cuti` (IN `p_id_pengajuan` INT, IN `p_setuju` TINYINT, IN `p_alasan` VARCHAR(255))
BEGIN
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
DELIMITER ;

-- 2. Pecah tabel pengguna menjadi 3 tabel master role (admin_hr, manajer, staf_karyawan)
CREATE TABLE IF NOT EXISTS `admin_hr` (
  `id_admin`      INT PRIMARY KEY AUTO_INCREMENT,
  `id_pengguna`   INT NOT NULL UNIQUE,
  `nip`           VARCHAR(20) COLLATE utf8mb4_unicode_ci NOT NULL UNIQUE,
  `tingkat_akses` VARCHAR(50) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Super Admin',
  `keterangan`    VARCHAR(100) COLLATE utf8mb4_unicode_ci DEFAULT 'Administrator HR & Kepegawaian',
  CONSTRAINT `fk_admin_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna`(`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_admin_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan`(`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `manajer` (
  `id_manajer`    INT PRIMARY KEY AUTO_INCREMENT,
  `id_pengguna`   INT NOT NULL UNIQUE,
  `nip`           VARCHAR(20) COLLATE utf8mb4_unicode_ci NOT NULL UNIQUE,
  `divisi_kelola` VARCHAR(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `keterangan`    VARCHAR(100) COLLATE utf8mb4_unicode_ci DEFAULT 'Manajer Divisi',
  CONSTRAINT `fk_manajer_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna`(`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_manajer_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan`(`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `staf_karyawan` (
  `id_staf`       INT PRIMARY KEY AUTO_INCREMENT,
  `id_pengguna`   INT NOT NULL UNIQUE,
  `nip`           VARCHAR(20) COLLATE utf8mb4_unicode_ci NOT NULL UNIQUE,
  `posisi_tugas`  VARCHAR(60) COLLATE utf8mb4_unicode_ci DEFAULT 'Staff Operasional',
  CONSTRAINT `fk_staf_pengguna` FOREIGN KEY (`id_pengguna`) REFERENCES `pengguna`(`id_pengguna`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_staf_karyawan` FOREIGN KEY (`nip`) REFERENCES `karyawan`(`nip`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Migrasi data role dari kolom pengguna.role ke 3 tabel role
INSERT IGNORE INTO `admin_hr` (`id_pengguna`, `nip`, `tingkat_akses`, `keterangan`)
SELECT `id_pengguna`, `nip`, 'Super Admin', 'Administrator HR & Kepegawaian'
FROM `pengguna` WHERE `role` = 'Admin HR';

INSERT IGNORE INTO `manajer` (`id_pengguna`, `nip`, `divisi_kelola`, `keterangan`)
SELECT p.`id_pengguna`, p.`nip`, vk.`divisi`, CONCAT('Manajer Divisi ', vk.`divisi`)
FROM `pengguna` p
JOIN `v_karyawan` vk ON vk.`nip` = p.`nip`
WHERE p.`role` = 'Manajer';

INSERT IGNORE INTO `staf_karyawan` (`id_pengguna`, `nip`, `posisi_tugas`)
SELECT p.`id_pengguna`, p.`nip`, COALESCE(vk.`jabatan`, 'Staff Operasional')
FROM `pengguna` p
LEFT JOIN `v_karyawan` vk ON vk.`nip` = p.`nip`
WHERE p.`role` = 'Karyawan';

-- Hapus kolom role ENUM dari tabel pengguna
ALTER TABLE `pengguna` DROP COLUMN `role`;

-- Buat View v_pengguna agar query kompatibel
CREATE OR REPLACE VIEW `v_pengguna` AS
SELECT
  p.`id_pengguna`,
  p.`nip`,
  p.`username`,
  p.`password`,
  p.`status_akun`,
  p.`percobaan_gagal`,
  CASE
    WHEN a.`id_admin` IS NOT NULL THEN 'Admin HR'
    WHEN m.`id_manajer` IS NOT NULL THEN 'Manajer'
    WHEN s.`id_staf` IS NOT NULL THEN 'Karyawan'
    ELSE 'Karyawan'
  END AS `role`
FROM `pengguna` p
LEFT JOIN `admin_hr` a ON a.`id_pengguna` = p.`id_pengguna`
LEFT JOIN `manajer` m ON m.`id_pengguna` = p.`id_pengguna`
LEFT JOIN `staf_karyawan` s ON s.`id_pengguna` = p.`id_pengguna`;
