import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:florapulse/models/plant_zone.dart';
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
    await tester.ensureVisible(find.text('Advance Setting (IP MQTT)'));
    await tester.pumpAndSettle();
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

  testWidgets('Ganti nama baris tanaman berjalan tanpa error', (WidgetTester tester) async {
    MqttService.instance.loadDummyDevice();
    await tester.pumpWidget(MaterialApp(home: HomeScreen(zones: HomeScreen.defaultZones)));
    await tester.pump();

    // Ketuk nama Baris 1 untuk ganti nama
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baris 1'));
    await tester.pumpAndSettle();

    expect(find.text('Ganti Nama Jalur'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Cabai Depan');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Cabai Depan'), findsOneWidget);
  });

  test('Data konfigurasi, durasi, dan jadwal tetap tersimpan setelah initStorage ulang', () async {
    SharedPreferences.setMockInitialValues({});
    final mqtt = MqttService.instance;
    await mqtt.initStorage();

    mqtt.updateMqttSettings(host: '192.168.1.99', port: 1885);
    mqtt.setupDevice('FP-Kebun-99');
    mqtt.setLevelDuration(1, 25);
    final customZones = [
      PlantZone(
        name: 'Rak Cabai',
        location: 'Timur',
        durationSec: 25,
        valveIndex: 1,
        alarms: [ZoneAlarm(id: 'x1', time: const TimeOfDay(hour: 8, minute: 15), level: 2)],
      ),
    ];
    await mqtt.saveZones(customZones);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Simulasikan state RAM kosong lalu muat ulang dari storage
    mqtt.isConfigured = false;
    mqtt.configuredDeviceId = '';
    mqtt.mqttHost = MqttService.host;
    mqtt.mqttPort = 1883;
    mqtt.mqttUsername = MqttService.defaultUsername;
    mqtt.mqttPassword = MqttService.defaultPassword;
    mqtt.levelDurations[1] = 15;
    mqtt.savedZones = null;

    await mqtt.initStorage();

    expect(mqtt.isConfigured, isTrue);
    expect(mqtt.configuredDeviceId, 'FP-Kebun-99');
    expect(mqtt.mqttHost, '192.168.1.99');
    expect(mqtt.mqttPort, 1885);
    expect(mqtt.levelDurations[1], 25);
    expect(mqtt.savedZones, isNotNull);
    expect(mqtt.savedZones!.first.name, 'Rak Cabai');
    expect(mqtt.savedZones!.first.alarms.first.time, const TimeOfDay(hour: 8, minute: 15));
  });

  test('Alat yang terkunci ke perangkat lain memblokir perintah kontrol', () {
    final mqtt = MqttService.instance;
    mqtt.debugSetDevice(FloraDevice(
      id: 'FP-Desa-01',
      name: 'Kotak Kebun Utama',
      valves: 3,
      lastSeen: DateTime.now(),
      ownerId: 'FP-APP-PERANGKAT-LAIN',
    ));

    expect(mqtt.isOwnedByOther, isTrue);
    expect(mqtt.kirimPerintah(true), isFalse);
    expect(mqtt.kirimPerintahValve(1, true), isFalse);
  });

  test('Auto-disconnect jika ESP32 tidak merespons >= 3 jam dan bisa connect lagi', () {
    final mqtt = MqttService.instance;
    mqtt.setupDevice('FP-Desa-01');
    mqtt.lastEspResponseAt = DateTime.now().subtract(const Duration(hours: 3, minutes: 1));

    final disconnected = mqtt.checkEspInactivityTimeout();

    expect(disconnected, isTrue);
    expect(mqtt.isConfigured, isFalse);
    expect(mqtt.configuredDeviceId, isEmpty);

    // Bisa disambungkan lagi
    mqtt.setupDevice('FP-Desa-01');
    expect(mqtt.isConfigured, isTrue);
    expect(mqtt.configuredDeviceId, 'FP-Desa-01');
  });

  test('Default broker Avisha dan seluruh topik berawalan username MQTT', () {
    final mqtt = MqttService.instance;
    mqtt.updateMqttSettings(
      host: MqttService.host,
      port: MqttService.defaultPort,
      username: MqttService.defaultUsername,
      password: MqttService.defaultPassword,
    );

    expect(mqtt.mqttHost, 'broker.avisha.id');
    expect(mqtt.mqttPort, 1883);
    expect(mqtt.mqttUsername, 'FloraPulse001');
    expect(mqtt.topic, 'FloraPulse001/florapulse/pompa/kontrol');
    expect(mqtt.discoverTopic, 'FloraPulse001/florapulse/discover');
    expect(mqtt.statusTopic, 'FloraPulse001/florapulse/device/+/status');
    expect(mqtt.pairTopic('FP-Desa-01'), 'FloraPulse001/florapulse/device/FP-Desa-01/pair');
    expect(
      mqtt.valveControlTopic('FP-Desa-01', 2),
      'FloraPulse001/florapulse/device/FP-Desa-01/valve/2/kontrol',
    );
  });

  test('Instalasi baru mulai dari setup kosong dan Mode Demo terpisah dari alat asli', () async {
    SharedPreferences.setMockInitialValues({});
    final mqtt = MqttService.instance;
    mqtt.resetSetup();
    mqtt.clearNotifications();

    await mqtt.initStorage();

    expect(mqtt.isConfigured, isFalse);
    expect(mqtt.configuredDeviceId, isEmpty);

    // Masuk ke Mode Demo memakai ID khusus FP-DEMO-01
    mqtt.loadDummyDevice();
    expect(mqtt.isConfigured, isTrue);
    expect(mqtt.isDummyMode, isTrue);
    expect(mqtt.configuredDeviceId, MqttService.demoDeviceId);
    expect(mqtt.configuredDeviceId, isNot('FP-Desa-01'));
    expect(mqtt.notifications, isNotEmpty);

    // Menyambung ke ID alat asli menonaktifkan mode dummy
    mqtt.setupDevice('FP-Desa-01');
    expect(mqtt.configuredDeviceId, 'FP-Desa-01');
    expect(mqtt.isDummyMode, isFalse);
  });
}
