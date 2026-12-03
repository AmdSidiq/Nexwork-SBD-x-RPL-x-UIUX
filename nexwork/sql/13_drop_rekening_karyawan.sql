USE nexwork;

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
  `k`.`karyawan.gaji_pokok` AS `gaji_pokok`,
  `k`.`karyawan.tunjangan` AS `tunjangan`,
  `k`.`karyawan.foto` AS `foto`
FROM `karyawan` `k`
JOIN `jabatan` `j` ON `j`.`jabatan.id_jabatan` = `k`.`karyawan.id_jabatan`
JOIN `divisi` `d` ON `d`.`divisi.id_divisi` = `j`.`jabatan.id_divisi`
LEFT JOIN `karyawan` `ka` ON `ka`.`karyawan.nip` = `k`.`karyawan.nip_atasan`;

DROP TABLE IF EXISTS `rekening_karyawan`;
