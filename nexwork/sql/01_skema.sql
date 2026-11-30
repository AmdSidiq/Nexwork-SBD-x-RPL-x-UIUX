-- =====================================================
-- DATABASE NEXWORK
-- Sistem Informasi Manajemen Karyawan
-- Disesuaikan dengan Normalisasi 3NF & Role Subtype Terpisah
-- DBMS : MySQL
-- =====================================================

CREATE DATABASE IF NOT EXISTS nexwork;
USE nexwork;

-- 1. Master Divisi
CREATE TABLE divisi (
  id_divisi     INT PRIMARY KEY AUTO_INCREMENT,
  nama_divisi   VARCHAR(50) NOT NULL UNIQUE,
  keterangan    VARCHAR(100) NULL
);

-- 2. Master Jabatan (menghilangkan ketergantungan transitif divisi pada karyawan)
CREATE TABLE jabatan (
  id_jabatan        INT PRIMARY KEY AUTO_INCREMENT,
  id_divisi         INT NOT NULL,
  nama_jabatan      VARCHAR(50) NOT NULL,
  gaji_standar      DECIMAL(15,2) DEFAULT 0,
  tunjangan_standar DECIMAL(15,2) DEFAULT 0,
  FOREIGN KEY (id_divisi) REFERENCES divisi(id_divisi) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY uq_jabatan_divisi (id_divisi, nama_jabatan)
);

-- 3. Entitas Utama: Karyawan (Ternormalisasi 3NF)
CREATE TABLE karyawan (
  nip                  VARCHAR(20) PRIMARY KEY,
  nama_lengkap         VARCHAR(100) NOT NULL,
  email                VARCHAR(100) UNIQUE,
  no_telepon           VARCHAR(15),
  id_jabatan           INT NOT NULL,
  nip_atasan           VARCHAR(20) NULL,
  tanggal_masuk        DATE NOT NULL,
  status_kepegawaian   ENUM('tetap','kontrak','magang','nonaktif') DEFAULT 'kontrak',
  gaji_pokok           DECIMAL(15,2) NOT NULL DEFAULT 0,
  tunjangan            DECIMAL(15,2) NOT NULL DEFAULT 0,
  foto                 VARCHAR(255) NULL,
  FOREIGN KEY (id_jabatan) REFERENCES jabatan(id_jabatan) ON UPDATE CASCADE,
  FOREIGN KEY (nip_atasan) REFERENCES karyawan(nip) ON DELETE SET NULL ON UPDATE CASCADE
);

-- 3a. Entitas Pendukung: Identitas Karyawan (Data Legalitas, Kependudukan & Pajak)
CREATE TABLE identitas_karyawan (
  id_identitas INT PRIMARY KEY AUTO_INCREMENT,
  nip          VARCHAR(20) NOT NULL UNIQUE,
  nik_ktp      VARCHAR(20) NOT NULL,
  npwp         VARCHAR(25) NULL,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 3b. Entitas Pendukung: Rekening Karyawan (Data Finansial & Perbankan Karyawan)
CREATE TABLE rekening_karyawan (
  id_rekening   INT PRIMARY KEY AUTO_INCREMENT,
  nip           VARCHAR(20) NOT NULL UNIQUE,
  nama_bank     VARCHAR(50) DEFAULT 'BCA',
  no_rekening   VARCHAR(30) NOT NULL,
  nama_pemilik  VARCHAR(100) NOT NULL,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- View v_karyawan (Tampilan Denormalisasi untuk Kompatibilitas Aplikasi & Laporan)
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

-- 4. Class Pengguna (akun login milik karyawan)
CREATE TABLE pengguna (
  id_pengguna      INT PRIMARY KEY AUTO_INCREMENT,
  nip              VARCHAR(20) NOT NULL UNIQUE,
  username         VARCHAR(50) NOT NULL UNIQUE,
  password         VARCHAR(255) NOT NULL,           -- hash bcrypt
  status_akun      ENUM('aktif','terkunci') DEFAULT 'aktif',
  percobaan_gagal  INT DEFAULT 0,                   -- terkunci jika 5 kali gagal
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 4a. Role Subtype: Admin HR
CREATE TABLE admin_hr (
  id_admin       INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  tingkat_akses  VARCHAR(50) NOT NULL DEFAULT 'Super Admin',
  keterangan     VARCHAR(100) DEFAULT 'Administrator HR & Kepegawaian',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 4b. Role Subtype: Manajer
CREATE TABLE manajer (
  id_manajer     INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  divisi_kelola  VARCHAR(50),
  keterangan     VARCHAR(100) DEFAULT 'Manajer Divisi',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 4c. Role Subtype: Staf Karyawan
CREATE TABLE staf_karyawan (
  id_staf        INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  posisi_tugas   VARCHAR(50) DEFAULT 'Staff Operasional',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- View v_pengguna (untuk kompatibilitas query yang membutuhkan field role)
CREATE OR REPLACE VIEW v_pengguna AS
SELECT 
  p.id_pengguna, 
  p.nip, 
  p.username, 
  p.password, 
  p.status_akun, 
  p.percobaan_gagal,
  CASE
    WHEN a.id_admin IS NOT NULL THEN 'Admin HR'
    WHEN m.id_manajer IS NOT NULL THEN 'Manajer'
    WHEN s.id_staf IS NOT NULL THEN 'Karyawan'
    ELSE 'Karyawan'
  END AS role
FROM pengguna p
LEFT JOIN admin_hr a ON a.id_pengguna = p.id_pengguna
LEFT JOIN manajer m ON m.id_pengguna = p.id_pengguna
LEFT JOIN staf_karyawan s ON s.id_pengguna = p.id_pengguna;

-- 5. Class DokumenPendukung
CREATE TABLE dokumen_pendukung (
  id_dokumen     INT PRIMARY KEY AUTO_INCREMENT,
  nip            VARCHAR(20) NOT NULL,
  jenis_dokumen  VARCHAR(50) NOT NULL,
  nama_file      VARCHAR(255) NOT NULL,
  format_file    VARCHAR(10) NOT NULL,
  tanggal_file   DATE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 6. Class Presensi
CREATE TABLE presensi (
  id_presensi        INT PRIMARY KEY AUTO_INCREMENT,
  nip                VARCHAR(20) NOT NULL,
  tanggal            DATE NOT NULL,
  jam_check_in       TIME,
  jam_check_out      TIME,
  lokasi             VARCHAR(100),
  selfie             VARCHAR(255),
  status_kehadiran   ENUM('hadir','terlambat','izin','cuti','alpha') DEFAULT 'hadir',
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 7. Class KoreksiPresensi
CREATE TABLE koreksi_presensi (
  id_koreksi    INT PRIMARY KEY AUTO_INCREMENT,
  id_presensi   INT NOT NULL,
  tanggal       DATE NOT NULL,
  jam_koreksi   TIME NOT NULL,
  jenis         VARCHAR(10) NOT NULL DEFAULT 'masuk',
  alasan        TEXT NOT NULL,
  status        ENUM('menunggu','disetujui','ditolak') DEFAULT 'menunggu',
  tiket         VARCHAR(30) NOT NULL UNIQUE,
  FOREIGN KEY (id_presensi) REFERENCES presensi(id_presensi) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 8. Class CutiIzin
CREATE TABLE cuti_izin (
  id_pengajuan      INT PRIMARY KEY AUTO_INCREMENT,
  nip               VARCHAR(20) NOT NULL,
  id_dokumen        INT,                            -- surat dokter (jika izin sakit)
  jenis_pengajuan   VARCHAR(30) NOT NULL,           -- Cuti, Izin, Izin Sakit
  tanggal_mulai     DATE NOT NULL,
  tanggal_selesai   DATE NOT NULL,
  alasan            TEXT,
  status            ENUM('menunggu','disetujui','ditolak','menunggu pembatalan','dibatalkan') DEFAULT 'menunggu',
  alasan_penolakan  VARCHAR(255),
  FOREIGN KEY (nip)        REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (id_dokumen) REFERENCES dokumen_pendukung(id_dokumen) ON DELETE SET NULL ON UPDATE CASCADE
);

-- 9. Class SaldoCuti
CREATE TABLE saldo_cuti (
  id_saldo    INT PRIMARY KEY AUTO_INCREMENT,
  nip         VARCHAR(20) NOT NULL,
  tahun       INT NOT NULL,
  jatah_cuti  INT NOT NULL DEFAULT 12,
  sisa_cuti   INT NOT NULL DEFAULT 12,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 10. Class Penggajian
CREATE TABLE penggajian (
  id_penggajian  INT PRIMARY KEY AUTO_INCREMENT,
  nip            VARCHAR(20) NOT NULL,
  periode        VARCHAR(20) NOT NULL,              -- format: YYYY-MM
  gaji_pokok     DECIMAL(15,2) NOT NULL,
  tunjangan      DECIMAL(15,2) DEFAULT 0,
  potongan       DECIMAL(15,2) DEFAULT 0,
  adjustment     DECIMAL(15,2) DEFAULT 0,
  total_gaji     DECIMAL(15,2) NOT NULL,
  status         ENUM('draft','final','Closed') DEFAULT 'draft',
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 11. Class SlipGaji
CREATE TABLE slip_gaji (
  id_slip         INT PRIMARY KEY AUTO_INCREMENT,
  id_penggajian   INT NOT NULL UNIQUE,
  periode         VARCHAR(20) NOT NULL,
  tanggal_dibuat  DATE,
  file_pdf        VARCHAR(255) NOT NULL,
  password_pdf    VARCHAR(255),
  FOREIGN KEY (id_penggajian) REFERENCES penggajian(id_penggajian) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 12. Class Laporan (riwayat laporan yang dibuat pengguna)
CREATE TABLE laporan (
  id_laporan          INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna         INT NOT NULL,
  periode_mulai       DATE NOT NULL,
  periode_selesai     DATE NOT NULL,
  divisi              VARCHAR(50),
  status_kepegawaian  VARCHAR(20),
  status_kehadiran    VARCHAR(20),
  format              VARCHAR(10),                  -- PDF / Excel
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE
);

-- =====================================================
-- RELASI ANTAR TABEL (Normalisasi 3NF & Role Terpisah)
-- divisi (1) ------------- (N) jabatan              [Memiliki]
-- jabatan (1) ------------ (N) karyawan             [Menempati]
-- karyawan (1) ----------- (0..1) identitas_karyawan[Data Kependudukan/Pajak]
-- karyawan (1) ----------- (0..1) rekening_karyawan [Data Finansial Bank]
-- karyawan (1) ----------- (0..1) karyawan (atasan) [Memiliki Atasan]
-- karyawan (1) ----------- (1) pengguna             [Memiliki Akun]
-- pengguna (1) ----------- (0..1) admin_hr          [Role Admin HR]
-- pengguna (1) ----------- (0..1) manajer           [Role Manajer]
-- pengguna (1) ----------- (0..1) staf_karyawan     [Role Staf Karyawan]
-- pengguna (1) ----------- (N) laporan              [Membuat]
-- karyawan (1) ----------- (N) dokumen_pendukung    [Memiliki Dokumen]
-- karyawan (1) ----------- (N) presensi             [Melakukan]
-- presensi (1) ----------- (N) koreksi_presensi     [Dikoreksi]
-- karyawan (1) ----------- (N) cuti_izin            [Mengajukan]
-- dokumen_pendukung (1) -- (N) cuti_izin            [Menggunakan]
-- karyawan (1) ----------- (N) saldo_cuti           [Memiliki]
-- karyawan (1) ----------- (N) penggajian           [Memiliki]
-- penggajian (1) --------- (1) slip_gaji            [Menghasilkan]
-- =====================================================
