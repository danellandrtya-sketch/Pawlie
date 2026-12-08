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
