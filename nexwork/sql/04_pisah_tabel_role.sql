USE nexwork;

-- 1. Buat tabel role Admin HR
CREATE TABLE IF NOT EXISTS admin_hr (
  id_admin       INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  tingkat_akses  VARCHAR(50) NOT NULL DEFAULT 'Super Admin',
  keterangan     VARCHAR(100) DEFAULT 'Administrator HR & Kepegawaian',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 2. Buat tabel role Manajer
CREATE TABLE IF NOT EXISTS manajer (
  id_manajer     INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  divisi_kelola  VARCHAR(50),
  keterangan     VARCHAR(100) DEFAULT 'Manajer Divisi',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 3. Buat tabel role Staf Karyawan
CREATE TABLE IF NOT EXISTS staf_karyawan (
  id_staf        INT PRIMARY KEY AUTO_INCREMENT,
  id_pengguna    INT NOT NULL UNIQUE,
  nip            VARCHAR(20) NOT NULL UNIQUE,
  posisi_tugas   VARCHAR(50) DEFAULT 'Staff Operasional',
  FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (nip) REFERENCES karyawan(nip) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Migrasi data existing dari kolom role lama (jika kolom role masih ada)
SET @has_role_column = (
  SELECT COUNT(*) FROM information_schema.COLUMNS 
  WHERE TABLE_SCHEMA = 'nexwork' AND TABLE_NAME = 'pengguna' AND COLUMN_NAME = 'role'
);

SET @sql_admin = IF(@has_role_column > 0, 
  "INSERT IGNORE INTO admin_hr (id_pengguna, nip, tingkat_akses, keterangan) SELECT id_pengguna, nip, 'Super Admin', 'Administrator HR' FROM pengguna WHERE role = 'Admin HR'",
  "DO 0"
);
PREPARE stmt_admin FROM @sql_admin;
EXECUTE stmt_admin;
DEALLOCATE PREPARE stmt_admin;

SET @sql_manajer = IF(@has_role_column > 0,
  "INSERT IGNORE INTO manajer (id_pengguna, nip, divisi_kelola, keterangan) SELECT p.id_pengguna, p.nip, k.divisi, 'Manajer Divisi' FROM pengguna p JOIN karyawan k ON k.nip = p.nip WHERE p.role = 'Manajer'",
  "DO 0"
);
PREPARE stmt_manajer FROM @sql_manajer;
EXECUTE stmt_manajer;
DEALLOCATE PREPARE stmt_manajer;

SET @sql_staf = IF(@has_role_column > 0,
  "INSERT IGNORE INTO staf_karyawan (id_pengguna, nip, posisi_tugas) SELECT id_pengguna, nip, 'Staff Operasional' FROM pengguna WHERE role = 'Karyawan'",
  "DO 0"
);
PREPARE stmt_staf FROM @sql_staf;
EXECUTE stmt_staf;
DEALLOCATE PREPARE stmt_staf;

SET @sql_drop = IF(@has_role_column > 0,
  "ALTER TABLE pengguna DROP COLUMN role",
  "DO 0"
);
PREPARE stmt_drop FROM @sql_drop;
EXECUTE stmt_drop;
DEALLOCATE PREPARE stmt_drop;

-- Buat View v_pengguna untuk query kompatibilitas role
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
