// Cek tidak ada teks/kotak yang tumpah (overflow) di HP layar kecil,
// karena ukuran huruf sengaja dibuat besar untuk pengguna desa.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:florapulse/screens/connect_device_screen.dart';
import 'package:florapulse/screens/home_screen.dart';
import 'package:florapulse/screens/notifications_screen.dart';
import 'package:florapulse/screens/plant_zones_screen.dart';
import 'package:florapulse/screens/test_finish_screen.dart';
import 'package:florapulse/screens/welcome_screen.dart';
import 'package:florapulse/services/mqtt_service.dart';
import 'package:florapulse/theme/app_theme.dart';

/// Pakai font asli supaya lebar teks sama dengan di HP.
Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('assets/fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

FloraDevice _device() => FloraDevice(
      id: 'FP-Desa-01',
      name: 'Kotak Kebun Utama',
      valves: 3,
      battery: 98,
      batteryVolt: 12.6,
      tankPercent: 75,
      tankLiters: 3,
      tankCapacity: 4,
      flow: 1.5,
      rssi: -58,
      lastSeen: DateTime.now(),
    );

List<PlantZone> _zones() => [
      PlantZone(name: 'Baris Pertama (Kran 1)', location: 'Bedengan Depan', durationSec: 30),
      PlantZone(name: 'Baris Kedua (Kran 2)', location: 'Rak Bibit & Semai', durationSec: 60),
      PlantZone(name: 'Baris Ketiga (Kran 3)', location: 'Hortikultura & Buah', durationSec: 45),
    ];

void main() {
  setUpAll(() async {
    MqttService.disableNetwork = true;
    await _loadFont('PlusJakartaSans', ['PlusJakartaSans-SemiBold.ttf', 'PlusJakartaSans-Bold.ttf']);
    await _loadFont('Inter', ['Inter-Regular.ttf', 'Inter-SemiBold.ttf']);
  });

  final screens = <String, Widget Function()>{
    'Sambutan': () => const WelcomeScreen(),
    'Hubungkan Alat': () => const ConnectDeviceScreen(),
    'Atur Jalur': () => const PlantZonesScreen(),
    'Uji Coba': () => TestFinishScreen(zones: _zones()),
    'Beranda': () => HomeScreen(zones: _zones()),
    'Notifikasi': () => const NotificationsScreen(),
  };

  for (final width in [320.0, 360.0]) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} muat di lebar ${width.toInt()}px', (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: entry.value()));
        // Isi data alat seperti saat ESP32 online (layar Hubungkan Alat
        // mengosongkan daftar saat mulai mencari, jadi diisi sesudahnya).
        MqttService.instance.debugSetDevice(_device());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Overflow dilaporkan sebagai error oleh framework dan membuat test gagal.
      });
    }
  }
}
