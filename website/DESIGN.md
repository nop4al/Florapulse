# FloraPulse Web Design Direction (App-Matched Brand)

## Arah Visual
- Mengikuti tampilan aplikasi mobile **FloraPulse** (`lib/theme/app_theme.dart`, `splash_screen.dart`, `home_screen.dart`, `common.dart`).
- Bahasa tetap bahasa Indonesia sehari-hari yang mudah dipahami masyarakat umum tanpa istilah teknis rumit dan tanpa menyorot kelompok tertentu secara eksplisit.

## Palet, Gradasi, dan Bayangan (Token `:root` di `src/styles/tokens.css`)
- Latar Splash & Hero: `--gradient-hero` (`#F1FDEE` -> `#F6F8F5` -> `#EBF7E8`).
- Latar Beranda: `#F6F8F5`, permukaan kartu: `#FCFDFB`, wadah lembut: `#EBF7E8` dan `#E5F1E3`.
- Warna Utama & Gradasi Tombol/Penutup: `--gradient-forest` (`#154212` ke `#2D5A27`).
- Aksen Hijau Mint: `--gradient-mint` (`#BDECB7` ke `#BCF0AE`) untuk status normal, kotak ikon, cincin denyut tombol siram, serta tombol utama pada bagian hijau gelap.
- Semantik Peringatan: `#B3261E` di atas `#FFDAD6` untuk status terputus atau tombol `Matikan` pada kran baris.
- Bayangan lembut hijau: `--shadow-card` (`0 4px 10px rgba(45, 90, 39, 0.08)`).

## Tipografi & Radius Aplikasi
- Judul & Label Kontrol: `Plus Jakarta Sans` (600, 700) lokal dari bundel Flutter.
- Teks Isi: `Inter` (400, 600) lokal dari bundel Flutter.
- Radius: `999px` untuk tombol utama dan chip timer (`PrimaryButton`, `_TimerChip`), `16px` untuk kartu (`_ManualWatering`, `_ZoneItemCard`), `20px` untuk bingkai layar aplikasi, `10px` untuk tombol siram per baris dan kotak ikon `SectionHeader`.

## Alasan Satu Baris (Antislop R-31)
- Menyamakan warna, gradasi, font lokal, dan komponen kartu dengan aplikasi Flutter: Pengunjung langsung mengenali wujud asli FloraPulse di website sebelum memasang APK di ponselnya.
- Mempertahankan bahasa non-teknis: Masyarakat umum bisa langsung mengerti tujuan, tombol siram, jadwal 3 baris, dan kondisi alat tanpa istilah teknis.
