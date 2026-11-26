import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:florapulse/screens/home_screen.dart';
import 'package:florapulse/screens/splash_screen.dart';
import 'package:florapulse/services/mqtt_service.dart';

void main() {
  setUpAll(() {
    MqttService.disableNetwork = true;
  });

  testWidgets('App dibuka dengan layar loading', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen(connectServer: false)));
    await tester.pump();

    expect(find.text('FloraPulse'), findsOneWidget);
    expect(find.text('Memuat gambar kebun...'), findsOneWidget);

    // Lepas splash dan habiskan timer minimal tampilnya.
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('Navbar hanya memiliki 2 tombol (Beranda & Pengaturan) dan alur setup',
      (WidgetTester tester) async {
    MqttService.instance.resetSetup();
    await tester.pumpWidget(MaterialApp(home: HomeScreen(zones: HomeScreen.defaultZones)));
    await tester.pump();

    // Pastikan hanya ada 2 item di navbar
    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Pengaturan'), findsWidgets);
    expect(find.text('Jadwal'), findsNothing);
    expect(find.text('Rak Kebun'), findsNothing);

    // Ketuk tab Pengaturan -> Harus tampil halaman setup awal
    await tester.tap(find.text('Pengaturan').last);
    await tester.pump();

    expect(find.text('Setup Alat Baru'), findsOneWidget);
    expect(find.text('Sambungkan'), findsOneWidget);
    expect(find.text('Advance Setting (IP MQTT)'), findsOneWidget);

    // Isi ID Alat dan sambungkan
    await tester.enterText(find.byType(TextField).first, 'FP-Desa-01');
    await tester.tap(find.text('Sambungkan'));
    await tester.pump();

    // Pengaturan otomatis berubah ke mode sudah disetup
    expect(find.text('Durasi Tiap Level Siram'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);

    // Kembali ke Beranda: Section 2 menampilkan baris tanaman dengan dropdown alarm
    await tester.tap(find.text('Beranda').last);
    await tester.pump();

    expect(find.text('Jalur Tanaman Kebun'), findsOneWidget);
    expect(find.text('Baris 1'), findsOneWidget);
    expect(find.text('JADWAL ALARM ON/OFF'), findsOneWidget);
    expect(find.text('Siram'), findsWidgets);
  });

  testWidgets('Buka dan tutup layar notifikasi tidak menyebabkan framework locked exception',
      (WidgetTester tester) async {
    MqttService.instance.loadDummyDevice();
    await tester.pumpWidget(MaterialApp(home: HomeScreen(zones: HomeScreen.defaultZones)));
    await tester.pump();

    // Buka layar Notifikasi lewat ikon lonceng
    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);

    // Tekan tombol kembali (back) untuk unmount NotificationsScreen
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Pastikan kembali ke Beranda tanpa exception
    expect(find.text('Jalur Tanaman Kebun'), findsOneWidget);
  });

  testWidgets('Advance Setting MQTT dapat diakses dan diubah sebelum menghubungkan alat',
      (WidgetTester tester) async {
    MqttService.instance.resetSetup();
    await tester.pumpWidget(MaterialApp(home: HomeScreen(zones: HomeScreen.defaultZones)));
    await tester.pump();

    // Di Beranda, hanya tampil tombol sambungkan
    expect(find.text('Alat Kebun Belum Tersambung'), findsOneWidget);
    expect(find.text('Sambungkan Alat Sekarang'), findsOneWidget);

    // Ketuk tab Pengaturan
    await tester.tap(find.text('Pengaturan').last);
    await tester.pumpAndSettle();

    // Advance Setting hanya ada di Pengaturan
    expect(find.text('Advance Setting (IP MQTT)'), findsOneWidget);

    // Buka dialog Advance Setting dari Pengaturan
    await tester.tap(find.text('Advance Setting (IP MQTT)'));
    await tester.pumpAndSettle();

    expect(find.text('Advance Setting (MQTT)'), findsOneWidget);

    // Ubah IP host dan port (textFields: 0 adalah ID Alat, 1 adalah Host, 2 adalah Port)
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(1), '192.168.1.50');
    await tester.enterText(textFields.at(2), '1884');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(MqttService.instance.mqttHost, '192.168.1.50');
    expect(MqttService.instance.mqttPort, 1884);
  });
}
