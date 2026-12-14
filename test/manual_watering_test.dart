import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:florapulse/screens/home_screen.dart';
import 'package:florapulse/services/mqtt_service.dart';
import 'package:florapulse/theme/app_theme.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('assets/fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

FloraDevice _dummyDevice() => FloraDevice(
      id: 'FP-Desa-01',
      name: 'Kotak Kebun Utama',
      valves: 3,
      battery: 98,
      batteryVolt: 12.6,
      tankPercent: 80,
      pumpOn: false,
      lastSeen: DateTime.now(),
    );

void main() {
  setUpAll(() async {
    MqttService.disableNetwork = true;
    await _loadFont('PlusJakartaSans', ['PlusJakartaSans-SemiBold.ttf', 'PlusJakartaSans-Bold.ttf']);
    await _loadFont('Inter', ['Inter-Regular.ttf', 'Inter-SemiBold.ttf']);
  });

  setUp(() {
    MqttService.disableNetwork = true;
    MqttService.instance.setManualTimerSeconds(0);
    MqttService.instance.loadDummyDevice();
    MqttService.instance.debugSetDevice(_dummyDevice());
  });

  testWidgets('Tekan tombol daya utama untuk On/Off kran manual',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(zones: HomeScreen.defaultZones),
      ),
    );
    await tester.pump();

    // Pastikan kran mula-mula tertutup
    expect(find.text('Kran Tertutup'), findsOneWidget);
    expect(find.text('Siram Semua Tanaman'), findsOneWidget);
    expect(find.text('Ketuk tombol daya untuk menyiram semua tanaman'), findsOneWidget);

    // 1. Ketuk tombol daya bulat besar -> kran MULAI menyiram
    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Status berubah menjadi Kran Terbuka
    expect(find.text('Kran Terbuka'), findsOneWidget);
    expect(find.textContaining('Menyiram terus'), findsOneWidget);

    // 2. Ketuk lagi tombol daya -> kran BERHENTI menyiram
    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Status kembali ke Kran Tertutup
    expect(find.text('Kran Tertutup'), findsOneWidget);
  });

  testWidgets('Tombol Siram baris di samping dropdown dan pengaturan intensitas level tanpa detik',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final zones = HomeScreen.defaultZones;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(zones: zones),
      ),
    );
    await tester.pump();

    // 1. Pastikan tombol Siram ada di samping dropdown pada tiap baris
    expect(find.text('Siram'), findsWidgets);
    expect(find.text('Baris 1'), findsOneWidget);
    expect(find.text('Baris 2'), findsOneWidget);

    // 2. Ketuk tombol Siram pada Baris 1
    await tester.tap(find.widgetWithText(FilledButton, 'Siram').first);
    await tester.pump();

    // Tombol berubah menjadi Matikan
    expect(find.text('Matikan'), findsOneWidget);
    expect(zones.first.isWatering, isTrue);

    // 3. Ketuk lagi tombol Matikan
    await tester.tap(find.widgetWithText(FilledButton, 'Matikan').first);
    await tester.pump();

    expect(find.text('Matikan'), findsNothing);
    expect(zones.first.isWatering, isFalse);

    // 4. Periksa level pada dropdown alarm (tidak ada teks detik)
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.textContaining('dtk'), findsNothing);
    expect(find.textContaining('15s'), findsNothing);

    // Tambah level alarm menggunakan tombol (+)
    final addIcon = find.byIcon(Icons.add_circle_outline).first;
    await tester.ensureVisible(addIcon);
    await tester.tap(addIcon);
    await tester.pump();

    expect(find.text('Level 2'), findsWidgets);
  });

  testWidgets('Timer Siram Semua Tanaman: preset 15 detik auto-stop dan atur custom',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(zones: HomeScreen.defaultZones),
      ),
    );
    await tester.pump();

    // Pilih preset 15 detik
    expect(find.text('Tanpa Batas'), findsOneWidget);
    expect(find.text('15 detik'), findsOneWidget);
    expect(find.text('30 detik'), findsOneWidget);
    expect(find.text('45 detik'), findsOneWidget);

    await tester.tap(find.text('15 detik'));
    await tester.pump();
    expect(MqttService.instance.manualTimerSeconds, 15);

    // Nyalakan tombol daya utama
    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Kran Terbuka'), findsOneWidget);
    expect(find.textContaining('Sisa waktu'), findsOneWidget);

    // Majukan waktu 15 detik -> otomatis mati
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Kran Tertutup'), findsOneWidget);

    // Uji timer custom 20 detik
    await tester.tap(find.text('Atur...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '20');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(MqttService.instance.manualTimerSeconds, 20);
    expect(find.text('20 detik ✎'), findsOneWidget);

    // Kembali ke Tanpa Batas
    await tester.tap(find.text('Tanpa Batas'));
    await tester.pump();
    expect(MqttService.instance.manualTimerSeconds, 0);
  });
}
