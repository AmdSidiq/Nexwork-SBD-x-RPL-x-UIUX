USE nexwork;

-- =========================================================================
-- PELENGKAPAN SKEMA UAS SBD:
-- 1. CHECK Constraints pada tabel master & transaksi
-- 2. Relasi M:N (proyek <-> karyawan melalui tabel asosiatif karyawan_proyek)
-- 3. Tabel audit_log & Trigger otomatisasi pencatatan perubahan
-- 4. Stored Function & Stored Procedure (dengan agregasi GROUP BY / HAVING)
-- 5. Data Seeding realistis (min. 15-20 baris per tabel)
-- =========================================================================

-- -------------------------------------------------------------------------
-- 1. CHECK CONSTRAINTS
-- -------------------------------------------------------------------------
ALTER TABLE jabatan
  ADD CONSTRAINT chk_jabatan_gaji CHECK (gaji_standar >= 0),
  ADD CONSTRAINT chk_jabatan_tunj CHECK (tunjangan_standar >= 0);

ALTER TABLE karyawan
  ADD CONSTRAINT chk_karyawan_gaji CHECK (gaji_pokok >= 0),
  ADD CONSTRAINT chk_karyawan_tunj CHECK (tunjangan >= 0);

ALTER TABLE cuti_izin
  ADD CONSTRAINT chk_cuti_tanggal CHECK (tanggal_selesai >= tanggal_mulai);

ALTER TABLE saldo_cuti
  ADD CONSTRAINT chk_saldo_jatah CHECK (jatah_cuti >= 0),
  ADD CONSTRAINT chk_saldo_sisa CHECK (sisa_cuti >= 0);

ALTER TABLE penggajian
  ADD CONSTRAINT chk_penggajian_nilai CHECK (
    gaji_pokok >= 0 AND tunjangan >= 0 AND potongan >= 0 AND total_gaji >= 0
  );

-- -------------------------------------------------------------------------
-- 2. RELASI M:N (PROYEK <-> KARYAWAN) VIA TABEL ASOSIATIF
-- -------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS proyek (
  id_proyek       INT PRIMARY KEY AUTO_INCREMENT,
  kode_proyek     VARCHAR(20) NOT NULL UNIQUE,
  nama_proyek     VARCHAR(100) NOT NULL,
  tanggal_mulai   DATE NOT NULL,
  tanggal_selesai DATE NULL,
  status_proyek   ENUM('perencanaan','berjalan','selesai','ditunda') NOT NULL DEFAULT 'berjalan',
  CONSTRAINT chk_proyek_tanggal CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai)
);

CREATE TABLE IF NOT EXISTS karyawan_proyek (
  id_penugasan    INT PRIMARY KEY AUTO_INCREMENT,
  nip             VARCHAR(20) NOT NULL,
  id_proyek       INT NOT NULL,
  peran           VARCHAR(50) NOT NULL DEFAULT 'Anggota Tim',
  tanggal_gabung  DATE NOT NULL,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (id_proyek) REFERENCES proyek(id_proyek) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY uq_karyawan_proyek (nip, id_proyek)
);

-- -------------------------------------------------------------------------
-- 3. AUDIT LOG & TRIGGERS
-- -------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_log (
  id_log        INT PRIMARY KEY AUTO_INCREMENT,
  nama_tabel    VARCHAR(50) NOT NULL,
  aksi          ENUM('INSERT','UPDATE','DELETE') NOT NULL,
  id_referensi  VARCHAR(50) NOT NULL,
  keterangan    TEXT NOT NULL,
  waktu_ubah    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_audit_karyawan_update;
DROP TRIGGER IF EXISTS trg_audit_cuti_status;

DELIMITER $$

CREATE TRIGGER trg_audit_karyawan_update
AFTER UPDATE ON karyawan
FOR EACH ROW
BEGIN
  IF OLD.gaji_pokok <> NEW.gaji_pokok
     OR OLD.tunjangan <> NEW.tunjangan
     OR OLD.id_jabatan <> NEW.id_jabatan
     OR OLD.status_kepegawaian <> NEW.status_kepegawaian THEN
    INSERT INTO audit_log (nama_tabel, aksi, id_referensi, keterangan)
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

CREATE TRIGGER trg_audit_cuti_status
AFTER UPDATE ON cuti_izin
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO audit_log (nama_tabel, aksi, id_referensi, keterangan)
    VALUES (
      'cuti_izin',
      'UPDATE',
      CAST(NEW.id_pengajuan AS CHAR),
      CONCAT('Status pengajuan NIP ', NEW.nip, ' berubah: ', OLD.status, ' -> ', NEW.status)
    );
  END IF;
END$$

-- -------------------------------------------------------------------------
-- 4. STORED FUNCTION & STORED PROCEDURES
-- -------------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_hitung_lama_cuti$$
CREATE FUNCTION fn_hitung_lama_cuti(p_mulai DATE, p_selesai DATE)
RETURNS INT
DETERMINISTIC
BEGIN
  RETURN DATEDIFF(p_selesai, p_mulai) + 1;
END$$

DROP PROCEDURE IF EXISTS sp_rekap_kehadiran_divisi$$
CREATE PROCEDURE sp_rekap_kehadiran_divisi(IN p_bulan VARCHAR(7))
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

DROP PROCEDURE IF EXISTS sp_rekap_gaji_divisi$$
CREATE PROCEDURE sp_rekap_gaji_divisi(IN p_periode VARCHAR(7))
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

DELIMITER ;

-- -------------------------------------------------------------------------
-- 5. DATA SEEDING (MINIMAL 15-20 BARIS DATA REALISTIS & KONSISTEN)
-- -------------------------------------------------------------------------

-- Tambah Divisi (total 6 divisi)
INSERT IGNORE INTO divisi (nama_divisi, keterangan) VALUES
('Pemasaran', 'Pemasaran Digital & Komunikasi'),
('Operasional', 'Operasional Harian & Logistik'),
('Produk', 'Manajemen Produk & Riset UX');

-- Tambah Jabatan (total 16 jabatan)
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Spesialis Rekrutmen', 6800000, 750000 FROM divisi WHERE nama_divisi='HR';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'UI/UX Designer', 7500000, 900000 FROM divisi WHERE nama_divisi='Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'QA Engineer', 7200000, 800000 FROM divisi WHERE nama_divisi='Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'DevOps Engineer', 9000000, 1200000 FROM divisi WHERE nama_divisi='Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Data Analyst', 8000000, 1000000 FROM divisi WHERE nama_divisi='Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Akuntan Senior', 8200000, 1000000 FROM divisi WHERE nama_divisi='Keuangan';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Manajer Pemasaran', 11000000, 1800000 FROM divisi WHERE nama_divisi='Pemasaran';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Digital Marketer', 6800000, 750000 FROM divisi WHERE nama_divisi='Pemasaran';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Koordinator Operasional', 7500000, 850000 FROM divisi WHERE nama_divisi='Operasional';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT id_divisi, 'Product Manager', 11500000, 1900000 FROM divisi WHERE nama_divisi='Produk';

-- Tambah Karyawan 1004 s/d 1018 (total 18 karyawan)
INSERT IGNORE INTO karyawan (nip, nama_lengkap, email, no_telepon, id_jabatan, nip_atasan, tanggal_masuk, status_kepegawaian, gaji_pokok, tunjangan) VALUES
('1004','Bagas Pratama','bagas@nexwork.id','081234000004',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Backend Developer' LIMIT 1),'1002','2023-06-01','kontrak',7800000,900000),
('1005','Putri Maharani','putri@nexwork.id','081234000005',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Staf Keuangan' LIMIT 1),NULL,'2024-01-15','kontrak',6800000,700000),
('1006','Andi Saputra','andi@nexwork.id','081234000006',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Staf HR' LIMIT 1),'1001','2024-02-01','magang',6500000,600000),
('1007','Nadia Kusuma','nadia@nexwork.id','081234000007',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='UI/UX Designer' LIMIT 1),'1002','2023-07-10','tetap',7500000,900000),
('1008','Reza Mahendra','reza@nexwork.id','081234000008',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='QA Engineer' LIMIT 1),'1002','2023-08-15','tetap',7200000,800000),
('1009','Fajar Nugroho','fajar@nexwork.id','081234000009',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='DevOps Engineer' LIMIT 1),'1002','2023-09-01','tetap',9000000,1200000),
('1010','Dewi Lestari','dewi@nexwork.id','081234000010',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Data Analyst' LIMIT 1),'1002','2024-03-11','kontrak',8000000,1000000),
('1011','Hendra Wijaya','hendra@nexwork.id','081234000011',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Akuntan Senior' LIMIT 1),NULL,'2022-11-20','tetap',8200000,1000000),
('1012','Citra Ayu','citra@nexwork.id','081234000012',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Spesialis Rekrutmen' LIMIT 1),'1001','2024-04-05','kontrak',6800000,750000),
('1013','Bayu Setiawan','bayu@nexwork.id','081234000013',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Manajer Pemasaran' LIMIT 1),NULL,'2022-05-12','tetap',11000000,1800000),
('1014','Larasati Putri','larasati@nexwork.id','081234000014',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Digital Marketer' LIMIT 1),'1013','2024-05-20','kontrak',6800000,750000),
('1015','Rizky Ramadhan','rizky@nexwork.id','081234000015',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Koordinator Operasional' LIMIT 1),NULL,'2023-01-18','tetap',7500000,850000),
('1016','Tania Permata','tania@nexwork.id','081234000016',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Product Manager' LIMIT 1),NULL,'2022-08-08','tetap',11500000,1900000),
('1017','Ilham Akbar','ilham@nexwork.id','081234000017',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Frontend Developer' LIMIT 1),'1002','2024-06-01','magang',6200000,500000),
('1018','Sinta Dewi','sinta@nexwork.id','081234000018',(SELECT id_jabatan FROM jabatan WHERE nama_jabatan='Backend Developer' LIMIT 1),'1002','2024-07-15','kontrak',7800000,900000);

-- Identitas Karyawan (18 baris)
INSERT IGNORE INTO identitas_karyawan (nip, nik_ktp, npwp) VALUES
('1004','3201000000000004','09.254.294.3-407.004'),
('1005','3201000000000005','09.254.294.3-407.005'),
('1006','3201000000000006',NULL),
('1007','3201000000000007','09.254.294.3-407.007'),
('1008','3201000000000008','09.254.294.3-407.008'),
('1009','3201000000000009','09.254.294.3-407.009'),
('1010','3201000000000010','09.254.294.3-407.010'),
('1011','3201000000000011','09.254.294.3-407.011'),
('1012','3201000000000012','09.254.294.3-407.012'),
('1013','3201000000000013','09.254.294.3-407.013'),
('1014','3201000000000014','09.254.294.3-407.014'),
('1015','3201000000000015','09.254.294.3-407.015'),
('1016','3201000000000016','09.254.294.3-407.016'),
('1017','3201000000000017',NULL),
('1018','3201000000000018','09.254.294.3-407.018');

-- Rekening Karyawan (18 baris)
INSERT IGNORE INTO rekening_karyawan (nip, nama_bank, no_rekening, nama_pemilik) VALUES
('1001','BCA','1230000001','Rina Wulandari'),
('1002','BCA','1230000002','Dimas Prakoso'),
('1003','BCA','1230000003','Sari Anggraini'),
('1004','Mandiri','1230000004','Bagas Pratama'),
('1005','BNI','1230000005','Putri Maharani'),
('1006','BRI','1230000006','Andi Saputra'),
('1007','BCA','1230000007','Nadia Kusuma'),
('1008','Mandiri','1230000008','Reza Mahendra'),
('1009','BCA','1230000009','Fajar Nugroho'),
('1010','BNI','1230000010','Dewi Lestari'),
('1011','BCA','1230000011','Hendra Wijaya'),
('1012','BRI','1230000012','Citra Ayu'),
('1013','Mandiri','1230000013','Bayu Setiawan'),
('1014','BCA','1230000014','Larasati Putri'),
('1015','BNI','1230000015','Rizky Ramadhan'),
('1016','BCA','1230000016','Tania Permata'),
('1017','BRI','1230000017','Ilham Akbar'),
('1018','Mandiri','1230000018','Sinta Dewi');

-- Pengguna (18 baris, memakai hash valid dari password karyawan123)
INSERT IGNORE INTO pengguna (nip, username, password) VALUES
('1004','bagas','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1005','putri','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1006','andi','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1007','nadia','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1008','reza','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1009','fajar','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1010','dewi','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1011','hendra','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1012','citra','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1013','bayu','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1014','larasati','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1015','rizky','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1016','tania','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1017','ilham','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW'),
('1018','sinta','$2y$10$HnjfRL6imH69yHiLB.4d9.Y8RvHWIGu5hluxUjOAI7QJhif.w6inW');

-- Mapping Role untuk pengguna baru
INSERT IGNORE INTO manajer (id_pengguna, nip, divisi_kelola, keterangan)
SELECT id_pengguna, nip, 'Pemasaran', 'Manajer Divisi Pemasaran' FROM pengguna WHERE nip='1013';

INSERT IGNORE INTO staf_karyawan (id_pengguna, nip, posisi_tugas)
SELECT p.id_pengguna, p.nip, vk.jabatan
FROM pengguna p
JOIN v_karyawan vk ON vk.nip = p.nip
WHERE p.nip NOT IN ('1001','1002','1003','1013');

-- Saldo Cuti 2026 (18 baris)
INSERT IGNORE INTO saldo_cuti (nip, tahun, jatah_cuti, sisa_cuti)
SELECT nip, 2026, 12, 12 FROM karyawan WHERE nip NOT IN (SELECT nip FROM saldo_cuti WHERE tahun=2026);

-- Dokumen Pendukung (15 baris)
INSERT INTO dokumen_pendukung (nip, jenis_dokumen, nama_file, format_file, tanggal_file) VALUES
('1001','Kontrak Kerja','kontrak_1001.pdf','pdf','2022-01-10'),
('1002','Kontrak Kerja','kontrak_1002.pdf','pdf','2022-03-01'),
('1003','Surat Dokter','surat_sakit_1003.pdf','pdf','2026-10-12'),
('1004','Kontrak Kerja','kontrak_1004.pdf','pdf','2023-06-01'),
('1005','NPWP','npwp_1005.jpg','jpg','2024-01-15'),
('1006','Surat Magang','magang_1006.pdf','pdf','2024-02-01'),
('1007','Portofolio Desain','porto_1007.pdf','pdf','2023-07-10'),
('1008','Sertifikat QA','cert_qa_1008.pdf','pdf','2023-08-15'),
('1009','Sertifikat Cloud','cert_cloud_1009.pdf','pdf','2023-09-01'),
('1010','Ijazah','ijazah_1010.pdf','pdf','2024-03-11'),
('1011','Brevet Pajak','brevet_1011.pdf','pdf','2022-11-20'),
('1012','Kontrak Kerja','kontrak_1012.pdf','pdf','2024-04-05'),
('1013','SK Manajer','sk_1013.pdf','pdf','2022-05-12'),
('1014','Surat Dokter','surat_sakit_1014.jpg','jpg','2026-11-05'),
('1015','SIM A','sim_1015.jpg','jpg','2023-01-18');

-- Tambah Presensi untuk karyawan baru agar > 30 baris
INSERT INTO presensi (nip, tanggal, jam_check_in, jam_check_out, lokasi, status_kehadiran)
SELECT k.nip, '2026-11-25', '07:55:00', '17:02:00', '-5.3646,105.2431', 'hadir'
FROM karyawan k WHERE k.nip >= '1004';

INSERT INTO presensi (nip, tanggal, jam_check_in, jam_check_out, lokasi, status_kehadiran)
SELECT k.nip, '2026-11-26', IF(CAST(k.nip AS UNSIGNED) % 3 = 0, '08:25:00', '07:50:00'), '17:05:00', '-5.3646,105.2431',
  IF(CAST(k.nip AS UNSIGNED) % 3 = 0, 'terlambat', 'hadir')
FROM karyawan k WHERE k.nip >= '1004';

-- Tambah Cuti/Izin agar >= 18 baris
INSERT INTO cuti_izin (nip, jenis_pengajuan, tanggal_mulai, tanggal_selesai, alasan, status) VALUES
('1007','Cuti','2026-12-10','2026-12-12','Liburan keluarga akhir tahun','menunggu'),
('1008','Izin','2026-12-03','2026-12-03','Perpanjang STNK kendaraan','disetujui'),
('1009','Izin Sakit','2026-11-18','2026-11-19','Demam tinggi','disetujui'),
('1010','Cuti','2026-12-20','2026-12-22','Pulang kampung','menunggu'),
('1011','Izin','2026-11-28','2026-11-28','Keperluan keluarga','disetujui'),
('1012','Cuti','2026-12-15','2026-12-16','Acara wisuda adik','menunggu'),
('1014','Izin Sakit','2026-11-05','2026-11-06','Migrain berat','disetujui'),
('1017','Izin','2026-12-04','2026-12-04','Bimbingan skripsi di kampus','menunggu'),
('1018','Cuti','2026-12-24','2026-12-26','Natal bersama keluarga','menunggu');

-- Tambah Penggajian periode 2026-11 agar >= 20 baris
INSERT INTO penggajian (nip, periode, gaji_pokok, tunjangan, potongan, adjustment, total_gaji, status)
SELECT nip, '2026-11', gaji_pokok, tunjangan, 0, 0, gaji_pokok + tunjangan, 'Closed'
FROM karyawan WHERE nip >= '1004';

-- Tambah Slip Gaji untuk penggajian yang belum punya slip
INSERT IGNORE INTO slip_gaji (id_penggajian, periode, tanggal_dibuat, file_pdf)
SELECT id_penggajian, periode, '2026-11-25', CONCAT('slip_', nip, '_', periode, '.pdf')
FROM penggajian
WHERE id_penggajian NOT IN (SELECT id_penggajian FROM slip_gaji);

-- Tambah Riwayat Laporan (15 baris)
INSERT INTO laporan (id_pengguna, periode_mulai, periode_selesai, divisi, status_kepegawaian, status_kehadiran, format) VALUES
(1,'2026-10-01','2026-10-31','Semua','Semua','Semua','PDF'),
(1,'2026-10-01','2026-10-31','Teknologi','tetap','hadir','Excel'),
(2,'2026-10-01','2026-10-31','Teknologi','Semua','terlambat','PDF'),
(1,'2026-11-01','2026-11-15','HR','Semua','Semua','PDF'),
(2,'2026-11-01','2026-11-15','Teknologi','Semua','hadir','Excel'),
(1,'2026-11-01','2026-11-30','Keuangan','kontrak','Semua','PDF'),
(1,'2026-11-01','2026-11-30','Pemasaran','Semua','Semua','Excel'),
(1,'2026-11-01','2026-11-30','Operasional','tetap','hadir','PDF'),
(1,'2026-11-01','2026-11-30','Produk','Semua','Semua','PDF'),
(2,'2026-11-15','2026-11-30','Teknologi','kontrak','terlambat','Excel'),
(1,'2026-09-01','2026-09-30','Semua','Semua','Semua','PDF'),
(1,'2026-08-01','2026-08-31','Semua','tetap','Semua','Excel'),
(2,'2026-09-01','2026-09-30','Teknologi','Semua','hadir','PDF'),
(1,'2026-10-15','2026-10-31','HR','magang','hadir','PDF'),
(1,'2026-11-01','2026-11-24','Semua','Semua','terlambat','Excel');

-- Tambah Proyek & Penugasan M:N (15 proyek, 18 penugasan)
INSERT IGNORE INTO proyek (kode_proyek, nama_proyek, tanggal_mulai, tanggal_selesai, status_proyek) VALUES
('PRJ-01','Portal HRIS Nexwork v1','2026-01-15','2026-06-30','selesai'),
('PRJ-02','Portal HRIS Nexwork v2','2026-07-01',NULL,'berjalan'),
('PRJ-03','Aplikasi Presensi Mobile','2026-03-01','2026-09-30','selesai'),
('PRJ-04','Integrasi Payroll Bank','2026-08-01',NULL,'berjalan'),
('PRJ-05','Sistem Rekrutmen Online','2026-05-10','2026-11-15','selesai'),
('PRJ-06','Dashboard Analitik SDM','2026-09-01',NULL,'berjalan'),
('PRJ-07','Audit Keamanan Data','2026-10-01','2026-11-30','selesai'),
('PRJ-08','Migrasi Cloud Server','2026-04-01','2026-07-15','selesai'),
('PRJ-09','Kampanye Rebranding Q4','2026-10-01',NULL,'berjalan'),
('PRJ-10','Otomatisasi Laporan Pajak','2026-06-15','2026-10-30','selesai'),
('PRJ-11','Redesign UI/UX Nexwork','2026-09-15',NULL,'berjalan'),
('PRJ-12','Pelatihan Onboarding Karyawan','2026-02-01','2026-04-30','selesai'),
('PRJ-13','Integrasi Single Sign-On','2026-11-01',NULL,'perencanaan'),
('PRJ-14','Optimasi Query Basis Data','2026-11-10',NULL,'berjalan'),
('PRJ-15','Sistem Manajemen Aset Kantor','2026-12-01',NULL,'perencanaan');

INSERT IGNORE INTO karyawan_proyek (nip, id_proyek, peran, tanggal_gabung) VALUES
('1001',1,'Product Owner','2026-01-15'),
('1002',1,'Tech Lead','2026-01-15'),
('1003',1,'Frontend Developer','2026-01-20'),
('1004',1,'Backend Developer','2026-01-20'),
('1002',2,'Tech Lead','2026-07-01'),
('1003',2,'Frontend Developer','2026-07-01'),
('1004',2,'Backend Developer','2026-07-01'),
('1007',11,'Lead UI/UX Designer','2026-09-15'),
('1008',2,'QA Engineer','2026-07-05'),
('1009',8,'Cloud Architect','2026-04-01'),
('1010',6,'Data Analyst','2026-09-01'),
('1011',4,'Finance Lead','2026-08-01'),
('1005',4,'Finance Staff','2026-08-05'),
('1013',9,'Campaign Lead','2026-10-01'),
('1014',9,'Digital Marketer','2026-10-01'),
('1016',2,'Product Manager','2026-07-01'),
('1017',11,'Frontend Intern','2026-09-20'),
('1018',14,'Database Engineer','2026-11-10');
