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

## Panel admin

Dengan Apache dan MySQL Laragon aktif, buka `http://localhost/pawlie/admin/`.
Panel ini memakai database `db_pawlie` yang sama dengan aplikasi, termasuk
halaman untuk memeriksa pengajuan adopsi, jadwal kunjungan shelter, dan survei
kunjungan adopsi. Perubahan status akan dikirim sebagai notifikasi ke akun
pengguna terkait. Atur environment variable `PAWLIE_ADMIN_USERNAME` dan
`PAWLIE_ADMIN_PASSWORD_HASH` pada environment Apache sebelum login. Buat hash
password secara lokal dengan `php -r "echo password_hash('password-kuat', PASSWORD_DEFAULT);"`
dan jangan menyimpan password atau hash ke repository.

## Alur adopsi

Pengguna menjadwalkan survei dari detail hewan, lalu datang ke shelter. Setelah
admin menandai survei **Selesai Berkunjung**, pengguna dapat membuka **Proses
Adopsi**, membaca persyaratan, dan mengirim pengajuan. Checkout hanya tersedia
setelah admin menyetujui pengajuan dan mengatur serah terima. Tidak ada biaya
adopsi tetap; hanya ongkir jika hewan diantar. Pengambilan di shelter gratis.
Invoice tersedia setelah pembayaran ongkir simulasi (atau persetujuan tanpa
ongkir), sedangkan sertifikat digital muncul setelah admin menyelesaikan serah
terima. Pembayaran aplikasi masih simulasi, bukan transaksi sungguhan.

## Pembayaran

Alur pembayaran QRIS/transfer saat ini hanya simulasi untuk pengujian UI.
QR dan nomor referensi demo tidak dapat dipakai untuk membayar sungguhan.
Invoice dan notifikasi muncul setelah tombol simulasi pembayaran berhasil
ditekan.
