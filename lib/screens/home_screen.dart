import 'dart:async';

import 'package:flutter/material.dart';

import '../models/plant_zone.dart';
import '../services/mqtt_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

const _danger = Color(0xFFB3261E);

// Shadow ringan (single-pass, blur rendah) agar GPU HP kelas bawah tetap 60 FPS.
const _bigShadow = [
  BoxShadow(
    color: Color(0x122D5A27),
    offset: Offset(0, 4),
    blurRadius: 10,
  ),
];

/// Figma: "FloraPulse - Beranda Kebun"
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.zones = const [],
    @visibleForTesting this.mqttService,
  });

  final List<PlantZone> zones;
  final MqttService? mqttService;

  /// Jalur bawaan jika app dibuka langsung atau kembali setelah dibersihkan OS.
  static List<PlantZone> get defaultZones => [
        PlantZone(
          name: 'Baris 1',
          location: 'Bedengan Depan',
          durationSec: 30,
          valveIndex: 1,
          alarms: [
            ZoneAlarm(id: 'a1', time: const TimeOfDay(hour: 6, minute: 0), level: 1),
            ZoneAlarm(id: 'a2', time: const TimeOfDay(hour: 16, minute: 30), level: 2),
          ],
        ),
        PlantZone(
          name: 'Baris 2',
          location: 'Rak Bibit & Semai',
          durationSec: 15,
          valveIndex: 2,
          iconColor: AppColors.accentAlt,
          alarms: [
            ZoneAlarm(id: 'b1', time: const TimeOfDay(hour: 6, minute: 30), level: 2),
          ],
        ),
        PlantZone(
          name: 'Baris 3',
          location: 'Hortikultura & Buah',
          durationSec: 45,
          valveIndex: 3,
          iconColor: AppColors.accentLight,
          alarms: [
            ZoneAlarm(id: 'c1', time: const TimeOfDay(hour: 7, minute: 0), level: 3),
          ],
        ),
      ];

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final MqttService _mqtt = widget.mqttService ?? MqttService.instance;
  late final List<PlantZone> _zones = widget.zones.isNotEmpty
      ? List.of(widget.zones)
      : (_mqtt.savedZones != null ? List.of(_mqtt.savedZones!) : HomeScreen.defaultZones);

  int _currentTab = 0; // 0: Beranda, 1: Pengaturan
  Timer? _alarmTimer;
  final Set<String> _triggeredAlarms = {};
  final Map<int, Timer> _zoneStopTimers = {};

  @override
  void initState() {
    super.initState();
    if (!_mqtt.isBrokerConnected) _mqtt.connect();
    _alarmTimer = Timer.periodic(const Duration(seconds: 15), (_) => _checkAlarms());
  }

  @override
  void dispose() {
    _alarmTimer?.cancel();
    for (final t in _zoneStopTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  void _checkAlarms() {
    if (!mounted || !_mqtt.isConfigured) return;
    final now = DateTime.now();
    for (final zone in _zones) {
      for (final alarm in zone.alarms) {
        if (!alarm.enabled) continue;
        if (alarm.time.hour == now.hour && alarm.time.minute == now.minute) {
          final key =
              '${zone.valveIndex}_${alarm.id}_${now.year}-${now.month}-${now.day}_${now.hour}:${now.minute}';
          if (_triggeredAlarms.add(key)) {
            _startZoneByAlarm(zone, alarm);
          }
        }
      }
    }
  }

  void _startZoneByAlarm(PlantZone zone, ZoneAlarm alarm) {
    final durasi = _mqtt.levelDurations[alarm.level] ?? 30;
    setState(() => zone.isWatering = true);
    _mqtt.kirimPerintahValve(zone.valveIndex, true);
    _mqtt.addNotification(
      NotifKind.info,
      'Penyiraman Dimulai (${zone.name})',
      'Jadwal ${alarm.timeFormatted} aktif (Level ${alarm.level} • $durasi dtk).',
    );
    if (mounted) {
      showSnack(
        context,
        '${zone.name} mulai menyiram otomatis ($durasi dtk).',
        icon: Icons.alarm_on_rounded,
      );
    }

    _zoneStopTimers[zone.valveIndex]?.cancel();
    _zoneStopTimers[zone.valveIndex] = Timer(Duration(seconds: durasi), () {
      if (!mounted) return;
      setState(() => zone.isWatering = false);
      _mqtt.kirimPerintahValve(zone.valveIndex, false);
      _mqtt.addNotification(
        NotifKind.success,
        'Penyiraman Selesai (${zone.name})',
        '${zone.name} selesai menyiram otomatis selama $durasi detik.',
      );
    });
  }

  void _goToSettings() {
    setState(() => _currentTab = 1);
  }

  void _showSetupRequiredDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFF8A5A00)),
            const SizedBox(width: 8),
            Text(
              'Alat Kebun Belum Tersambung',
              style: AppText.jakarta(16, weight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          'Silakan sambungkan alat kebun Anda terlebih dahulu di menu Pengaturan sebelum menyalakan kran penyiraman.',
          style: AppText.inter(13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Nanti Saja'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _goToSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: _Header(
        onBell: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        ),
      ),
      bottomNavigationBar: RepaintBoundary(
        child: _BottomNav(
          currentIndex: _currentTab,
          onTap: (i) => setState(() => _currentTab = i),
        ),
      ),
      body: IndexedStack(
        index: _currentTab,
        children: [
          TickerMode(
            enabled: _currentTab == 0,
            child: _buildHomeTab(pad),
          ),
          TickerMode(
            enabled: _currentTab == 1,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                0,
                64 + pad.top + 8,
                0,
                80 + pad.bottom + 24,
              ),
              child: SettingsScreen(
                mqtt: _mqtt,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(EdgeInsets pad) {
    return ListenableBuilder(
      listenable: _mqtt,
      builder: (context, configuredChild) {
        // Jika alat belum disetup, tutup halaman Beranda dengan tampilan kunci/setup
        if (!_mqtt.isConfigured) {
          return Center(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: EdgeInsets.fromLTRB(
                24,
                64 + pad.top + 20,
                24,
                80 + pad.bottom + 20,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: _bigShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        size: 36,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Alat Kebun Belum Tersambung',
                      textAlign: TextAlign.center,
                      style: AppText.jakarta(20, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Supaya kran bisa mulai menyiram tanaman, yuk sambungkan alat kebun Anda terlebih dahulu lewat menu Pengaturan.',
                      textAlign: TextAlign.center,
                      style: AppText.inter(13.5, color: AppColors.onSurfaceVariant, height: 21),
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Sambungkan Alat Sekarang',
                      leading: Icons.link_rounded,
                      onPressed: _goToSettings,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          side: const BorderSide(color: AppColors.track),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          _mqtt.loadDummyDevice();
                          showSnack(
                            context,
                            'Mode Demo aktif! Semua tombol & jadwal bisa langsung dicoba.',
                            icon: Icons.check_circle_outline,
                          );
                        },
                        icon: const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        label: Text(
                          'Coba Mode Demo (Tanpa Alat)',
                          style: AppText.jakarta(13, weight: FontWeight.w600, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return configuredChild!;
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: EdgeInsets.fromLTRB(
          16,
          64 + pad.top + 8,
          16,
          80 + pad.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Section: Sapaan & Status
            ListenableBuilder(
              listenable: _mqtt,
              builder: (context, _) => _Greeting(
                device: _mqtt.selected,
                connected: _mqtt.isConnected,
                isConfigured: _mqtt.isConfigured,
              ),
            ),
            const SizedBox(height: 24),

            // Hero Section: Tombol Siram Utama
            _ManualWatering(
              mqtt: _mqtt,
              activeZones: _zones.where((z) => z.enabled).length,
              onRequireSetup: _showSetupRequiredDialog,
            ),
            const SizedBox(height: 24),

            // Section 2: Menampilkan Semua Baris dengan Dropdown Alarm & On/Off
            RepaintBoundary(
              child: _PlantZonesSection(
                zones: _zones,
                mqtt: _mqtt,
                onGoToSettings: _showSetupRequiredDialog,
                onCheckAlarms: _checkAlarms,
              ),
            ),

            ListenableBuilder(
              listenable: _mqtt,
              builder: (context, _) {
                if (!_mqtt.isConnected && !_mqtt.isConnecting && _mqtt.isConfigured) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: PrimaryButton(
                      label: 'Hubungkan Ulang ke Server',
                      leading: Icons.refresh,
                      onPressed: _mqtt.connect,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header & Navigasi (2 Tombol Saja: Beranda & Pengaturan)
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget implements PreferredSizeWidget {
  const _Header({
    required this.onBell,
  });

  final VoidCallback onBell;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final mqtt = MqttService.instance;
    return RepaintBoundary(
      child: Container(
        height: 64 + top,
        padding: EdgeInsets.only(top: top, left: 16, right: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: Color(0x0A000000), width: 1),
          ),
        ),
        child: Row(
          children: [
            const RepaintBoundary(child: FloraLogo(size: 28)),
            const SizedBox(width: 10),
            Text(
              'FloraPulse',
              style: AppText.jakarta(18, weight: FontWeight.w700, spacing: -0.2),
            ),
            const Spacer(),
            ListenableBuilder(
              listenable: mqtt,
              builder: (context, _) {
                final unread = mqtt.unreadCount;
                return IconButton(
                  onPressed: onBell,
                  tooltip: 'Notifikasi',
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    backgroundColor: _danger,
                    label: Text(unread > 9 ? '9+' : '$unread'),
                    child: Icon(
                      unread > 0 ? Icons.notifications_active_outlined : Icons.notifications_none,
                      color: AppColors.onSurface,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    this.currentIndex = 0,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (activeIcon: Icons.eco_rounded, inactiveIcon: Icons.eco_outlined, label: 'Beranda'),
    (activeIcon: Icons.settings_rounded, inactiveIcon: Icons.settings_outlined, label: 'Pengaturan'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      height: 68 + bottom,
      padding: EdgeInsets.only(bottom: bottom, left: 32, right: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(color: Color(0x12154212), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0C19231A),
            offset: Offset(0, -2),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          for (final (i, item) in _items.indexed)
            Expanded(
              child: _NavTab(
                label: item.label,
                activeIcon: item.activeIcon,
                inactiveIcon: item.inactiveIcon,
                isActive: currentIndex == i,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isActive ? activeIcon : inactiveIcon,
                  size: 22,
                  color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.jakarta(
                  11.5,
                  weight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
                  height: 14,
                  spacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sapaan & Status Kebun
// ---------------------------------------------------------------------------

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.device,
    required this.connected,
    required this.isConfigured,
  });

  final FloraDevice? device;
  final bool connected;
  final bool isConfigured;

  @override
  Widget build(BuildContext context) {
    final ownedByOther = MqttService.instance.isOwnedByOther;
    final online = connected && (device?.isFresh ?? false);
    final status = !isConfigured
        ? 'BELUM DI-SETUP'
        : ownedByOther
        ? 'TERKUNCI PERANGKAT LAIN'
        : !connected
        ? 'SERVER TERPUTUS'
        : device == null
        ? 'BELUM ADA ALAT'
        : online
        ? 'SISTEM NORMAL'
        : 'ALAT OFFLINE';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Beranda',
                style: AppText.jakarta(28, height: 36, weight: FontWeight.w700, spacing: -0.5),
              ),
            ),
            const SizedBox(width: 8),
            StatusPill(label: status, ok: online && isConfigured && !ownedByOther),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          !isConfigured
              ? 'Buka tab Pengaturan untuk memasukkan ID alat kebun Anda.'
              : device == null
              ? 'Mencari status perangkat (${MqttService.instance.configuredDeviceId})...'
              : '${device!.id} • ${device!.signalLabel}',
          style: AppText.inter(12, height: 18, spacing: 0.12),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Section 2: Menampilkan Semua Baris dengan Dropdown Jadwal Alarm & On/Off
// ---------------------------------------------------------------------------

class _PlantZonesSection extends StatefulWidget {
  const _PlantZonesSection({
    required this.zones,
    required this.mqtt,
    required this.onGoToSettings,
    this.onCheckAlarms,
  });

  final List<PlantZone> zones;
  final MqttService mqtt;
  final VoidCallback onGoToSettings;
  final VoidCallback? onCheckAlarms;

  @override
  State<_PlantZonesSection> createState() => _PlantZonesSectionState();
}

class _PlantZonesSectionState extends State<_PlantZonesSection> {
  // Simpan index baris yang dropdown-nya sedang terbuka (baris pertama terbuka default)
  final Set<int> _expanded = {0};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          icon: Icons.grid_view_rounded,
          title: 'Jalur Tanaman Kebun',
          subtitle: '${widget.zones.length} Baris • Kontrol On/Off & Jadwal Alarm',
        ),
        const SizedBox(height: 14),
        for (final (i, zone) in widget.zones.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          RepaintBoundary(
            child: _ZoneItemCard(
              zone: zone,
              isExpanded: _expanded.contains(i),
              onToggleExpand: () {
                setState(() {
                  if (_expanded.contains(i)) {
                    _expanded.remove(i);
                  } else {
                    _expanded.add(i);
                  }
                });
              },
              mqtt: widget.mqtt,
              onGoToSettings: widget.onGoToSettings,
              onUpdate: () {
                setState(() {});
                unawaited(widget.mqtt.saveZones(widget.zones));
              },
              onCheckAlarms: widget.onCheckAlarms,
            ),
          ),
        ],
      ],
    );
  }
}

class _ZoneItemCard extends StatelessWidget {
  const _ZoneItemCard({
    required this.zone,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.mqtt,
    required this.onGoToSettings,
    required this.onUpdate,
    this.onCheckAlarms,
  });

  final PlantZone zone;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final MqttService mqtt;
  final VoidCallback onGoToSettings;
  final VoidCallback onUpdate;
  final VoidCallback? onCheckAlarms;

  Future<void> _renameZone(BuildContext context) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameZoneDialog(initialName: zone.name),
    );

    if (newName != null && newName.isNotEmpty && newName != zone.name) {
      zone.name = newName;
      onUpdate();
      if (context.mounted) {
        showSnack(
          context,
          'Nama baris diubah menjadi "$newName".',
          icon: Icons.check_circle_outline,
        );
      }
    }
  }

  Future<void> _addAlarm(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      zone.alarms.add(
        ZoneAlarm(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          time: picked,
          level: 1,
        ),
      );
      onUpdate();
      if (context.mounted) {
        showSnack(
          context,
          'Jadwal alarm baru berhasil ditambahkan pada ${zone.name}.',
          icon: Icons.alarm_add,
        );
      }
      onCheckAlarms?.call();
    }
  }

  Future<void> _editAlarmTime(BuildContext context, ZoneAlarm alarm) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: alarm.time,
    );
    if (picked != null) {
      alarm.time = picked;
      onUpdate();
      if (context.mounted) {
        showSnack(
          context,
          'Waktu alarm diubah menjadi ${alarm.timeFormatted}.',
          icon: Icons.check,
        );
      }
      onCheckAlarms?.call();
    }
  }

  void _toggleWatering(BuildContext context) {
    if (!mqtt.isConfigured) {
      onGoToSettings();
      return;
    }
    if (mqtt.isOwnedByOther) {
      showSnack(
        context,
        'Alat sedang terhubung ke perangkat lain.',
        icon: Icons.lock_outline_rounded,
      );
      return;
    }

    zone.isWatering = !zone.isWatering;
    mqtt.kirimPerintahValve(zone.valveIndex, zone.isWatering);
    mqtt.addNotification(
      NotifKind.info,
      zone.isWatering ? '${zone.name} dinyalakan' : '${zone.name} dimatikan',
      zone.isWatering
          ? 'Penyiraman manual ${zone.name} dimulai.'
          : 'Penyiraman manual ${zone.name} dihentikan.',
    );
    onUpdate();
    showSnack(
      context,
      zone.isWatering
          ? '${zone.name} dinyalakan. Air mulai mengalir.'
          : '${zone.name} dimatikan. Penyiraman selesai.',
      icon: zone.isWatering ? Icons.water_drop : Icons.check_circle_outline,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _bigShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Baris: Icon, Title (+ tombol rename), Tombol Siram Baris, & Tombol Dropdown
          InkWell(
            onTap: onToggleExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: zone.isWatering ? AppColors.accent : AppColors.containerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.water_drop_rounded,
                      size: 24,
                      color: zone.isWatering ? AppColors.primary : AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _renameZone(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                zone.name,
                                style: AppText.jakarta(17, weight: FontWeight.w700, spacing: -0.2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Tombol Siram / Matikan di sebelah dropdown (ukuran lebih besar & jelas)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: zone.isWatering ? const Color(0xFFB3261E) : AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _toggleWatering(context),
                    icon: Icon(
                      zone.isWatering ? Icons.stop_rounded : Icons.water_drop_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      zone.isWatering ? 'Matikan' : 'Siram',
                      style: AppText.jakarta(
                        13.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(
                      isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 26,
                      color: AppColors.onSurface,
                    ),
                    onPressed: onToggleExpand,
                    tooltip: isExpanded ? 'Tutup Jadwal' : 'Buka Jadwal Alarm',
                  ),
                ],
              ),
            ),
          ),

          // Dropdown Body: List Alarm & Tombol On/Off
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.alarm, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'JADWAL ALARM ON/OFF',
                        style: AppText.jakarta(
                          11,
                          weight: FontWeight.w700,
                          color: AppColors.onSurfaceVariant,
                          spacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _addAlarm(context),
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (zone.alarms.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Belum ada jadwal alarm. Ketuk + Tambah untuk memasang alarm.',
                        style: AppText.inter(12, color: AppColors.secondaryText),
                      ),
                    )
                  else
                    for (final (idx, alarm) in zone.alarms.indexed) ...[
                      if (idx > 0) const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.container,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                // Leading: Nomor
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '#${idx + 1}',
                                    style: AppText.jakarta(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Title: Jam Alarm (Bisa diklik untuk ubah waktu)
                                InkWell(
                                  onTap: () => _editAlarmTime(context, alarm),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.access_time, size: 14, color: AppColors.primary),
                                        const SizedBox(width: 4),
                                        Text(
                                          alarm.timeFormatted,
                                          style: AppText.jakarta(13, weight: FontWeight.w700),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.edit, size: 12, color: AppColors.secondary),
                                      ],
                                    ),
                                  ),
                                ),
                                const Spacer(),

                                // Tombol Hapus
                                InkWell(
                                  onTap: () {
                                    zone.alarms.removeAt(idx);
                                    onUpdate();
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Trailing: Nyala Level Berapa dengan Tombol - dan +
                            Row(
                              children: [
                                Text(
                                  'Intensitas:',
                                  style: AppText.inter(11, color: AppColors.secondaryText),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 18),
                                  color: alarm.level > 1 ? AppColors.primary : AppColors.track,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                  onPressed: alarm.level > 1
                                      ? () {
                                          alarm.level--;
                                          onUpdate();
                                        }
                                      : null,
                                  tooltip: 'Kurangi Level',
                                ),
                                const SizedBox(width: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Level ${alarm.level}',
                                    style: AppText.jakarta(11, weight: FontWeight.w700, color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 18),
                                  color: alarm.level < 3 ? AppColors.primary : AppColors.track,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                  onPressed: alarm.level < 3
                                      ? () {
                                          alarm.level++;
                                          onUpdate();
                                        }
                                      : null,
                                  tooltip: 'Tambah Level',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Siram Manual Utama: Satu Tombol Power Besar ala Smart Plug (Bardi)
// ---------------------------------------------------------------------------

class _ManualWatering extends StatefulWidget {
  const _ManualWatering({
    required this.mqtt,
    required this.activeZones,
    this.onRequireSetup,
  });

  final MqttService mqtt;
  final int activeZones;
  final VoidCallback? onRequireSetup;

  @override
  State<_ManualWatering> createState() => _ManualWateringState();
}

class _ManualWateringState extends State<_ManualWatering>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  static const _presetDurations = [0, 15, 30, 45];

  bool _on = false;
  bool _online = false;
  bool _configured = false;
  int _selectedTimerSec = 0;
  final ValueNotifier<int> _remainingSec = ValueNotifier<int>(0);
  bool? _pending;
  Timer? _replyTimeout;
  Timer? _countdownTimer;

  bool get _computeOnline {
    final device = widget.mqtt.selected;
    return widget.mqtt.isConnected && (device?.isFresh ?? false);
  }

  void _syncGlow() {
    final active = _pending ?? _on;
    if (active && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!active && _glow.isAnimating) {
      _glow.stop();
      _glow.reset();
    }
  }

  void _stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (_remainingSec.value != 0) _remainingSec.value = 0;
  }

  void _startCountdown(int seconds) {
    _stopCountdown();
    if (seconds <= 0) return;
    _remainingSec.value = seconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSec.value <= 1) {
        _stopCountdown();
        if (_on || _pending == true) {
          _send(false);
          widget.mqtt.addNotification(
            NotifKind.success,
            'Timer Siram Selesai',
            'Kran utama otomatis ditutup setelah $seconds detik.',
          );
          showSnack(
            context,
            'Timer selesai. Kran utama otomatis ditutup.',
            icon: Icons.timer_off_outlined,
          );
        }
      } else {
        _remainingSec.value--;
      }
    });
  }

  void _selectTimer(int seconds) {
    widget.mqtt.setManualTimerSeconds(seconds);
    setState(() {
      _selectedTimerSec = seconds;
      if (_on || _pending == true) {
        if (seconds > 0) {
          _startCountdown(seconds);
        } else {
          _stopCountdown();
        }
      }
    });
  }

  Future<void> _pickCustomTimer() async {
    final picked = await showDialog<int>(
      context: context,
      builder: (_) => _CustomTimerDialog(
        initialSeconds: _selectedTimerSec > 0 ? _selectedTimerSec : 60,
      ),
    );
    if (picked != null && picked > 0 && mounted) {
      _selectTimer(picked);
    }
  }

  String _formatDuration(int sec) {
    if (sec <= 0) return 'Tanpa Batas';
    if (sec >= 60 && sec % 60 == 0) return '${sec ~/ 60} menit';
    return '$sec detik';
  }

  @override
  void initState() {
    super.initState();
    _on = widget.mqtt.isPompaOn;
    _online = _computeOnline;
    _configured = widget.mqtt.isConfigured;
    _selectedTimerSec = widget.mqtt.manualTimerSeconds;
    widget.mqtt.addListener(_onMqtt);
    _syncGlow();
  }

  void _onMqtt() {
    if (!mounted) return;
    final p = widget.mqtt.isPompaOn;
    final online = _computeOnline;
    final configured = widget.mqtt.isConfigured;
    final timerSec = widget.mqtt.manualTimerSeconds;
    if (p != _on ||
        online != _online ||
        configured != _configured ||
        timerSec != _selectedTimerSec ||
        _pending != null) {
      setState(() {
        _on = p;
        _online = online;
        _configured = configured;
        _selectedTimerSec = timerSec;
        if (!p && _pending != true) {
          _stopCountdown();
        }
        if (_pending == p) {
          _pending = null;
          _replyTimeout?.cancel();
        }
      });
      _syncGlow();
    }
  }

  @override
  void dispose() {
    widget.mqtt.removeListener(_onMqtt);
    _replyTimeout?.cancel();
    _stopCountdown();
    _remainingSec.dispose();
    _glow.dispose();
    super.dispose();
  }

  void _send(bool target) {
    _replyTimeout?.cancel();
    if (target) {
      if (_selectedTimerSec > 0) {
        _startCountdown(_selectedTimerSec);
      } else {
        _stopCountdown();
      }
    } else {
      _stopCountdown();
    }
    setState(() => _pending = target);
    _syncGlow();

    final ok = widget.mqtt.kirimPerintah(target);
    if (!ok && !widget.mqtt.isDummyMode) {
      _stopCountdown();
      setState(() => _pending = null);
      _syncGlow();
      showSnack(
        context,
        'Belum terhubung ke server. Perintah tidak terkirim.',
        icon: Icons.wifi_off_rounded,
        actionLabel: 'Pakai Demo',
        onAction: () {
          widget.mqtt.loadDummyDevice();
          _send(target);
        },
      );
      return;
    }

    _replyTimeout = Timer(const Duration(seconds: 5), () {
      if (!mounted || _pending == null) return;
      _stopCountdown();
      setState(() => _pending = null);
      _syncGlow();
      showSnack(
        context,
        'Alat tidak merespons. Cek kotak alat.',
        icon: Icons.error_outline_rounded,
      );
    });
  }

  void _toggle() {
    if (!widget.mqtt.isConfigured) {
      widget.onRequireSetup?.call();
      return;
    }
    if (widget.mqtt.isOwnedByOther) {
      showSnack(
        context,
        'Alat sedang terhubung ke perangkat lain.',
        icon: Icons.lock_outline_rounded,
      );
      return;
    }

    final online = _computeOnline;

    if (!online) {
      showSnack(
        context,
        'Kotak alat offline. Hubungkan alat di Pengaturan.',
        icon: Icons.cloud_off_outlined,
      );
      return;
    }

    final target = !_on;
    _send(target);
    if (target) {
      showSnack(
        context,
        _selectedTimerSec > 0
            ? 'Kran dibuka. Menyiram semua tanaman (${_formatDuration(_selectedTimerSec)}).'
            : 'Kran dibuka. Menyiram semua tanaman.',
        icon: Icons.water_drop_outlined,
      );
    } else {
      showSnack(
        context,
        'Kran ditutup. Penyiraman selesai.',
        icon: Icons.check_circle_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = _online;
    final waiting = _pending != null;
    final on = _pending ?? _on;
    final isCustom = !_presetDurations.contains(_selectedTimerSec);

    final String status;
    if (!_configured) {
      status = 'Alat Belum Di-setup';
    } else if (!online) {
      status = 'Alat Offline';
    } else if (waiting) {
      status = _pending! ? 'Membuka kran...' : 'Menutup kran...';
    } else if (on) {
      status = 'Kran Terbuka';
    } else {
      status = 'Kran Tertutup';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _bigShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Siram Semua Tanaman',
                  style: AppText.jakarta(
                    16,
                    height: 22,
                    spacing: -0.08,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          RepaintBoundary(
            child: _PowerButton(
              on: on,
              enabled: !waiting,
              waiting: waiting,
              glow: _glow,
              onTap: _toggle,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              status,
              key: ValueKey(status),
              style: AppText.jakarta(
                20,
                weight: FontWeight.w700,
                color: on ? AppColors.primary : AppColors.onSurface,
                height: 26,
                spacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<int>(
            valueListenable: _remainingSec,
            builder: (context, remaining, _) {
              final String subText;
              if (!_configured) {
                subText = 'Ketuk untuk membuka menu Pengaturan';
              } else if (!online) {
                subText = 'Pastikan kotak alat menyala atau atur di Pengaturan';
              } else if (waiting) {
                subText = 'Menunggu konfirmasi alat';
              } else if (on) {
                subText = remaining > 0
                    ? 'Sisa waktu $remaining detik • Ketuk tombol daya untuk menutup'
                    : 'Menyiram terus • Ketuk tombol daya untuk menutup';
              } else {
                subText = 'Ketuk tombol daya untuk menyiram semua tanaman';
              }
              return Text(
                subText,
                textAlign: TextAlign.center,
                style: AppText.inter(12, height: 18),
              );
            },
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.timer_outlined, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'TIMER SIRAM',
                style: AppText.jakarta(
                  11,
                  weight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                  spacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final sec in _presetDurations)
                _TimerChip(
                  label: _formatDuration(sec),
                  selected: _selectedTimerSec == sec,
                  onTap: () => _selectTimer(sec),
                ),
              _TimerChip(
                label: isCustom ? '${_formatDuration(_selectedTimerSec)} ✎' : 'Atur...',
                selected: isCustom,
                onTap: _pickCustomTimer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.container,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: AppText.jakarta(
              11.5,
              weight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomTimerDialog extends StatefulWidget {
  const _CustomTimerDialog({required this.initialSeconds});

  final int initialSeconds;

  @override
  State<_CustomTimerDialog> createState() => _CustomTimerDialogState();
}

class _CustomTimerDialogState extends State<_CustomTimerDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialSeconds.toString());

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.timer_outlined, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Atur Timer Siram',
              style: AppText.jakarta(16, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Durasi (dalam detik)',
          hintText: 'Contoh: 60',
          border: OutlineInputBorder(),
        ),
        style: AppText.jakarta(14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final sec = int.tryParse(_ctrl.text.trim());
            if (sec != null && sec > 0) {
              Navigator.of(context).pop(sec.clamp(1, 3600));
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _PowerButton extends StatelessWidget {
  const _PowerButton({
    required this.on,
    required this.enabled,
    required this.waiting,
    required this.glow,
    required this.onTap,
  });

  final bool on;
  final bool enabled;
  final bool waiting;
  final Animation<double> glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 100.0;
    const outerSize = 128.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: on ? 'Matikan kran penyiraman' : 'Nyalakan kran penyiraman',
      child: SizedBox(
        width: outerSize,
        height: outerSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Cincin denyut via Transform.scale + alpha warna langsung (menghindari offscreen saveLayer Opacity).
            if (on)
              AnimatedBuilder(
                animation: glow,
                builder: (context, _) {
                  final scale = 0.84 + 0.16 * glow.value;
                  final opacity = 0.55 - 0.25 * glow.value;
                  return Transform.scale(
                    scale: scale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent.withValues(alpha: opacity),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: on ? AppShadows.card : AppShadows.soft,
              ),
              child: Material(
                shape: const CircleBorder(),
                color: on ? AppColors.primary : AppColors.container,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: enabled ? onTap : null,
                  child: Center(
                    child: waiting
                        ? const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : Icon(
                            Icons.power_settings_new,
                            size: 44,
                            color: on ? Colors.white : AppColors.primary,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RenameZoneDialog extends StatefulWidget {
  const _RenameZoneDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameZoneDialog> createState() => _RenameZoneDialogState();
}

class _RenameZoneDialogState extends State<_RenameZoneDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.edit_outlined, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ganti Nama Jalur',
              style: AppText.jakarta(16, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: TextField(
        controller: _ctrl,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nama Lokasi / Tanaman',
          hintText: 'cth: Cabai Depan, Kebun Pak RT',
          border: OutlineInputBorder(),
        ),
        style: AppText.jakarta(14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final text = _ctrl.text.trim();
            if (text.isNotEmpty) {
              Navigator.of(context).pop(text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
