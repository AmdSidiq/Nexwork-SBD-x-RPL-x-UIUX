USE nexwork;

-- Ubah semua sisa smallint unsigned, tinyint unsigned, dan int unsigned menjadi INT
ALTER TABLE `divisi`
  MODIFY `id_divisi` INT NOT NULL AUTO_INCREMENT;

ALTER TABLE `jabatan`
  MODIFY `id_jabatan` INT NOT NULL AUTO_INCREMENT,
  MODIFY `id_divisi` INT NOT NULL;

ALTER TABLE `karyawan`
  MODIFY `id_jabatan` INT NOT NULL;

ALTER TABLE `pengguna`
  MODIFY `percobaan_gagal` INT NOT NULL DEFAULT 0;

ALTER TABLE `saldo_cuti`
  MODIFY `jatah_cuti` INT NOT NULL DEFAULT 12,
  MODIFY `sisa_cuti` INT NOT NULL DEFAULT 12;

-- Pasang kembali FK
ALTER TABLE `jabatan`
  ADD CONSTRAINT `fk_jabatan_divisi` FOREIGN KEY (`id_divisi`) REFERENCES `divisi` (`id_divisi`) ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE `karyawan`
  ADD CONSTRAINT `fk_karyawan_jabatan` FOREIGN KEY (`id_jabatan`) REFERENCES `jabatan` (`id_jabatan`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- Refresh definisi view agar metadata kolom ikut terbarui menjadi INT
CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=`root`@`%` SQL SECURITY DEFINER VIEW `v_karyawan` AS
SELECT `k`.`nip` AS `nip`, `k`.`nik` AS `nik`, `k`.`npwp` AS `npwp`, `k`.`nama_lengkap` AS `nama_lengkap`, `k`.`email` AS `email`, `k`.`no_telepon` AS `no_telepon`, `k`.`id_jabatan` AS `id_jabatan`, `j`.`nama_jabatan` AS `jabatan`, `d`.`id_divisi` AS `id_divisi`, `d`.`nama_divisi` AS `divisi`, `k`.`nip_atasan` AS `nip_atasan`, coalesce(`a`.`nama_lengkap`,'-') AS `atasan_langsung`, `k`.`tanggal_masuk` AS `tanggal_masuk`, `k`.`status_kepegawaian` AS `status_kepegawaian`, `k`.`status_aktif` AS `status_aktif`, `r`.`nama_bank` AS `nama_bank`, `r`.`no_rekening` AS `no_rekening`, `r`.`nama_pemilik` AS `nama_pemilik_rekening`, `k`.`gaji_pokok` AS `gaji_pokok`, `k`.`tunjangan` AS `tunjangan`, `k`.`foto` AS `foto`
FROM `karyawan` `k`
JOIN `jabatan` `j` ON `j`.`id_jabatan` = `k`.`id_jabatan`
JOIN `divisi` `d` ON `d`.`id_divisi` = `j`.`id_divisi`
LEFT JOIN `karyawan` `a` ON `a`.`nip` = `k`.`nip_atasan`
LEFT JOIN `rekening_karyawan` `r` ON `r`.`nip` = `k`.`nip`;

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
