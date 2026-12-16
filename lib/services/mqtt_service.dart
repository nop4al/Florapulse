import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_zone.dart';
import 'mqtt_client_factory.dart';

/// Data kotak alat FloraPulse, diisi dari pesan status yang dikirim alat.
///
/// Format pesan di topik `FloraPulse001/florapulse/device/<id>/status` (JSON):
/// `{"id":"FP-Desa-01","name":"Kotak Kebun Utama","online":true,
///   "valves":6,"battery":98,"rssi":-58,"pump":false,"owner":"FP-APP-1234"}`
/// `battery` boleh `null` kalau alat tidak punya sensor baterai.
/// Field opsional (kirim kalau sensornya ada): `battery_v` (volt aki),
/// `tank` (isi tangki %), `tank_l` & `tank_cap_l` (liter), `flow` (L/menit).
class FloraDevice {
  FloraDevice({
    required this.id,
    required this.name,
    required this.valves,
    required this.lastSeen,
    this.battery,
    this.rssi,
    this.pumpOn = false,
    this.ownerId,
    this.batteryVolt,
    this.tankPercent,
    this.tankLiters,
    this.tankCapacity,
    this.flow,
  });

  final String id;
  final String name;
  final int valves;
  final int? battery;
  final int? rssi;
  final bool pumpOn;
  final String? ownerId;
  final DateTime lastSeen;
  final double? batteryVolt;
  final int? tankPercent;
  final double? tankLiters;
  final double? tankCapacity;
  final double? flow;

  static FloraDevice? fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final rawOwner = j['owner'];
    return FloraDevice(
      id: id,
      name: (j['name'] as String?) ?? id,
      valves: (j['valves'] as num?)?.toInt() ?? 1,
      battery: (j['battery'] as num?)?.toInt(),
      rssi: (j['rssi'] as num?)?.toInt(),
      pumpOn: j['pump'] == true,
      ownerId: rawOwner is String && rawOwner.isNotEmpty ? rawOwner : null,
      lastSeen: DateTime.now(),
      batteryVolt: (j['battery_v'] as num?)?.toDouble(),
      tankPercent: (j['tank'] as num?)?.toInt(),
      tankLiters: (j['tank_l'] as num?)?.toDouble(),
      tankCapacity: (j['tank_cap_l'] as num?)?.toDouble(),
      flow: (j['flow'] as num?)?.toDouble(),
    );
  }

  bool get isFresh =>
      MqttService.instance.isDummyMode ||
      DateTime.now().difference(lastSeen) < MqttService.deviceTtl;

  String get signalLabel {
    final r = rssi;
    if (r == null) return 'Sinyal WiFi tidak diketahui';
    final kualitas = r >= -60
        ? 'Sangat Kuat'
        : r >= -70
            ? 'Kuat'
            : r >= -80
                ? 'Sedang'
                : 'Lemah';
    return 'Sinyal WiFi $kualitas ($r dBm)';
  }

  String get batteryCondition {
    final b = battery;
    if (b == null) return '-';
    return b >= 60
        ? 'Sehat'
        : b >= 30
            ? 'Cukup'
            : 'Lemah';
  }

  String get batteryLabel {
    final b = battery;
    if (b == null) return 'Tanpa sensor baterai';
    final kondisi = b >= 60
        ? 'Sehat'
        : b >= 30
            ? 'Cukup'
            : 'Lemah';
    return '$b% ($kondisi)';
  }
}

enum NotifKind { success, info, warning, danger }

/// Notifikasi di dalam app. Dibuat dari kejadian asli: status alat,
/// perubahan kran, baterai/tangki rendah, dan koneksi server.
class AppNotification {
  AppNotification({required this.kind, required this.title, required this.body})
      : time = DateTime.now();

  final NotifKind kind;
  final String title;
  final String body;
  final DateTime time;
  bool read = false;
}

enum ScanState { idle, connecting, scanning, done, serverError }

/// Koneksi MQTT ke broker: cari alat, kontrol pompa/kran.
class MqttService extends ChangeNotifier {
  MqttService._();
  static final MqttService instance = MqttService._();

  static const String host = 'broker.avisha.id';
  static const int defaultPort = 1883;
  static const String defaultUsername = 'FloraPulse001';
  static const String defaultPassword = 'EFlQ0FQg85kmAG';
  static const String demoDeviceId = 'FP-DEMO-01';
  static const Duration scanTimeout = Duration(seconds: 15);

  /// Alat dianggap hilang kalau tidak kirim status selama ini.
  static const Duration deviceTtl = Duration(seconds: 45);

  /// Batas waktu tanpa respon ESP32 sebelum perangkat diputus otomatis (default: 3 jam).
  static const Duration espInactivityTimeout = Duration(hours: 3);
  static const Duration _heartbeatInterval = Duration(seconds: 60);

  /// Flag mode dummy / simulasi perangkat untuk demo tanpa hardware.
  bool isDummyMode = false;

  /// Mode non-jaringan khusus untuk unit test.
  static bool disableNetwork = false;

  MqttClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _updatesSub;
  Timer? _scanTimer;
  Timer? _pruneTimer;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  int _reconnectAttempts = 0;

  /// Waktu terakhir ESP32 yang terpasang benar-benar mengirim status lewat MQTT.
  DateTime? lastEspResponseAt;
  DateTime? _lastPersistedEspAt;
  static const Duration _espPersistThrottle = Duration(minutes: 5);

  bool isConnected = false;
  bool isConnecting = false;
  bool isPompaOn = false;

  /// Status apakah user sudah memasukkan ID alat dan menghubungkannya di tab Pengaturan
  bool isConfigured = false;
  String configuredDeviceId = '';

  /// ID unik aplikasi ini untuk mengunci ESP32 agar hanya dikontrol 1 perangkat.
  String appClientId = _generateClientId();

  /// Setting IP / Host, Port, dan Akun MQTT (bisa diatur via Advance Setting)
  String mqttHost = host;
  int mqttPort = defaultPort;
  String mqttUsername = defaultUsername;
  String mqttPassword = defaultPassword;

  String get topicPrefix => mqttUsername.trim().isNotEmpty
      ? '${mqttUsername.trim()}/florapulse'
      : 'florapulse';
  String get topic => '$topicPrefix/pompa/kontrol';
  String get discoverTopic => '$topicPrefix/discover';
  String get statusTopic => '$topicPrefix/device/+/status';
  String pairTopic(String deviceId) => '$topicPrefix/device/$deviceId/pair';
  String valveControlTopic(String deviceId, int valveIndex) =>
      '$topicPrefix/device/$deviceId/valve/$valveIndex/kontrol';

  bool get isBrokerConnected => _isBrokerConnected;

  /// Durasi (detik) per level intensitas alarm (Level 1 sampai 3)
  final Map<int, int> levelDurations = {
    1: 15,
    2: 30,
    3: 45,
  };

  /// Durasi timer Siram Semua Tanaman (detik). 0 = tidak terbatas.
  int manualTimerSeconds = 0;

  /// Daftar zona/baris yang tersimpan di penyimpanan lokal perangkat.
  List<PlantZone>? savedZones;
  SharedPreferences? _prefs;

  bool get isOwnedByOther {
    final owner = selected?.ownerId;
    return owner != null && owner.isNotEmpty && owner != appClientId;
  }

  static String _generateClientId() {
    final r = Random();
    final hex = List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join();
    return 'FP-APP-$hex';
  }

  static const _kClientId = 'fp_app_client_id';
  static const _kConfigured = 'fp_is_configured';
  static const _kDeviceId = 'fp_device_id';
  static const _kMqttHost = 'fp_mqtt_host';
  static const _kMqttPort = 'fp_mqtt_port';
  static const _kMqttUsername = 'fp_mqtt_username';
  static const _kMqttPassword = 'fp_mqtt_password';
  static const _kDurations = 'fp_level_durations';
  static const _kZones = 'fp_zones';
  static const _kManualTimer = 'fp_manual_timer_sec';
  static const _kLastEspResponse = 'fp_last_esp_response_ms';

  /// Muat ulang seluruh data tersimpan saat app dibuka.
  Future<void> initStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      final storedClientId = prefs.getString(_kClientId);
      if (storedClientId != null && storedClientId.isNotEmpty) {
        appClientId = storedClientId;
      } else {
        await prefs.setString(_kClientId, appClientId);
      }

      mqttHost = prefs.getString(_kMqttHost) ?? host;
      mqttPort = prefs.getInt(_kMqttPort) ?? defaultPort;
      mqttUsername = prefs.getString(_kMqttUsername) ?? defaultUsername;
      mqttPassword = prefs.getString(_kMqttPassword) ?? defaultPassword;
      manualTimerSeconds = prefs.getInt(_kManualTimer) ?? 0;

      final durRaw = prefs.getString(_kDurations);
      if (durRaw != null) {
        final decoded = jsonDecode(durRaw);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            final lvl = int.tryParse(entry.key);
            final sec = (entry.value as num?)?.toInt();
            if (lvl != null && sec != null && sec >= 1) {
              levelDurations[lvl] = sec;
            }
          }
        }
      }

      final zonesRaw = prefs.getString(_kZones);
      if (zonesRaw != null) {
        final decoded = jsonDecode(zonesRaw);
        if (decoded is List) {
          final parsed = <PlantZone>[];
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              parsed.add(PlantZone.fromJson(item));
            }
          }
          if (parsed.isNotEmpty) savedZones = parsed;
        }
      }

      final savedConfigured = prefs.getBool(_kConfigured) ?? false;
      final savedDeviceId = prefs.getString(_kDeviceId) ?? '';
      final savedLastEspMs = prefs.getInt(_kLastEspResponse);
      lastEspResponseAt =
          savedLastEspMs != null ? DateTime.fromMillisecondsSinceEpoch(savedLastEspMs) : null;

      // Jika ESP32 pernah terhubung secara riil lalu tidak merespons > espInactivityTimeout,
      // putuskan otomatis agar user bisa menyambungkan ulang.
      final timedOut = lastEspResponseAt != null &&
          DateTime.now().difference(lastEspResponseAt!) >= espInactivityTimeout;

      if (savedConfigured && savedDeviceId.isNotEmpty && !timedOut) {
        isConfigured = true;
        configuredDeviceId = savedDeviceId;
        selectedId = savedDeviceId;
        isDummyMode = savedDeviceId == demoDeviceId;
        isConnected = true;
        _devices[savedDeviceId] = _buildDemoDevice(savedDeviceId);
        if (isDummyMode) _seedDemoNotificationsIfEmpty();
      } else if (savedConfigured && timedOut) {
        isConfigured = false;
        configuredDeviceId = '';
        selectedId = null;
        lastEspResponseAt = null;
        await prefs.setBool(_kConfigured, false);
        await prefs.setString(_kDeviceId, '');
        await prefs.remove(_kLastEspResponse);
        _notify(
          NotifKind.warning,
          'Alat Diputus Otomatis',
          'Tidak ada respon dari $savedDeviceId selama ${espInactivityTimeout.inHours} jam. Silakan sambungkan ulang.',
        );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat penyimpanan lokal: $e');
    }
  }

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs != null) return _prefs;
    if (disableNetwork) return null;
    try {
      _prefs = await SharedPreferences.getInstance();
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistLastEspResponseThrottled(DateTime now) async {
    if (_lastPersistedEspAt != null &&
        now.difference(_lastPersistedEspAt!) < _espPersistThrottle) {
      return;
    }
    _lastPersistedEspAt = now;
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setInt(_kLastEspResponse, now.millisecondsSinceEpoch);
  }

  static bool _hasDeviceChanged(FloraDevice? prev, FloraDevice next) {
    if (prev == null) return true;
    return prev.name != next.name ||
        prev.valves != next.valves ||
        prev.battery != next.battery ||
        prev.rssi != next.rssi ||
        prev.pumpOn != next.pumpOn ||
        prev.ownerId != next.ownerId ||
        prev.batteryVolt != next.batteryVolt ||
        prev.tankPercent != next.tankPercent ||
        prev.tankLiters != next.tankLiters ||
        prev.tankCapacity != next.tankCapacity ||
        prev.flow != next.flow;
  }

  Future<void> _persistState() async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(_kClientId, appClientId);
    await prefs.setBool(_kConfigured, isConfigured);
    await prefs.setString(_kDeviceId, configuredDeviceId);
    await prefs.setString(_kMqttHost, mqttHost);
    await prefs.setInt(_kMqttPort, mqttPort);
    await prefs.setString(_kMqttUsername, mqttUsername);
    await prefs.setString(_kMqttPassword, mqttPassword);
    await prefs.setInt(_kManualTimer, manualTimerSeconds);
    if (lastEspResponseAt != null) {
      await prefs.setInt(_kLastEspResponse, lastEspResponseAt!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(_kLastEspResponse);
    }
    await prefs.setString(
      _kDurations,
      jsonEncode({for (final e in levelDurations.entries) '${e.key}': e.value}),
    );
  }

  /// Cek apakah ESP32 yang terpasang sudah tidak merespons melebihi batas waktu.
  /// Mengembalikan `true` jika perangkat diputus otomatis.
  bool checkEspInactivityTimeout({DateTime? now}) {
    if (!isConfigured || lastEspResponseAt == null) return false;
    final current = now ?? DateTime.now();
    if (current.difference(lastEspResponseAt!) >= espInactivityTimeout) {
      final prevId = configuredDeviceId;
      isConfigured = false;
      configuredDeviceId = '';
      selectedId = null;
      isPompaOn = false;
      lastEspResponseAt = null;
      _heartbeatTimer?.cancel();
      unawaited(_persistState());
      _notify(
        NotifKind.warning,
        'Alat Diputus Otomatis',
        'Tidak ada respon dari $prevId selama ${espInactivityTimeout.inHours} jam. Anda bisa menyambungkan ulang.',
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  void _startHeartbeatTimer() {
    if (disableNetwork || isDummyMode) return;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (isDummyMode || checkEspInactivityTimeout()) return;
      if (isConfigured && configuredDeviceId.isNotEmpty && !isOwnedByOther) {
        _sendPairRequest(configuredDeviceId, 'ping');
      }
    });
  }

  void setManualTimerSeconds(int seconds) {
    manualTimerSeconds = seconds < 0 ? 0 : seconds;
    unawaited(_persistState());
    notifyListeners();
  }

  /// Simpan perubahan daftar baris tanaman & jadwal alarm ke penyimpanan lokal.
  Future<void> saveZones(List<PlantZone> zones) async {
    savedZones = List<PlantZone>.from(zones);
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(_kZones, jsonEncode(zones.map((z) => z.toJson()).toList()));
  }

  bool get _isBrokerConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  void _sendPairRequest(String deviceId, String action) {
    if (_isBrokerConnected && !disableNetwork && deviceId.isNotEmpty) {
      _publish(
        pairTopic(deviceId),
        jsonEncode({'action': action, 'owner': appClientId}),
      );
    }
  }

  void setLevelDuration(int level, int seconds) {
    if (seconds < 1) seconds = 1;
    levelDurations[level] = seconds;
    unawaited(_persistState());
    notifyListeners();
  }

  void updateMqttSettings({
    required String host,
    required int port,
    String? username,
    String? password,
  }) {
    mqttHost = host.trim().isEmpty ? MqttService.host : host.trim();
    mqttPort = port > 0 ? port : defaultPort;
    if (username != null) mqttUsername = username.trim();
    if (password != null) mqttPassword = password;
    unawaited(_persistState());
    if (!disableNetwork) {
      _client?.disconnect();
      isConnected = false;
      connect();
    }
    notifyListeners();
  }

  void setupDevice(String deviceId) {
    final id = deviceId.trim().isEmpty ? 'FP-Desa-01' : deviceId.trim();
    final isDemo = id == demoDeviceId;
    isConfigured = true;
    configuredDeviceId = id;
    selectedId = id;
    isDummyMode = isDemo;
    isConnected = isDemo || _isBrokerConnected || disableNetwork;

    final dev = _buildDemoDevice(id);
    _devices[id] = dev;
    isPompaOn = false;
    if (!isDemo) {
      if (!_isBrokerConnected && !disableNetwork) {
        unawaited(connect());
      }
      _sendPairRequest(id, 'pair');
      _startHeartbeatTimer();
    }
    unawaited(_persistState());
    _notify(
      NotifKind.success,
      isDemo ? 'Mode Demo Aktif' : 'Alat Berhasil Dihubungkan',
      isDemo ? 'Kotak Kebun Demo ($id) siap dicoba.' : 'Alat $id siap dikontrol.',
    );
    notifyListeners();
  }

  void resetSetup() {
    final prevId = configuredDeviceId;
    final wasOwnedByOther = isOwnedByOther;
    if (prevId.isNotEmpty && !wasOwnedByOther && !isDummyMode) {
      _sendPairRequest(prevId, 'unpair');
    }
    if (prevId.isNotEmpty) {
      final prev = _devices[prevId];
      if (prev != null && !wasOwnedByOther) {
        _devices[prevId] = FloraDevice(
          id: prev.id,
          name: prev.name,
          valves: prev.valves,
          lastSeen: prev.lastSeen,
          battery: prev.battery,
          rssi: prev.rssi,
          pumpOn: false,
          ownerId: null,
          batteryVolt: prev.batteryVolt,
          tankPercent: prev.tankPercent,
          tankLiters: prev.tankLiters,
          tankCapacity: prev.tankCapacity,
          flow: 0.0,
        );
      }
    }
    isConfigured = false;
    configuredDeviceId = '';
    selectedId = null;
    isPompaOn = false;
    lastEspResponseAt = null;
    _heartbeatTimer?.cancel();
    unawaited(_persistState());
    _notify(NotifKind.info, 'Alat Diputus', 'Silakan sambungkan alat kembali di Pengaturan.');
    notifyListeners();
  }

  ScanState scanState = ScanState.idle;
  final Map<String, FloraDevice> _devices = {};
  String? selectedId;

  /// Notifikasi terbaru di depan. Hanya tersimpan selama app terbuka.
  final List<AppNotification> notifications = [];
  static const int _maxNotif = 50;
  final Set<String> _knownIds = {};
  final Set<String> _offlineIds = {};
  bool _hadDisconnect = false;

  int get unreadCount => notifications.where((n) => !n.read).length;

  void markAllRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void clearNotifications() {
    notifications.clear();
    notifyListeners();
  }

  void _notify(NotifKind kind, String title, String body) {
    notifications.insert(0, AppNotification(kind: kind, title: title, body: body));
    if (notifications.length > _maxNotif) notifications.removeLast();
  }

  /// Tambahkan notifikasi baru dari UI (mis. jadwal alarm atau kontrol baris) dan perbarui badge.
  void addNotification(NotifKind kind, String title, String body) {
    _notify(kind, title, body);
    notifyListeners();
  }

  void _markOffline(FloraDevice d, String body) {
    if (_offlineIds.add(d.id)) _notify(NotifKind.danger, '${d.name} offline', body);
  }

  /// Bandingkan status baru dengan status sebelumnya, catat yang penting.
  void _notifyChanges(FloraDevice? prev, FloraDevice d) {
    if (_offlineIds.remove(d.id)) {
      _notify(NotifKind.success, '${d.name} online kembali', '${d.id} mengirim status lagi.');
    } else if (_knownIds.add(d.id)) {
      _notify(NotifKind.success, 'Alat terhubung', '${d.name} (${d.id}) ditemukan dan mengirim status.');
    }
    if (prev != null && prev.pumpOn != d.pumpOn) {
      _notify(
        NotifKind.info,
        d.pumpOn ? 'Kran dibuka' : 'Kran ditutup',
        d.pumpOn ? '${d.name} melapor air mulai mengalir.' : '${d.name} melapor kran sudah tertutup.',
      );
    }
    final b = d.battery;
    final pb = prev?.battery;
    if (b != null && b < 30 && (pb == null || pb >= 30)) {
      _notify(NotifKind.warning, 'Baterai aki lemah', '${d.name}: sisa $b%. Segera isi atau ganti aki.');
    }
    final t = d.tankPercent;
    final pt = prev?.tankPercent;
    if (t != null && t < 30 && (pt == null || pt >= 30)) {
      _notify(NotifKind.warning, 'Air tangki hampir habis', '${d.name}: tangki tinggal $t%.');
    }
  }

  /// Waktu terakhir alat melapor pompa menyala (dilihat app, bukan tebakan).
  DateTime? lastWateredAt;

  List<FloraDevice> get devices =>
      _devices.values.where((d) => d.isFresh).toList()..sort((a, b) => a.id.compareTo(b.id));

  FloraDevice? get selected {
    final id = selectedId;
    return id == null ? null : _devices[id];
  }

  FloraDevice _buildDemoDevice(String deviceId) {
    final isDemo = deviceId == demoDeviceId;
    return FloraDevice(
      id: deviceId,
      name: isDemo
          ? 'Kotak Kebun Demo'
          : deviceId == 'FP-Desa-01'
              ? 'Kotak Kebun Utama'
              : 'Kotak Kebun ($deviceId)',
      valves: 3,
      battery: 94,
      batteryVolt: 12.6,
      tankPercent: 82,
      tankLiters: 4.1,
      tankCapacity: 5.0,
      flow: 0.0,
      rssi: -58,
      pumpOn: false,
      ownerId: appClientId,
      lastSeen: DateTime.now(),
    );
  }

  void _seedDemoNotificationsIfEmpty() {
    if (notifications.isNotEmpty) return;
    _notify(
      NotifKind.info,
      'Mode Demo Aktif',
      'Anda dapat langsung mencoba tombol siram, timer, dan jadwal baris.',
    );
    _notify(
      NotifKind.info,
      'Jadwal pagi selesai',
      'Baris 1 (Bedengan Depan) selesai disiram selama 15 detik.',
    );
    _notify(
      NotifKind.success,
      'Alat terhubung',
      'Kotak Kebun Demo ($demoDeviceId) siap menerima perintah simulasi.',
    );
  }

  /// Muat data satu alat demo untuk langsung masuk ke Beranda / Dashboard.
  void loadDummyDevice() {
    setupDevice(demoDeviceId);
    _seedDemoNotificationsIfEmpty();
    notifyListeners();
  }

  /// Khusus pengujian unit test / layout.
  void debugSetDevice(FloraDevice d) {
    isConfigured = true;
    configuredDeviceId = d.id;
    _devices[d.id] = d;
    selectedId = d.id;
    notifyListeners();
  }

  Future<bool> connect() async {
    if (disableNetwork) {
      isConnected = true;
      return true;
    }
    if (_isBrokerConnected) return true;
    if (isConnecting) return false;
    isConnecting = true;
    notifyListeners();

    try {
      isConnected = await _connectClient();
      if (isConnected) {
        _reconnectTimer?.cancel();
        _reconnectAttempts = 0;
        if (_hadDisconnect) {
          _hadDisconnect = false;
          _notify(NotifKind.success, 'Terhubung kembali ke server', 'Status alat kembali diterima.');
        }
      }
    } catch (e) {
      debugPrint('Gagal terhubung: $e');
      isConnected = false;
    } finally {
      isConnecting = false;
      notifyListeners();
    }
    return isConnected;
  }

  Future<bool> _connectClient() async {
    // Membuat Client ID acak
    final clientId = 'FlutterApp-${Random().nextInt(100000)}';
    final client = buatMqttClient(mqttHost, clientId, mqttPort)
      ..keepAlivePeriod = 60
      ..onDisconnected = _onDisconnected;
    client.logging(on: false);
    final connMsg = MqttConnectMessage().withClientIdentifier(clientId).startClean();
    if (mqttUsername.isNotEmpty) {
      connMsg.authenticateAs(mqttUsername, mqttPassword);
    }
    client.connectionMessage = connMsg;
    _client = client;

    try {
      debugPrint('Menghubungkan ke MQTT Broker ($mqttHost:$mqttPort)...');
      if (mqttUsername.isNotEmpty) {
        await client.connect(mqttUsername, mqttPassword);
      } else {
        await client.connect();
      }
    } catch (e) {
      debugPrint('Gagal terhubung: $e');
      client.disconnect();
    }

    final ok = client.connectionStatus?.state == MqttConnectionState.connected;
    debugPrint(ok
        ? 'Terhubung ke Broker MQTT!'
        : 'Koneksi gagal, status: ${client.connectionStatus?.state}');
    if (ok) {
      await _updatesSub?.cancel();
      _updatesSub = client.updates?.listen(_onMessages);
      client.subscribe(statusTopic, MqttQos.atLeastOnce);
      _pruneTimer?.cancel();
      _pruneTimer = Timer.periodic(const Duration(seconds: 5), (_) => _pruneStale());
      if (isConfigured && configuredDeviceId.isNotEmpty && !isDummyMode) {
        _publish(
          pairTopic(configuredDeviceId),
          jsonEncode({'action': 'pair', 'owner': appClientId}),
        );
      }
      _startHeartbeatTimer();
    }
    return ok;
  }

  /// Buang alat yang sudah tidak kirim status (mati/putus tanpa pamit).
  void _pruneStale() {
    if (isDummyMode) return;
    final before = _devices.length;
    _devices.removeWhere((_, d) {
      if (d.isFresh) return false;
      _markOffline(d, 'Tidak ada kabar dari ${d.id} selama ${deviceTtl.inSeconds} detik.');
      return true;
    });
    if (_devices.length != before) notifyListeners();
  }

  void _scheduleReconnect() {
    if (isDummyMode || disableNetwork) return;
    _reconnectTimer?.cancel();
    final delaySeconds = min(30, 2 * (1 << min(_reconnectAttempts, 4)));
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
      _reconnectAttempts++;
      final ok = await connect();
      if (!ok) _scheduleReconnect();
    });
  }

  void _onDisconnected() {
    if (isConnected) {
      _hadDisconnect = true;
      _notify(NotifKind.danger, 'Koneksi server terputus',
          'App tidak bisa menerima status alat. Cek internet HP.');
    }
    isConnected = false;
    notifyListeners();
    _scheduleReconnect();
  }

  void _onMessages(List<MqttReceivedMessage<MqttMessage>> messages) {
    var changed = false;
    for (final m in messages) {
      final msg = m.payload;
      if (msg is! MqttPublishMessage) continue;
      // Pesan retained bisa basi (alat sudah mati). Hanya percaya pesan live.
      if (msg.header?.retain ?? false) continue;
      final text = utf8.decode(msg.payload.message, allowMalformed: true);
      try {
        final data = jsonDecode(text);
        if (data is! Map<String, dynamic>) continue;
        final id = data['id'];
        if (data['online'] == false && id is String) {
          final gone = _devices.remove(id);
          if (gone != null) {
            _markOffline(gone, 'Alat mati mendadak atau putus dari internet.');
            changed = true;
          }
          continue;
        }
        final device = FloraDevice.fromJson(data);
        if (device == null) continue;
        final prev = _devices[device.id];
        _notifyChanges(prev, device);
        final lockedByOther =
            device.ownerId != null && device.ownerId!.isNotEmpty && device.ownerId != appClientId;
        final wasLockedByOther =
            prev?.ownerId != null && prev!.ownerId!.isNotEmpty && prev.ownerId != appClientId;
        if (device.id == selectedId && lockedByOther && !wasLockedByOther) {
          _notify(
            NotifKind.danger,
            'Alat terkunci perangkat lain',
            '${device.name} (${device.id}) sedang terhubung ke perangkat lain. Putuskan dari perangkat tersebut atau tahan tombol BOOT 3 detik pada ESP32.',
          );
        }
        final now = DateTime.now();
        if (device.pumpOn && !(prev?.pumpOn ?? false)) lastWateredAt = now;
        _devices[device.id] = device;
        if (device.id == configuredDeviceId) {
          final wasDummy = isDummyMode;
          isDummyMode = false;
          lastEspResponseAt = now;
          unawaited(_persistLastEspResponseThrottled(now));
          if (wasDummy) changed = true;
        }
        if (device.id == selectedId) isPompaOn = device.pumpOn;
        if (_hasDeviceChanged(prev, device)) changed = true;
      } catch (e) {
        debugPrint('Status alat tidak valid di ${m.topic}: $e');
      }
    }
    if (changed) {
      if (selectedId == null && devices.length == 1) selectedId = devices.first.id;
      notifyListeners();
    }
  }

  /// Cari alat: kirim ping ke `florapulse/discover`, tunggu alat menjawab
  /// lewat topik status. Hanya alat yang benar-benar menjawab yang muncul.
  Future<void> scan() async {
    _scanTimer?.cancel();
    _devices.clear();
    selectedId = null;
    isDummyMode = false;

    if (disableNetwork) {
      scanState = ScanState.done;
      notifyListeners();
      return;
    }

    scanState = ScanState.connecting;
    notifyListeners();

    if (!await connect()) {
      scanState = ScanState.serverError;
      notifyListeners();
      return;
    }

    scanState = ScanState.scanning;
    notifyListeners();
    _publish(discoverTopic, jsonEncode({'from': 'app'}));

    _scanTimer = Timer(scanTimeout, () {
      scanState = ScanState.done;
      notifyListeners();
    });
  }

  void stopScan() {
    _scanTimer?.cancel();
    if (scanState == ScanState.scanning) scanState = ScanState.done;
  }

  void select(String id) {
    selectedId = id;
    notifyListeners();
  }

  void _publish(String t, String text) {
    final builder = MqttClientPayloadBuilder()..addString(text);
    _client?.publishMessage(t, MqttQos.atLeastOnce, builder.payload!);
  }

  /// Kirim perintah ke satu jalur kran (`FloraPulse001/florapulse/device/<id>/valve/<n>/kontrol`).
  bool kirimPerintahValve(int valveIndex, bool turnOn) {
    if (isOwnedByOther) return false;
    final id = configuredDeviceId.isNotEmpty ? configuredDeviceId : selectedId;
    final payload = jsonEncode({'cmd': turnOn ? '1' : '0', 'owner': appClientId});
    if (!isDummyMode &&
        id != null &&
        id.isNotEmpty &&
        _client != null &&
        isConnected &&
        !disableNetwork) {
      _publish(valveControlTopic(id, valveIndex), payload);
    }
    if (isDummyMode || disableNetwork || _client == null) {
      final cur = selected;
      if (isDummyMode && cur != null) {
        _devices[cur.id] = FloraDevice(
          id: cur.id,
          name: cur.name,
          valves: cur.valves,
          lastSeen: DateTime.now(),
          battery: cur.battery,
          rssi: cur.rssi,
          pumpOn: cur.pumpOn,
          ownerId: cur.ownerId ?? appClientId,
          batteryVolt: cur.batteryVolt,
          tankPercent: cur.tankPercent,
          tankLiters: cur.tankLiters,
          tankCapacity: cur.tankCapacity,
          flow: turnOn ? 1.8 : 0.0,
        );
        notifyListeners();
      }
      debugPrint('[Simulasi] Kran $valveIndex ${turnOn ? 'NYALA' : 'MATI'}');
      return true;
    }
    return isConnected;
  }

  /// Kirim perintah kontrol pompa utama beserta identitas pemilik sah.
  bool kirimPerintah(bool turnOn) {
    if (isOwnedByOther) return false;
    final payload = jsonEncode({'cmd': turnOn ? '1' : '0', 'owner': appClientId});
    if (isDummyMode || disableNetwork || _client == null) {
      if (!isDummyMode && _client != null && isConnected && !disableNetwork) {
        _publish(topic, payload);
      }
      isPompaOn = turnOn;
      // Simulasi delay respon ESP32 & beri waktu UI memasang status _pending
      Future.delayed(const Duration(milliseconds: 150), () {
        final cur = selected;
        if (cur != null) {
          _devices[cur.id] = FloraDevice(
            id: cur.id,
            name: cur.name,
            valves: cur.valves,
            lastSeen: DateTime.now(),
            battery: cur.battery,
            rssi: cur.rssi,
            pumpOn: turnOn,
            ownerId: cur.ownerId ?? appClientId,
            batteryVolt: cur.batteryVolt,
            tankPercent: cur.tankPercent,
            tankLiters: cur.tankLiters,
            tankCapacity: cur.tankCapacity,
            flow: turnOn ? 2.4 : 0.0,
          );
          if (turnOn) lastWateredAt = DateTime.now();
          _notify(
            NotifKind.info,
            turnOn ? 'Kran utama dibuka' : 'Kran utama ditutup',
            turnOn ? 'Menyiram semua tanaman.' : 'Penyiraman semua tanaman selesai.',
          );
          notifyListeners();
        }
      });
      debugPrint('[Simulasi] Mengirim perintah ${turnOn ? 'NYALA' : 'MATI'}');
      return true;
    }
    if (!isConnected) return false;
    _publish(topic, payload);
    isPompaOn = turnOn;
    notifyListeners();
    debugPrint(turnOn ? 'Mengirim perintah NYALA' : 'Mengirim perintah MATI');
    return true;
  }
}
