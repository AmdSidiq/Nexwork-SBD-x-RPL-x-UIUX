USE nexwork;
ALTER TABLE karyawan
  ADD COLUMN gaji_pokok DECIMAL(15,2) NOT NULL DEFAULT 0,
  ADD COLUMN tunjangan DECIMAL(15,2) NOT NULL DEFAULT 0,
  ADD COLUMN foto VARCHAR(255) NULL;
ALTER TABLE koreksi_presensi ADD COLUMN jenis VARCHAR(10) NOT NULL DEFAULT 'masuk';
UPDATE karyawan SET gaji_pokok=8500000,tunjangan=1200000 WHERE nip='1001';
UPDATE karyawan SET gaji_pokok=12000000,tunjangan=2000000 WHERE nip='1002';
UPDATE karyawan SET gaji_pokok=7500000,tunjangan=900000 WHERE nip='1003';
UPDATE karyawan SET gaji_pokok=7800000,tunjangan=900000 WHERE nip='1004';
UPDATE karyawan SET gaji_pokok=6800000,tunjangan=700000 WHERE nip='1005';
UPDATE karyawan SET gaji_pokok=6500000,tunjangan=600000 WHERE nip='1006';
INSERT INTO presensi (nip,tanggal,jam_check_in,jam_check_out,lokasi,status_kehadiran)
SELECT k.nip, CURDATE() - INTERVAL n.i DAY,
  IF((n.i + CAST(k.nip AS UNSIGNED)) % 4 = 0,'08:32:00','07:55:00'), '17:05:00', '-5.3646,105.2431',
  IF((n.i + CAST(k.nip AS UNSIGNED)) % 4 = 0,'terlambat','hadir')
FROM karyawan k JOIN (SELECT 1 i UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5) n;
INSERT INTO cuti_izin (nip,jenis_pengajuan,tanggal_mulai,tanggal_selesai,alasan) VALUES
('1003','Cuti',CURDATE() + INTERVAL 7 DAY,CURDATE() + INTERVAL 9 DAY,'Acara keluarga'),
('1004','Izin',CURDATE() + INTERVAL 2 DAY,CURDATE() + INTERVAL 2 DAY,'Urusan administrasi');

ALTER TABLE karyawan ADD UNIQUE KEY uq_karyawan_email (email);
