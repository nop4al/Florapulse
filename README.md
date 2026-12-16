<div align="center">

<img src="assets/images/logo.png" alt="FloraPulse Logo" width="88" />

<h1>FloraPulse</h1>

<p><strong>Sistem Irigasi Pintar Berbasis IoT, Aplikasi Mobile Flutter, dan Showcase Web</strong></p>

<p>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://www.espressif.com/en/products/socs/esp32"><img src="https://img.shields.io/badge/ESP32-Arduino_Core-E7352C?style=flat-square&logo=espressif&logoColor=white" alt="ESP32" /></a>
  <a href="https://nextjs.org"><img src="https://img.shields.io/badge/Next.js-16.5-000000?style=flat-square&logo=nextdotjs&logoColor=white" alt="Next.js 16" /></a>
  <a href="https://mqtt.org"><img src="https://img.shields.io/badge/Protocol-MQTT_1883-660066?style=flat-square&logo=mqtt&logoColor=white" alt="MQTT" /></a>
  <a href="https://github.com/nop4al/Florapulse/releases/latest"><img src="https://img.shields.io/github/v/release/nop4al/Florapulse?style=flat-square&label=Release&color=2E6F28" alt="GitHub Release" /></a>
</p>

<p>
  <a href="#arsitektur-sistem">Arsitektur</a> |
  <a href="#ekosistem-proyek">Ekosistem</a> |
  <a href="#kapabilitas-utama">Fitur</a> |
  <a href="#rekayasa-performa-mobile">Performa</a> |
  <a href="#protokol-komunikasi-mqtt">Protokol MQTT</a> |
  <a href="#firmware-esp32--pemetaan-pin">Hardware ESP32</a> |
  <a href="#pengembangan-pengujian--deploy">Build &amp; Deploy</a>
</p>

</div>

---

**FloraPulse** adalah platform otomasi penyiraman tanaman berbasis **Flutter** dan **ESP32** yang dirancang untuk kendali irigasi kebun secara jarak jauh melalui protokol **MQTT**. Proyek ini menggabungkan aplikasi Android yang responsif untuk penggunaan harian, firmware ESP32 dengan mekanisme penguncian kepemilikan (*single-owner pairing*), serta situs showcase interaktif untuk demonstrasi dan distribusi APK.

---

## Arsitektur Sistem

Seluruh komunikasi antara aplikasi mobile dan kontroler lapangan berjalan melalui broker `broker.avisha.id` pada port TCP `1883` dengan namespace topik khusus akun (`<username>/florapulse/...`), sementara situs web menampung demo interaktif serta distribusi rilis APK dari GitHub Releases.

```mermaid
flowchart LR
    subgraph Mobile["Aplikasi Mobile (Flutter)"]
        APP["FloraPulse App<br/>FP-APP-xxxxxxxx"]
        DEMO["Mode Demo Lokal<br/>FP-DEMO-01"]
    end

    subgraph Broker["MQTT Broker"]
        MQTT["broker.avisha.id:1883<br/>Prefix: FloraPulse001/florapulse/..."]
    end

    subgraph Field["Kontroler Lapangan (ESP32)"]
        ESP["ESP32 + NVS Preferences<br/>Default ID: FP-Desa-01"]
        RELAY["4-Channel Relay Active Low<br/>Pompa GPIO 25 + 3 Valve GPIO 13,27,26"]
    end

    subgraph Web["Website & Distribusi (Next.js)"]
        WEB["Showcase Web (website/)<br/>Replika Interaktif + Info Alat"]
        REL["GitHub Releases<br/>nop4al/Florapulse"]
    end

    APP <-->|"Publish & Subscribe QoS 1/0"| MQTT
    MQTT <-->|"Kontrol & Status JSON"| ESP
    ESP -->|"Sinyal Relay"| RELAY
    DEMO -.->|"Simulasi Lokal Tanpa Broker"| APP
    WEB -->|"Fetch Rilis & Unduh APK"| REL
```

---

## Ekosistem Proyek

| Komponen | Direktori | Stack Utama | Peran |
| :--- | :--- | :--- | :--- |
| **Aplikasi Mobile** | `lib/`, `android/`, `assets/` | Flutter, Dart `^3.13.5`, `mqtt_client`, `shared_preferences` | Kendali pompa utama, manajemen 3 jalur valve, timer siram, mode demo lokal, dan manajemen koneksi MQTT |
| **Firmware ESP32** | `firmware/florapulse_esp32/` | Arduino C++, `WiFi`, `PubSubClient`, `Preferences` (NVS) | Eksekusi relay pompa & valve, manajemen kepemilikan tunggal berbasis NVS, serta publikasi status real-time |
| **Website Showcase** | `website/` | Next.js `16.5.1`, TypeScript, Tailwind CSS v4, Framer Motion | Halaman presentasi produk, replika UI interaktif aplikasi, panduan pemasangan, dan pengunduh APK otomatis dari GitHub Releases |

---

## Kapabilitas Utama

### Kontrol Penyiraman Terpusat & Per Jalur
* **Siram Semua (Pompa Utama):** Menyalakan atau mematikan pompa air utama sekaligus memantau status operasi secara real-time.
* **Kontrol 3 Jalur Tanaman (Valve 1-3):** Membuka dan menutup aliran air ke tiga zona/jalur tanaman secara terpisah sesuai kebutuhan.
* **Timer Siram Fleksibel:** Pilihan durasi otomatis (`15 detik`, `30 detik`, `45 detik`, atau `Tanpa batas`) dengan hitung mundur langsung di layar.

### Keamanan Single-Owner & Auto-Reset
* **Kunci Pemilik Tunggal (`FP-APP-xxxxxxxx`):** ESP32 menyimpan ID aplikasi pemilik ke memori non-volatil (`Preferences` / NVS). Perintah dari ID aplikasi lain ditolak dengan respons `paired_to_other`.
* **Auto-Reset Inaktivitas 3 Jam:** Kontroler otomatis melepaskan status pairing apabila tidak menerima aktivitas perintah maupun heartbeat dari pemilik selama 3 jam (`OWNER_INACTIVITY_TIMEOUT_MS`), sehingga alat dapat diklaim ulang tanpa macet kepemilikan.
* **Reset Manual & Serial:** Tersedia tombol fisik `BOOT` (`GPIO 0`, tahan 3 detik) maupun perintah Serial Monitor `RESET_PAIR` untuk melepas pairing kapan saja.

### Mode Demo Lokal vs. Alat Asli
* **Mode Demo Tanpa Alat (`FP-DEMO-01`):** Pengguna atau penguji dapat menekan **Coba Mode Demo (Tanpa Alat)** langsung dari layar **Pengaturan** untuk menjalankan simulasi penuh (*Kotak Kebun Demo*) 100% secara lokal tanpa memerlukan broker MQTT maupun perangkat ESP32.
* **Pemisahan ID Perangkat:** ID demo `FP-DEMO-01` terisolasi sepenuhnya dari ID perangkat keras lapangan (default firmware `FP-Desa-01` / *Kotak Kebun Utama*) agar data uji coba tidak bercampur dengan operasi kebun sebenarnya.
* **Onboarding Bersih:** Instalasi baru dimulai dalam kondisi kosong tanpa perangkat terpasang hingga pengguna memasangkan alat fisik atau memilih Mode Demo.

---

## Rekayasa Performa Mobile

Optimasi dilakukan baik pada mode **debug** maupun **release** untuk menjaga animasi tetap halus dan penggunaan memori tetap rendah di perangkat Android spesifikasi standar:

| Area | Optimasi yang Diterapkan | Lokasi Referensi |
| :--- | :--- | :--- |
| **Navigasi & Ticker** | `IndexedStack` dipadukan dengan `TickerMode` agar animasi tab non-aktif berhenti otomatis | `lib/screens/home_screen.dart` |
| **Isolasi Rebuild & Timer** | `ListenableBuilder` dan `ValueNotifier<int>` (`ValueListenableBuilder<int>`) mengisolasi hitung mundur 1 detik tanpa me-rebuild seluruh layar | `lib/screens/home_screen.dart` |
| **Layer GPU & Repaint** | `RepaintBoundary` pada header, bottom navigation, kartu perangkat, logo, dan indikator splash; `_PowerButton` memakai `Transform.scale` dan warna alpha langsung tanpa `Opacity` (`saveLayer`) | `lib/screens/home_screen.dart`, `lib/screens/splash_screen.dart`, `lib/widgets/common.dart` |
| **Respons Sentuhan & Shadow** | `InkRipple.splashFactory` di `buildAppTheme()`, shadow kartu satu lapis (`AppShadows.card`), dan `_bigShadow` satu lapis untuk mengurangi beban *first-tap* dan komposisi | `lib/theme/app_theme.dart`, `lib/screens/home_screen.dart` |
| **Aset & Memori Gambar** | Batas global `imageCache` (`100` item / `30 MB`), dekode splash via `ResizeImage` (`88dp`), `cacheWidth` pada `FloraLogo`, serta font lokal `Plus Jakarta Sans` & `Inter` | `lib/main.dart`, `lib/screens/splash_screen.dart`, `lib/widgets/common.dart` |
| **Penyimpanan & Diff MQTT** | Penyimpanan `_kLastEspResponse` di-throttle setiap 5 menit dan pembaruan status MQTT difilter lewat `_hasDeviceChanged` agar hanya memicu update UI saat state berubah | `lib/services/mqtt_service.dart` |
| **Build & Packaging Android** | `isMinifyEnabled = true`, `isShrinkResources = true`, `useLegacyPackaging = true`, serta konfigurasi Gradle (`daemon`, `parallel`, `caching`, `configureondemand`) | `android/app/build.gradle.kts`, `android/gradle.properties` |

---

## Protokol Komunikasi MQTT

Aplikasi dan ESP32 berkomunikasi lewat `broker.avisha.id` (TCP `1883`) dengan prefix namespace akun (`FloraPulse001` secara default, memenuhi aturan broker `username/#`). Kredensial broker dapat disesuaikan kapan saja melalui menu **Advance Setting (MQTT)** pada tab **Pengaturan**.

### Daftar Topik (`FloraPulse001/florapulse/...`)

| Arah | Topik | Payload | Keterangan |
| :--- | :--- | :--- | :--- |
| App -> ESP32 | `FloraPulse001/florapulse/discover` | `{"action":"ping","appId":"..."}` | Pencarian perangkat aktif di jaringan |
| App -> ESP32 | `FloraPulse001/florapulse/device/<ID>/pair` | `{"action":"pair" \| "unpair","appId":"..."}` | Klaim atau lepas kepemilikan alat |
| App -> ESP32 | `FloraPulse001/florapulse/pompa/kontrol` | `"ON"` / `"OFF"` | Kontrol pompa air utama |
| App -> ESP32 | `FloraPulse001/florapulse/device/<ID>/valve/<1..3>/kontrol` | `"ON"` / `"OFF"` | Kontrol valve jalur 1, 2, atau 3 |
| ESP32 -> App | `FloraPulse001/florapulse/device/<ID>/status` | JSON Status (di bawah) | Laporan state relay, pemilik, dan sinyal |

### Contoh Payload Status JSON (`.../status`)

```json
{
  "deviceId": "FP-Desa-01",
  "name": "Kotak Kebun Utama",
  "paired": true,
  "ownerAppId": "FP-APP-xxxxxxxx",
  "pump": true,
  "valves": [true, false, false],
  "rssi": -58,
  "online": true
}
```

---

## Firmware ESP32 & Pemetaan Pin

Source code kontroler berada di [firmware/florapulse_esp32/florapulse_esp32.ino](firmware/florapulse_esp32/florapulse_esp32.ino) dengan `MQTT_MAX_PACKET_SIZE 1024` dan logika relay aktif-rendah (`RELAY_ACTIVE_LOW = true`).

### Pemetaan Pin GPIO

| Fungsi | Pin ESP32 | Tipe / Keterangan |
| :--- | :--- | :--- |
| **Valve 1 (Jalur 1)** | `GPIO 13` | Output Relay Active Low |
| **Valve 2 (Jalur 2)** | `GPIO 27` | Output Relay Active Low |
| **Valve 3 (Jalur 3)** | `GPIO 26` | Output Relay Active Low |
| **Pompa Utama** | `GPIO 25` | Output Relay Active Low |
| **LED Status** | `GPIO 2` | Indikator WiFi, MQTT, dan status pairing |
| **Tombol Reset Pair** | `GPIO 0` (`BOOT`) | Tekan & tahan 3 detik untuk menghapus pemilik dari NVS |

### Konfigurasi Awal Sebelum Upload

Sesuaikan kredensial WiFi, password MQTT, dan identitas alat secara lokal pada bagian atas `florapulse_esp32.ino` (jangan pernah menyimpan password asli ke repositori publik):

```cpp
const char* WIFI_SSID   = "NAMA_WIFI_ANDA";
const char* WIFI_PASS   = "PASSWORD_WIFI_ANDA";

const char* MQTT_HOST   = "broker.avisha.id";
const int   MQTT_PORT   = 1883;
const char* MQTT_USER   = "FloraPulse001";
const char* MQTT_PASS   = "PASSWORD_MQTT_ANDA";

const char* DEVICE_ID   = "FP-Desa-01";
const char* DEVICE_NAME = "Kotak Kebun Utama";
```

---

## Struktur Monorepo

```text
florapulse/
|-- android/                  # Konfigurasi build Android, Gradle, dan ProGuard
|-- assets/
|   |-- fonts/                # Bundled font PlusJakartaSans & Inter
|   `-- images/               # Logo dan aset visual aplikasi
|-- firmware/
|   `-- florapulse_esp32/     # Firmware Arduino ESP32 (MQTT + NVS Single-Owner)
|-- lib/
|   |-- models/               # Model data perangkat, valve, dan notifikasi
|   |-- screens/              # Splash, Beranda, Jalur Tanaman, Notifikasi, Pengaturan
|   |-- services/             # MqttService & MqttClientFactory (abstraksi koneksi)
|   |-- theme/                # Palet warna, tipografi, dan AppShadows
|   `-- widgets/              # Komponen UI reusable (FloraLogo, status card, dll.)
|-- test/
|   |-- layout_test.dart          # Verifikasi layout layar dan navigasi
|   |-- manual_watering_test.dart # Pengujian alur siram manual & mode demo
|   `-- widget_test.dart          # Pengujian widget inti dan service state
`-- website/                  # Showcase Next.js 16 (App Router, Tailwind CSS v4)
```

---

## Pengembangan, Pengujian, & Deploy

### 1. Aplikasi Mobile (Flutter)

```bash
# Unduh seluruh dependensi Dart & Flutter
flutter pub get

# Analisis statis kode
flutter analyze

# Jalankan seluruh 19 unit & widget test
flutter test

# Build APK rilis Android (minified & resource-shrunk)
flutter build apk --release
```

Hasil build APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`. Untuk distribusi resmi melalui rilis terbaru, lihat halaman [GitHub Releases](https://github.com/nop4al/Florapulse/releases/latest).

### 2. Firmware ESP32

1. Buka [firmware/florapulse_esp32/florapulse_esp32.ino](firmware/florapulse_esp32/florapulse_esp32.ino) di Arduino IDE dengan board **ESP32 Dev Module**.
2. Install library **PubSubClient** oleh Nick O'Leary melalui Library Manager.
3. Isi `WIFI_SSID`, `WIFI_PASS`, dan `MQTT_PASS` secara lokal, lalu upload ke papan ESP32.

### 3. Website Showcase (`website/`)

Website showcase di folder `website/` berdiri sebagai aplikasi Next.js terpisah dalam satu monorepo:

```bash
cd website
npm install
npm run dev
```

Untuk deployment ke **Vercel** langsung dari repositori ini, atur **Root Directory** ke `website` agar Vercel mem-build situs showcase secara terpisah dari proyek Flutter.
