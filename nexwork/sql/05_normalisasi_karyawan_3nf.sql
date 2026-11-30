USE nexwork;

-- =========================================================================
-- MIGRASI NORMALISASI TABEL KARYAWAN HINGGA 3NF (Third Normal Form)
-- =========================================================================
-- Mengatasi:
-- 1. Transitive Dependency: karyawan.nip -> jabatan -> divisi
--    (dipisah menjadi tabel divisi & jabatan)
-- 2. Entitas Identitas Legal/Pajak Karyawan: nik, nik_ktp, npwp
--    (dipisah menjadi tabel identitas_karyawan)
-- 3. Entitas Rekening Perbankan/Finansial: no_rekening, nama_pemilik_rekening
--    (dipisah menjadi tabel rekening_karyawan)
-- 4. Relasi Hierarki Atasan Karyawan: atasan_langsung (string)
--    (diganti menjadi self-referencing foreign key nip_atasan -> karyawan.nip)
-- =========================================================================

-- 1. Buat Tabel Divisi (Entitas Master Divisi)
CREATE TABLE IF NOT EXISTS divisi (
  id_divisi     INT PRIMARY KEY AUTO_INCREMENT,
  nama_divisi   VARCHAR(50) NOT NULL UNIQUE,
  keterangan    VARCHAR(100) NULL
);

-- 2. Buat Tabel Jabatan (Entitas Master Jabatan, berelasi ke Divisi)
CREATE TABLE IF NOT EXISTS jabatan (
  id_jabatan        INT PRIMARY KEY AUTO_INCREMENT,
  id_divisi         INT NOT NULL,
  nama_jabatan      VARCHAR(50) NOT NULL,
  gaji_standar      DECIMAL(15,2) DEFAULT 0,
  tunjangan_standar DECIMAL(15,2) DEFAULT 0,
  FOREIGN KEY (id_divisi) REFERENCES divisi(id_divisi) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY uq_jabatan_divisi (id_divisi, nama_jabatan)
);

-- 3. Isi Data Divisi Awal
INSERT IGNORE INTO divisi (nama_divisi, keterangan) VALUES
('HR', 'Human Resources & Kepegawaian'),
('Teknologi', 'Teknologi Informasi & Rekayasa Perangkat Lunak'),
('Keuangan', 'Keuangan & Akuntansi');

-- 4. Isi Data Jabatan Awal berdasarkan Divisi
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Admin HR', 8500000, 1200000 FROM divisi d WHERE d.nama_divisi = 'HR';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Staf HR', 6500000, 600000 FROM divisi d WHERE d.nama_divisi = 'HR';

INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Manajer Teknologi', 12000000, 2000000 FROM divisi d WHERE d.nama_divisi = 'Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Frontend Developer', 7500000, 900000 FROM divisi d WHERE d.nama_divisi = 'Teknologi';
INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Backend Developer', 7800000, 900000 FROM divisi d WHERE d.nama_divisi = 'Teknologi';

INSERT IGNORE INTO jabatan (id_divisi, nama_jabatan, gaji_standar, tunjangan_standar)
SELECT d.id_divisi, 'Staf Keuangan', 6800000, 700000 FROM divisi d WHERE d.nama_divisi = 'Keuangan';

-- 5. Tambahkan kolom id_jabatan dan nip_atasan ke tabel karyawan (jika belum ada)
SET @has_id_jabatan = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='id_jabatan');
SET @sql_add_col1 = IF(@has_id_jabatan = 0, 'ALTER TABLE karyawan ADD COLUMN id_jabatan INT NULL AFTER no_telepon', 'DO 0');
PREPARE stmt_add1 FROM @sql_add_col1; EXECUTE stmt_add1; DEALLOCATE PREPARE stmt_add1;

SET @has_nip_atasan = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='nip_atasan');
SET @sql_add_col2 = IF(@has_nip_atasan = 0, 'ALTER TABLE karyawan ADD COLUMN nip_atasan VARCHAR(20) NULL AFTER id_jabatan', 'DO 0');
PREPARE stmt_add2 FROM @sql_add_col2; EXECUTE stmt_add2; DEALLOCATE PREPARE stmt_add2;

-- 6. Migrasikan id_jabatan dan nip_atasan di tabel karyawan
SET @has_jabatan_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='jabatan');
SET @sql_map_jab = IF(@has_jabatan_col > 0, 
  'UPDATE karyawan k JOIN jabatan j ON j.nama_jabatan = k.jabatan SET k.id_jabatan = j.id_jabatan WHERE k.id_jabatan IS NULL',
  'DO 0'
);
PREPARE stmt_map_jab FROM @sql_map_jab; EXECUTE stmt_map_jab; DEALLOCATE PREPARE stmt_map_jab;

-- Default fallback jika ada jabatan yang belum ter-mapping
UPDATE karyawan SET id_jabatan = (SELECT id_jabatan FROM jabatan LIMIT 1) WHERE id_jabatan IS NULL;

-- Map nip_atasan berdasarkan atasan_langsung
SET @has_atasan_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='atasan_langsung');
SET @sql_map_atasan = IF(@has_atasan_col > 0,
  'UPDATE karyawan k JOIN karyawan a ON a.nama_lengkap = k.atasan_langsung SET k.nip_atasan = a.nip WHERE k.nip_atasan IS NULL',
  'DO 0'
);
PREPARE stmt_map_atasan FROM @sql_map_atasan; EXECUTE stmt_map_atasan; DEALLOCATE PREPARE stmt_map_atasan;

-- Beri NOT NULL pada id_jabatan
ALTER TABLE karyawan MODIFY COLUMN id_jabatan INT NOT NULL;

-- Tambahkan foreign key untuk id_jabatan dan nip_atasan (jika belum ada)
SET @fk_jabatan_exists = (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND CONSTRAINT_NAME='fk_karyawan_jabatan');
SET @sql_fk1 = IF(@fk_jabatan_exists = 0, 'ALTER TABLE karyawan ADD CONSTRAINT fk_karyawan_jabatan FOREIGN KEY (id_jabatan) REFERENCES jabatan(id_jabatan) ON UPDATE CASCADE', 'DO 0');
PREPARE stmt_fk1 FROM @sql_fk1; EXECUTE stmt_fk1; DEALLOCATE PREPARE stmt_fk1;

SET @fk_atasan_exists = (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND CONSTRAINT_NAME='fk_karyawan_atasan');
SET @sql_fk2 = IF(@fk_atasan_exists = 0, 'ALTER TABLE karyawan ADD CONSTRAINT fk_karyawan_atasan FOREIGN KEY (nip_atasan) REFERENCES karyawan(nip) ON DELETE SET NULL ON UPDATE CASCADE', 'DO 0');
PREPARE stmt_fk2 FROM @sql_fk2; EXECUTE stmt_fk2; DEALLOCATE PREPARE stmt_fk2;

-- 7. Buat Tabel Identitas Karyawan (Data Kependudukan & Pajak)
CREATE TABLE IF NOT EXISTS identitas_karyawan (
  id_identitas INT PRIMARY KEY AUTO_INCREMENT,
  nip          VARCHAR(20) NOT NULL UNIQUE,
  nik_ktp      VARCHAR(20) NOT NULL,
  npwp         VARCHAR(25) NULL,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Migrasi data identitas dari karyawan
SET @has_nik_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='nik');
SET @sql_mig_id = IF(@has_nik_col > 0,
  "INSERT IGNORE INTO identitas_karyawan (nip, nik_ktp, npwp) SELECT nip, COALESCE(NULLIF(nik_ktp,''), nik, nip), npwp FROM karyawan",
  "DO 0"
);
PREPARE stmt_mig_id FROM @sql_mig_id; EXECUTE stmt_mig_id; DEALLOCATE PREPARE stmt_mig_id;

-- 8. Buat Tabel Rekening Karyawan (Data Perbankan / Finansial)
CREATE TABLE IF NOT EXISTS rekening_karyawan (
  id_rekening   INT PRIMARY KEY AUTO_INCREMENT,
  nip           VARCHAR(20) NOT NULL UNIQUE,
  nama_bank     VARCHAR(50) DEFAULT 'BCA',
  no_rekening   VARCHAR(30) NOT NULL,
  nama_pemilik  VARCHAR(100) NOT NULL,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Migrasi data rekening dari karyawan (jika ada data)
SET @has_rek_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='no_rekening');
SET @sql_mig_rek = IF(@has_rek_col > 0,
  "INSERT IGNORE INTO rekening_karyawan (nip, nama_bank, no_rekening, nama_pemilik) SELECT nip, 'BCA', no_rekening, nama_pemilik_rekening FROM karyawan WHERE no_rekening IS NOT NULL AND no_rekening <> ''",
  "DO 0"
);
PREPARE stmt_mig_rek FROM @sql_mig_rek; EXECUTE stmt_mig_rek; DEALLOCATE PREPARE stmt_mig_rek;

-- 9. Buat View v_karyawan untuk kompatibilitas aplikasi & pelaporan
CREATE OR REPLACE VIEW v_karyawan AS
SELECT 
  k.nip,
  COALESCE(ik.nik_ktp, k.nip) AS nik,
  ik.nik_ktp,
  ik.npwp,
  k.nama_lengkap,
  k.email,
  k.no_telepon,
  k.id_jabatan,
  j.nama_jabatan AS jabatan,
  d.id_divisi,
  d.nama_divisi AS divisi,
  k.nip_atasan,
  COALESCE(ka.nama_lengkap, '-') AS atasan_langsung,
  k.tanggal_masuk,
  k.status_kepegawaian,
  rk.nama_bank,
  rk.no_rekening,
  rk.nama_pemilik AS nama_pemilik_rekening,
  k.gaji_pokok,
  k.tunjangan,
  k.foto
FROM karyawan k
JOIN jabatan j ON j.id_jabatan = k.id_jabatan
JOIN divisi d ON d.id_divisi = j.id_divisi
LEFT JOIN karyawan ka ON ka.nip = k.nip_atasan
LEFT JOIN identitas_karyawan ik ON ik.nip = k.nip
LEFT JOIN rekening_karyawan rk ON rk.nip = k.nip;

-- 10. Hapus kolom transitif dan menumpuk dari tabel fisik karyawan (menjadikannya murni 3NF)
SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='divisi');
SET @sql_drop1 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN divisi', 'DO 0');
PREPARE s1 FROM @sql_drop1; EXECUTE s1; DEALLOCATE PREPARE s1;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='jabatan');
SET @sql_drop2 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN jabatan', 'DO 0');
PREPARE s2 FROM @sql_drop2; EXECUTE s2; DEALLOCATE PREPARE s2;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='atasan_langsung');
SET @sql_drop3 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN atasan_langsung', 'DO 0');
PREPARE s3 FROM @sql_drop3; EXECUTE s3; DEALLOCATE PREPARE s3;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='nik');
SET @sql_drop4 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN nik', 'DO 0');
PREPARE s4 FROM @sql_drop4; EXECUTE s4; DEALLOCATE PREPARE s4;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='nik_ktp');
SET @sql_drop5 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN nik_ktp', 'DO 0');
PREPARE s5 FROM @sql_drop5; EXECUTE s5; DEALLOCATE PREPARE s5;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='npwp');
SET @sql_drop6 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN npwp', 'DO 0');
PREPARE s6 FROM @sql_drop6; EXECUTE s6; DEALLOCATE PREPARE s6;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='no_rekening');
SET @sql_drop7 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN no_rekening', 'DO 0');
PREPARE s7 FROM @sql_drop7; EXECUTE s7; DEALLOCATE PREPARE s7;

SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='nexwork' AND TABLE_NAME='karyawan' AND COLUMN_NAME='nama_pemilik_rekening');
SET @sql_drop8 = IF(@has_col > 0, 'ALTER TABLE karyawan DROP COLUMN nama_pemilik_rekening', 'DO 0');
PREPARE s8 FROM @sql_drop8; EXECUTE s8; DEALLOCATE PREPARE s8;
