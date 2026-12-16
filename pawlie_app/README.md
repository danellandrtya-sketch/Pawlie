# Pawlie App

## Menjalankan aplikasi

Pastikan Apache dan MySQL Laragon aktif, lalu jalankan dari folder `pawlie_app`:

```powershell
flutter pub get
flutter run
```

Flutter memilih device yang terhubung. Untuk Chrome, gunakan `flutter run -d chrome`.

API lokal otomatis memakai `10.0.2.2` di Android emulator dan `localhost` di
Chrome/desktop. Untuk perangkat Android fisik, berikan alamat IP komputer yang
menjalankan Laragon:

```powershell
flutter run --dart-define=API_BASE_URL=http://<IP-KOMPUTER>/pawlie/pawlie_api
```

Saat menjalankan di Chrome, pastikan Apache dan MySQL Laragon aktif. Foto
hewan di `pawlie_api/uploads/hewan` memakai aturan CORS pada `.htaccess`;
Apache harus mengaktifkan `mod_headers` dan mengizinkan `.htaccess` di folder
proyek. Beranda dan katalog mengambil data hewan serta foto dari database yang
sama.

## Panel admin

Dengan Apache dan MySQL Laragon aktif, buka `http://localhost/pawlie/admin/`.
Panel ini memakai database `db_pawlie` yang sama dengan aplikasi, termasuk
halaman untuk memeriksa pengajuan adopsi, mencatat adopsi langsung, dan
mengelola jadwal kunjungan shelter. Perubahan status akan dikirim sebagai
notifikasi ke akun pengguna terkait. Atur environment variable
`PAWLIE_ADMIN_USERNAME` dan
`PAWLIE_ADMIN_PASSWORD_HASH` pada environment Apache sebelum login. Buat hash
password secara lokal dengan `php -r "echo password_hash('password-kuat', PASSWORD_DEFAULT);"`
dan jangan menyimpan password atau hash ke repository.

## Akun pengguna

Ketuk kartu profil di halaman **Akun Saya** untuk mengubah nama. Perubahan
memerlukan kata sandi saat ini. Jadwal kunjungan shelter dapat dibuka dari
detail hewan atau menu akun.

## Alur adopsi

Pengguna dapat menjadwalkan kunjungan shelter untuk melihat hewan secara
langsung; kunjungan ini opsional dan bukan syarat pengajuan adopsi. Pengajuan
online dilakukan dari detail hewan atau halaman **Proses Adopsi**, dengan
unggahan KTP (JPG, PNG, atau PDF; maksimal 5 MB), informasi tempat tinggal,
pengalaman merawat hewan, alasan adopsi, persetujuan penghuni rumah, dan
komitmen terhadap persyaratan adopsi. Admin meninjau pengajuan dan dokumen KTP
melalui panel admin. Dokumen KTP disimpan di luar web root menggunakan
`PAWLIE_PRIVATE_UPLOAD_DIR` (disarankan menunjuk ke direktori privat yang
memiliki akses terbatas).

Pada formulir, pemohon memilih pengantaran atau pengambilan di shelter; alamat
lengkap diisi pemohon jika memilih pengantaran. Pilihan dapat diubah selama
pengajuan masih menunggu tinjauan dengan konfirmasi kata sandi saat ini. Admin
meninjau dan menyetujui pengajuan, mengonfirmasi ongkir pengantaran, serta
menentukan tanggal dan waktu serah terima. Tidak ada biaya adopsi tetap;
pengambilan di shelter tanpa ongkir.
Invoice tersedia setelah pembayaran ongkir simulasi (atau persetujuan tanpa
ongkir), sedangkan sertifikat digital muncul setelah admin menyelesaikan serah
terima. Admin juga dapat mencatat adopsi yang dilakukan langsung di shelter;
hewan akan ditandai teradopsi. Pembayaran aplikasi masih simulasi, bukan
transaksi sungguhan.

## Pembayaran

Alur pembayaran QRIS/transfer saat ini hanya simulasi untuk pengujian UI.
QR dan nomor referensi demo tidak dapat dipakai untuk membayar sungguhan.
Invoice dan notifikasi muncul setelah tombol simulasi pembayaran berhasil
ditekan.
