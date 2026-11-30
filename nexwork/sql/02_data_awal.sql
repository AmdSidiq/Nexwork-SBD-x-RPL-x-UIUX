USE nexwork;

-- 1. Master Divisi
INSERT INTO divisi (id_divisi, nama_divisi, keterangan) VALUES
(1, 'HR', 'Human Resources & Kepegawaian'),
(2, 'Teknologi', 'Teknologi Informasi & Rekayasa Perangkat Lunak'),
(3, 'Keuangan', 'Keuangan & Akuntansi');

-- 2. Master Jabatan
INSERT INTO jabatan (id_jabatan, id_divisi, nama_jabatan, gaji_standar, tunjangan_standar) VALUES
(1, 1, 'Admin HR', 8500000, 1200000),
(2, 1, 'Staf HR', 6500000, 600000),
(3, 2, 'Manajer Teknologi', 12000000, 2000000),
(4, 2, 'Frontend Developer', 7500000, 900000),
(5, 2, 'Backend Developer', 7800000, 900000),
(6, 3, 'Staf Keuangan', 6800000, 700000);

-- 3. Entitas Karyawan (3NF: berelasi ke jabatan dan hierarki atasan nip_atasan)
INSERT INTO karyawan (nip,nama_lengkap,email,no_telepon,id_jabatan,nip_atasan,tanggal_masuk,status_kepegawaian,gaji_pokok,tunjangan) VALUES
('1001','Rina Wulandari','rina@nexwork.id','081234000001',1,NULL,'2022-01-10','tetap',8500000,1200000),
('1002','Dimas Prakoso','dimas@nexwork.id','081234000002',3,NULL,'2022-03-01','tetap',12000000,2000000),
('1003','Sari Anggraini','sari@nexwork.id','081234000003',4,'1002','2023-05-01','tetap',7500000,900000),
('1004','Bagas Pratama','bagas@nexwork.id','081234000004',5,'1002','2023-06-01','kontrak',7800000,900000),
('1005','Putri Maharani','putri@nexwork.id','081234000005',6,NULL,'2024-01-15','kontrak',6800000,700000),
('1006','Andi Saputra','andi@nexwork.id','081234000006',2,'1001','2024-02-01','magang',6500000,600000);

-- 4. Identitas Kependudukan & Pajak Karyawan
INSERT INTO identitas_karyawan (nip, nik_ktp, npwp) VALUES
('1001','3201000000000001',NULL),
('1002','3201000000000002',NULL),
('1003','3201000000000003',NULL),
('1004','3201000000000004',NULL),
('1005','3201000000000005',NULL),
('1006','3201000000000006',NULL);

-- 5. Rekening Finansial / Bank Karyawan
INSERT INTO rekening_karyawan (nip, nama_bank, no_rekening, nama_pemilik) VALUES
('1001','BCA','1230000001','Rina Wulandari'),
('1002','BCA','1230000002','Dimas Prakoso'),
('1003','BCA','1230000003','Sari Anggraini'),
('1004','BCA','1230000004','Bagas Pratama'),
('1005','BCA','1230000005','Putri Maharani'),
('1006','BCA','1230000006','Andi Saputra');

-- 6. Akun Pengguna
INSERT INTO pengguna (id_pengguna,nip,username,password) VALUES
(1,'1001','admin','$2y$10$yW4SpCzHgxUcmBYA.2sfaudcKpBc4d8WpiVd/GFuEdhgoIF0fPm0i'),
(2,'1002','manajer','$2y$10$kc9GAHnzvcSB0hwycSAp6eeWdM0w8wOFxwelUJpcBNRc80YaCRmJ6'),
(3,'1003','karyawan','$2y$10$csWdWefx.n4gt7Zn5M3J0OkoA00b/gwZGutMPc.Ec/K3tQpn/95Oy');

-- 7. Data Role Subtype Karyawan
INSERT INTO admin_hr (id_pengguna, nip, tingkat_akses, keterangan) VALUES
(1, '1001', 'Super Admin', 'Administrator HR & Kepegawaian');

INSERT INTO manajer (id_pengguna, nip, divisi_kelola, keterangan) VALUES
(2, '1002', 'Teknologi', 'Manajer Divisi');

INSERT INTO staf_karyawan (id_pengguna, nip, posisi_tugas) VALUES
(3, '1003', 'Frontend Developer');

-- 8. Saldo Cuti Awal
INSERT INTO saldo_cuti (nip,tahun,jatah_cuti,sisa_cuti) VALUES
('1001',2026,12,12),('1002',2026,12,12),('1003',2026,12,12),('1004',2026,12,12),('1005',2026,12,12),('1006',2026,12,12);
