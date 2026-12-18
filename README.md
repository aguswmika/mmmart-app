# MMMart App

Aplikasi Flutter untuk supervisor tenant di acara MMMart: scan label QR barang, lihat sisa stok per
varian dan ukuran, lalu ajukan selisih hasil cek fisik. Backend dan konsol panitia ada di `../mmmart`.

Status: kerangka kosong. Belum ada login, scan, maupun pemanggilan API.

## Menjalankan

```sh
flutter pub get
flutter run
```

Hot reload otomatis: jalankan `make hot-reload` di terminal kedua (butuh `entr`).

Pemeriksaan: `flutter analyze` dan `flutter test`.

## Desain

`design/mmmart-app.figcraft` (pratinjau PNG di `design/preview/`): login, beranda, scan, hasil scan,
cek fisik, riwayat. Nama tenant dan angka di desain hanya contoh.
