USE nexwork;

-- Hapus tabel yang tidak digunakan oleh aplikasi Nexwork:
-- 1. koreksi_presensi (fitur koreksi & persetujuan koreksi presensi sudah dihapus)
-- 2. laporan (tabel riwayat laporan tidak pernah digunakan oleh backend aplikasi)
-- 3. karyawan_proyek & proyek (tabel contoh yang tidak terhubung dengan fitur aplikasi)

DROP TABLE IF EXISTS koreksi_presensi;
DROP TABLE IF EXISTS laporan;
DROP TABLE IF EXISTS karyawan_proyek;
DROP TABLE IF EXISTS proyek;
