# MMMart App

Aplikasi Flutter untuk supervisor tenant di acara MMMart: scan label QR barang, lihat sisa stok per
varian dan ukuran, lalu ajukan selisih hasil cek fisik. Backend dan konsol panitia ada di `../mmmart`.

Status: login, daftar isi ulang, daftar produk, detail stok per ukuran, dan scan QR / ketik SKU sudah ada.
Cek fisik, riwayat, dan data penjualan belum.

## Menjalankan

```sh
flutter pub get
flutter run --dart-define=API_URL=http://192.168.1.10:8080
```

`API_URL` adalah alamat server `../mmmart` (tanpa `/api/v1`). Build release hanya menerima HTTPS;
HTTP biasa hanya diizinkan di build debug untuk server lokal.

Hot reload otomatis: jalankan `make hot-reload` di terminal kedua (butuh `entr`).

Pemeriksaan: `flutter analyze` dan `flutter test`.

## Desain

`design/mmmart-app.figcraft` (pratinjau PNG di `design/preview/`): login, beranda, scan, hasil scan,
cek fisik, riwayat. Nama tenant dan angka di desain hanya contoh.
