<p align="center">
  <img src="assets/images/logo.png" alt="Logo FloraPulse" width="96">
</p>

<h1 align="center">FloraPulse</h1>

<p align="center">
  <strong>Kontrol dan otomasi penyiraman kebun jarak jauh berbasis Flutter, ESP32, dan MQTT.</strong>
</p>

<p align="center">
  Dirancang untuk operasional lapangan pada ponsel Android spesifikasi rendah (RAM 1-2 GB) dengan penguncian satu perangkat, timer siram fleksibel, dan penyimpanan konfigurasi permanen.
</p>

---

## Ringkasan Produk

FloraPulse menghubungkan aplikasi mobile Flutter dengan kontroler kebun ESP32 melalui broker MQTT. Aplikasi dan alat tidak perlu berada di jaringan WiFi lokal yang sama selama keduanya terhubung ke internet, atau dapat diarahkan ke broker MQTT lokal melalui pengaturan lanjutan.

```text
+-------------------+        MQTT (TCP 1883)        +-------------------------+
|    App Flutter    | <---- broker.avisha.id --->   |          ESP32          |
|  (Android / iOS)  |       (atau IP lokal)         | 4-Channel Relay + NVS   |
+-------------------+                               +-------------------------+
```

---

## Kapabilitas Utama

### Kontrol Penyiraman
- **Siram Semua Tanaman dengan Timer:** Saklar utama membuka pompa dan seluruh kran secara bersamaan. Mendukung pilihan durasi `Tanpa Batas`, `15 detik`, `30 detik`, `45 detik`, atau durasi kustom (`1-3600` detik) dengan hitung mundur langsung dan pemutusan otomatis saat waktu habis.
- **Kontrol Multi-Baris (Baris 1, 2, 3):** Setiap jalur tanaman memiliki tombol On/Off mandiri, penggantian nama lokasi/tanaman, jadwal alarm harian (WIB), dan pilihan intensitas `Level 1` hingga `Level 3`.
- **Durasi Level Kustom:** Waktu siram otomatis per level (default `15`, `30`, `45` detik) dapat diubah langsung dari tab Pengaturan.

### Keamanan Perangkat & Ketahanan Koneksi
- **Kunci Satu Perangkat (Single-Owner Pairing):** Setiap instalasi aplikasi membuat identitas unik (`FP-APP-xxxxxxxx`). ESP32 menyimpan pemilik sah secara permanen di memori NVS (`Preferences.h`) dan menolak perintah kontrol dari perangkat lain.
- **Pelepasan Pemilik Instan:** Saat pemilik menekan **Putuskan / Ganti ID Alat**, aplikasi mengirim perintah `unpair` dan ESP32 langsung mengosongkan `owner` menjadi `null` sekaligus mematikan semua relay.
- **Force Reset & Auto-Disconnect (3 Jam):** Jika tidak ada respon dari perangkat pemilik selama 3 jam (`OWNER_INACTIVITY_TIMEOUT_MS`), ESP32 otomatis menghapus pairing dan melakukan `ESP.restart()`. Di sisi aplikasi, jika ESP32 tidak merespons selama 3 jam (`espInactivityTimeout`), koneksi diputus otomatis agar perangkat dapat disambungkan ulang.
- **Reset Fisik Hardware:** Pemilik atau teknisi dapat melakukan force reset kapan saja dengan menahan tombol `BOOT` (`GPIO 0`) pada ESP32 selama 3 detik atau mengirim `RESET_PAIR` melalui Serial Monitor.

### Penyimpanan & Pengalaman Lapangan
- **Persistensi Data Lokal:** ID alat, `appClientId`, host/port broker MQTT, durasi Level 1-3, timer siram utama, nama baris, dan seluruh jadwal alarm disimpan melalui `shared_preferences` sehingga tetap utuh saat aplikasi ditutup.
- **Advance Setting MQTT:** Host/IP broker dan port dapat diubah kapan saja, termasuk sebelum alat dihubungkan.
- **Riwayat Notifikasi:** Mencatat kejadian nyata dari sistem: status online/offline alat, kran dibuka/ditutup, peringatan baterai/tangki, serta peringatan jika alat sedang terkunci oleh perangkat lain.

---

## Rekayasa Performa Mobile

Aplikasi dikunci pada orientasi **portrait** dan dioptimalkan agar tetap stabil di ponsel kelas bawah:

| Area | Implementasi Aktual | Tujuan |
|---|---|---|
| Navigasi Tab | `IndexedStack` di `HomeScreen` | Perpindahan Beranda dan Pengaturan tanpa membangun ulang widget tree |
| Isolasi Rebuild | `ListenableBuilder` terpisah untuk header status, tombol utama, dan daftar baris | Telemetri MQTT tiap 10 detik tidak memicu rebuild pada daftar jalur tanaman |
| Isolasi Repaint | `RepaintBoundary` pada tombol daya, logo, dan tiap kartu baris | Mencegah repaint global saat satu komponen berubah |
| Animasi GPU | Denyut tombol daya memakai `Transform.scale` dan `Opacity` | Menghindari rasterisasi ulang blur `BoxShadow` di setiap frame |
| Memori & Aset | Batas `imageCache` 100 item / 30 MB (`main.dart`) dan font bundel lokal (`Plus Jakarta Sans`, `Inter`) | Menekan risiko OOM di perangkat RAM 1-2 GB dan bekerja tanpa unduhan font runtime |

---

## Protokol Komunikasi MQTT

Semua perintah kontrol menggunakan awalan akun broker (`FloraPulse001/#`) dan menyertakan `owner` (`appClientId`) untuk diverifikasi oleh ESP32 sebelum mengeksekusi relay.

| Topik | Arah | Fungsi | Format Payload |
|---|---|---|---|
| `FloraPulse001/florapulse/discover` | App ke ESP32 | Pencarian alat aktif | `{"from":"app"}` |
| `FloraPulse001/florapulse/device/<ID>/pair` | App ke ESP32 | Klaim, lepas, atau heartbeat pemilik | `{"action":"pair"\|"unpair"\|"ping","owner":"<appClientId>"}` |
| `FloraPulse001/florapulse/pompa/kontrol` | App ke ESP32 | Kontrol pompa dan semua kran | `{"cmd":"1"\|"0","owner":"<appClientId>"}` |
| `FloraPulse001/florapulse/device/<ID>/valve/<1..3>/kontrol` | App ke ESP32 | Kontrol kran per baris | `{"cmd":"1"\|"0","owner":"<appClientId>"}` |
| `FloraPulse001/florapulse/device/<ID>/status` | ESP32 ke App | Telemetri tiap 10 detik dan LWT offline | JSON Status |

### Contoh Payload Status (`FloraPulse001/florapulse/device/<ID>/status`)

```json
{
  "id": "FP-Desa-01",
  "name": "Kotak Kebun Utama",
  "online": true,
  "valves": 3,
  "battery": null,
  "rssi": -58,
  "pump": false,
  "owner": "FP-APP-a1b2c3d4"
}
```

Field sensor tambahan (`battery_v`, `tank`, `tank_l`, `tank_cap_l`, `flow`) bersifat opsional. Jika sensor belum dipasang, nilai dikirim sebagai `null` atau dihilangkan dan aplikasi tidak menampilkan angka karangan. Saat ESP32 putus mendadak, broker menerbitkan LWT `{"id":"FP-Desa-01","online":false}`.

---

## Firmware ESP32 & Pemetaan Pin

Kode firmware tersedia di `firmware/florapulse_esp32/florapulse_esp32.ino`.

### Pemetaan Pin (Modul Relay 4-Channel Active-LOW)

| GPIO | Konstanta | Fungsi |
|---|---|---|
| `GPIO 13` | `VALVE_PINS[0]` | Relay 1: Kran Baris 1 |
| `GPIO 27` | `VALVE_PINS[1]` | Relay 2: Kran Baris 2 |
| `GPIO 26` | `VALVE_PINS[2]` | Relay 3: Kran Baris 3 |
| `GPIO 25` | `PUMP_PIN` | Relay 4: Pompa utama (otomatis nyala saat minimal 1 kran terbuka) |
| `GPIO 2` | `LED_PIN` | LED indikator bawaan ESP32 |
| `GPIO 0` | `RESET_PAIR_PIN` | Tombol `BOOT` ESP32 (tahan 3 detik untuk force reset pairing) |

### Langkah Upload Firmware

1. Pasang library **PubSubClient** melalui Arduino Library Manager (`WiFi.h` dan `Preferences.h` sudah termasuk pada board package ESP32).
2. Sesuaikan konfigurasi jaringan dan identitas perangkat pada bagian atas `florapulse_esp32.ino`:
   ```cpp
   const char* WIFI_SSID     = "NAMA_WIFI";
   const char* WIFI_PASSWORD = "PASSWORD_WIFI";
   const char* DEVICE_ID     = "FP-Desa-01";
   const bool  RELAY_ACTIVE_LOW = true; // Ubah ke false jika relay Active-HIGH
   ```
3. Upload ke board ESP32 dan pantau log pada Serial Monitor dengan baud rate `115200`.

---

## Struktur Proyek

```text
florapulse/
├── firmware/
│   └── florapulse_esp32/
│       └── florapulse_esp32.ino    # Firmware ESP32 (MQTT, relay, NVS pairing, force reset)
├── lib/
│   ├── main.dart                   # Entry point, lock portrait, init storage, batas imageCache
│   ├── models/
│   │   └── plant_zone.dart         # Model baris tanaman, alarm WIB, serialisasi JSON
│   ├── screens/
│   │   ├── splash_screen.dart      # Inisialisasi awal & precache aset
│   │   ├── home_screen.dart        # Beranda, tombol utama + timer, daftar baris & alarm
│   │   ├── settings_screen.dart    # Pairing ID alat, Advance Setting MQTT, durasi level
│   │   └── notifications_screen.dart # Riwayat log aktivitas sistem
│   ├── services/
│   │   ├── mqtt_service.dart       # Koneksi MQTT, pairing 1 perangkat, heartbeat, persistensi
│   │   └── mqtt_client_factory.dart # Inisialisasi klien MQTT TCP
│   ├── theme/
│   │   └── app_theme.dart          # Palet warna, bayangan, dan tipografi
│   └── widgets/
│       └── common.dart             # Komponen UI bersama (tombol, kartu, logo, snackbar)
└── test/
    ├── layout_test.dart            # Verifikasi layout pada lebar layar 320px
    ├── manual_watering_test.dart   # Pengujian saklar utama, timer siram, dan kran per baris
    └── widget_test.dart            # Pengujian navigasi, persistensi, kunci pemilik, dan timeout
```

---

## Pengembangan, Pengujian, & Build Rilis

### Prasyarat
- Flutter SDK (channel `stable`, Dart SDK `^3.13.5`)
- Android SDK API level 21+ (Android 5.0 ke atas)

### Menjalankan Aplikasi
```bash
flutter pub get
flutter run
```

### Analisis Statis & Pengujian Otomatis
```bash
flutter analyze
flutter test
```

### Build APK Rilis

Build APK universal:
```bash
flutter build apk --release
```

Atau build terpisah per arsitektur ABI untuk ukuran file lebih ringkas:
```bash
flutter build apk --release --split-per-abi
```

Hasil build tersimpan di `build/app/outputs/flutter-apk/`.
