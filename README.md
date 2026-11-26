<p align="center">
  <img src="assets/images/logo.png" alt="Logo FloraPulse" width="100">
</p>

<h1 align="center">FloraPulse</h1>

<p align="center">
  <b>Aplikasi kontrol & otomasi penyiram kebun berbasis Flutter dan ESP32 via MQTT.</b>
</p>

---

## Gambaran Sistem

FloraPulse menghubungkan aplikasi mobile dengan kontroler kebun (ESP32) melalui broker MQTT melalui internet. Aplikasi ini dirancang sederhana dan ramah untuk penggunaan di lapangan/kebun, serta dioptimalkan agar tetap lancar di perangkat Android berspesifikasi rendah (RAM 1–2 GB).

```
┌──────────────────┐            MQTT (Internet)            ┌──────────────────┐
│   App Flutter    │ ◄─── broker.emqx.io : 1883 ───► │      ESP32       │
│  (HP Android)    │         (atau IP Lokal)               │  Relay + Solenoid│
└──────────────────┘                                       └──────────────────┘
```

Kedua perangkat tidak perlu berada dalam satu jaringan WiFi lokal. Cukup memiliki koneksi internet aktif.

---

## Fitur Utama

### 1. Beranda Kebun
- **Siram Semua Tanaman**: Kontrol saklar utama pompa dengan indikator status riil.
- **Jalur Tanaman Kebun (Multi-Baris)**:
  - Kontrol On/Off mandiri untuk masing-masing baris (Baris 1, Baris 2, Baris 3).
  - Penjadwalan alarm penyiraman per baris dengan format jam (WIB).
  - Pilihan intensitas level siram (Level 1, Level 2, Level 3).
- **Proteksi Penguncian**: Tampilan Beranda otomatis terkunci dengan petunjuk yang jelas jika alat belum dipasangkan di menu Pengaturan.

### 2. Pengaturan
- **Setup ID Alat**: Sambungkan aplikasi ke ID perangkat (misalnya `FP-Desa-01`) dengan opsi demo instan.
- **Advance Setting (IP MQTT)**: Konfigurasi host/IP broker dan port secara bebas. Dapat diatur kapan saja, termasuk sebelum alat dihubungkan.
- **Durasi Tiap Level Siram**: Kustomisasi durasi semprotan dalam detik untuk Level 1, 2, dan 3.
- **Manajemen Perangkat**: Tinjau status koneksi, sinyal RSSI, dan opsi pemutusan alat.

### 3. Notifikasi Riwayat
- Log aktivitas sistem secara otomatis: status online/offline alat, kran dibuka/ditutup, peringatan aki, dan status tangki air.

---

## Optimasi Performa & Kompatibilitas Perangkat

Aplikasi dibangun dengan fokus stabilitas pada ponsel kelas bawah:
- **IndexedStack Navigation**: Pergantian tab Beranda dan Pengaturan instan (0 ms) tanpa destruksi widget tree atau lag render ulang.
- **Bebas GPU `saveLayer`**: Menghilangkan efek blur dan clipping anti-alias berat yang sering menyebabkan *skipped frames* pada GPU Adreno/Mali lawas.
- **Isolasi Repaint**: Komponen dinamis (seperti tombol animasi glow dan daftar jalur tanaman) diisolasi dengan `RepaintBoundary` agar tidak memicu repaint global.
- **Batas Cache Memori**: Cache gambar dibatasi maksimum 30 MB untuk mencegah *Out-Of-Memory* (OOM) pada ponsel ber-RAM 1–2 GB.
- **Font Lokal Bundel**: Menggunakan Plus Jakarta Sans dan Inter langsung dari folder assets tanpa ketergantungan unduhan runtime (dapat berjalan luring).

---

## Protokol MQTT

### Topik & Payload

| Topik | Arah | Fungsi | Payload |
|---|---|---|---|
| `florapulse/discover` | App → Alat | Pencarian alat aktif | `{"from":"app"}` |
| `florapulse/pompa/kontrol` | App → Alat | Kontrol saklar kran utama | `1` (Nyala) / `0` (Mati) |
| `florapulse/device/<ID>/status` | Alat → App | Telemetri periodik (10 dtk) | JSON Status |

### Contoh Format Status Alat (JSON)
```json
{
  "id": "FP-Desa-01",
  "name": "Kotak Kebun Utama",
  "online": true,
  "valves": 3,
  "battery": 98,
  "battery_v": 12.6,
  "tank": 82,
  "tank_l": 4.1,
  "tank_cap_l": 5.0,
  "flow": 0.0,
  "rssi": -58,
  "pump": false
}
```

*Catatan: Jika sensor baterai/tangki belum terpasang fisik, sensor bernilai `null` dan aplikasi tidak akan mengarang angka palsu.*

---

## Struktur Proyek

```
lib/
├── main.dart                       # Entry point & inisialisasi limit cache
├── models/
│   └── plant_zone.dart             # Model data baris tanaman & alarm
├── screens/
│   ├── splash_screen.dart          # Layar inisialisasi awal
│   ├── home_screen.dart            # Beranda kontrol kran & alarm
│   ├── settings_screen.dart        # Setup alat, advance MQTT, durasi level
│   └── notifications_screen.dart   # Riwayat log aktivitas
├── services/
│   ├── mqtt_service.dart           # State management & logika komunikasi MQTT
│   ├── mqtt_client_factory_io.dart # TCP client untuk Android/iOS/Desktop
│   └── mqtt_client_factory_web.dart# WebSocket client untuk Web
├── theme/
│   └── app_theme.dart              # Sistem warna & tipografi
└── widgets/
    └── common.dart                 # Komponen UI bersama (logo, tombol, header)
```

---

## Menjalankan & Membangun Aplikasi

### Persyaratan
- Flutter SDK (stable channel)
- Android SDK dengan API level 21+ (Android 5.0 Lollipop ke atas)

### Menjalankan dalam Mode Pengembangan
```bash
flutter pub get
flutter run
```

### Menjalankan Pengujian (Unit & Widget Test)
```bash
flutter test
flutter analyze
```

### Build APK Rilis
Gunakan split per ABI agar ukuran file kecil dan optimal untuk masing-masing chipset:

```bash
flutter build apk --release --split-per-abi
```

File APK siap pakai akan tersedia di `build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` (HP Android modern 64-bit)
- `app-armeabi-v7a-release.apk` (HP Android lama/entry-level 32-bit)

---

## Konfigurasi Firmware ESP32

Sketch Arduino tersedia pada folder `firmware/florapulse_esp32/florapulse_esp32.ino`.

1. Pasang library **PubSubClient** via Arduino Library Manager.
2. Konfigurasikan SSID WiFi, Password, dan Device ID pada kode sumber:
   ```cpp
   const char* ssid = "NAMA_WIFI";
   const char* password = "PASSWORD_WIFI";
   const char* DEVICE_ID = "FP-Desa-01";
   const int RELAY_PIN = 26; // Sesuaikan dengan GPIO relay Anda
   ```
3. Upload ke ESP32 dan pantau serial monitor pada baudrate `115200`.
