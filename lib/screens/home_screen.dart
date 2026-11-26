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
      : HomeScreen.defaultZones;

  int _currentTab = 0; // 0: Beranda, 1: Pengaturan

  @override
  void initState() {
    super.initState();
    if (!_mqtt.isConnected) _mqtt.connect();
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
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
      ),
      body: IndexedStack(
        index: _currentTab,
        children: [
          _buildHomeTab(pad),
          Padding(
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
        ],
      ),
    );
  }

  Widget _buildHomeTab(EdgeInsets pad) {
    return ListenableBuilder(
      listenable: _mqtt,
      builder: (context, _) {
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
                  ],
                ),
              ),
            ),
          );
        }

        final device = _mqtt.selected;
        return SingleChildScrollView(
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
              _Greeting(
                device: device,
                connected: _mqtt.isConnected,
                isConfigured: _mqtt.isConfigured,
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
                ),
              ),

              if (!_mqtt.isConnected && !_mqtt.isConnecting && _mqtt.isConfigured) ...[
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Hubungkan Ulang ke Server',
                  leading: Icons.refresh,
                  onPressed: _mqtt.connect,
                ),
              ],
            ],
          ),
        );
      },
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
    return Container(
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
    final online = connected && (device?.isFresh ?? false);
    final status = !isConfigured
        ? 'BELUM DI-SETUP'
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
            StatusPill(label: status, ok: online && isConfigured),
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
  });

  final List<PlantZone> zones;
  final MqttService mqtt;
  final VoidCallback onGoToSettings;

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
          _ZoneItemCard(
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
            onUpdate: () => setState(() {}),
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
  });

  final PlantZone zone;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final MqttService mqtt;
  final VoidCallback onGoToSettings;
  final VoidCallback onUpdate;

  Future<void> _addAlarm(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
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
    }
  }

  void _toggleWatering(BuildContext context) {
    if (!mqtt.isConfigured) {
      onGoToSettings();
      return;
    }

    zone.isWatering = !zone.isWatering;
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
          // Header Baris: Icon, Title, Tombol Siram Baris, & Tombol Dropdown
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
                    child: Text(
                      zone.name,
                      style: AppText.jakarta(17, weight: FontWeight.w700, spacing: -0.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  bool _on = false;
  bool? _pending;
  Timer? _replyTimeout;

  @override
  void initState() {
    super.initState();
    _on = widget.mqtt.isPompaOn;
    widget.mqtt.addListener(_onMqtt);
    if (_on) _glow.repeat(reverse: true);
  }

  void _onMqtt() {
    if (!mounted) return;
    final p = widget.mqtt.isPompaOn;
    if (p != _on || _pending != null) {
      setState(() {
        _on = p;
        if (_pending == p) {
          _pending = null;
          _replyTimeout?.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.mqtt.removeListener(_onMqtt);
    _replyTimeout?.cancel();
    _glow.dispose();
    super.dispose();
  }

  void _send(bool target) {
    _replyTimeout?.cancel();
    setState(() => _pending = target);

    final ok = widget.mqtt.kirimPerintah(target);
    if (!ok && !widget.mqtt.isDummyMode) {
      setState(() => _pending = null);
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
      setState(() => _pending = null);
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

    final device = widget.mqtt.selected;
    final online = widget.mqtt.isConnected && (device?.isFresh ?? false);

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
        'Kran dibuka. Menyiram semua tanaman.',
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
    final device = widget.mqtt.selected;
    final online = widget.mqtt.isConnected && (device?.isFresh ?? false);
    final waiting = _pending != null;
    final on = _pending ?? _on;

    if (on && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!on && _glow.isAnimating) {
      _glow.stop();
      _glow.reset();
    }

    final String status;
    final String sub;
    if (!widget.mqtt.isConfigured) {
      status = 'Alat Belum Di-setup';
      sub = 'Ketuk untuk membuka menu Pengaturan';
    } else if (!online) {
      status = 'Alat Offline';
      sub = 'Pastikan kotak alat menyala atau atur di Pengaturan';
    } else if (waiting) {
      status = _pending! ? 'Membuka kran...' : 'Menutup kran...';
      sub = 'Menunggu konfirmasi alat';
    } else if (on) {
      status = 'Kran Terbuka';
      sub = 'Menyiram terus • Ketuk tombol daya untuk menutup';
    } else {
      status = 'Kran Tertutup';
      sub = 'Ketuk tombol daya untuk menyiram semua tanaman';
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
          Text(
            sub,
            textAlign: TextAlign.center,
            style: AppText.inter(12, height: 18),
          ),
        ],
      ),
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
    return Semantics(
      button: true,
      enabled: enabled,
      label: on ? 'Matikan kran penyiraman' : 'Nyalakan kran penyiraman',
      child: AnimatedBuilder(
        animation: glow,
        builder: (context, child) {
          final ringColor = on
              ? Color.lerp(
                  const Color(0x66BDECB7),
                  const Color(0xCC2D5A27),
                  glow.value,
                )!
              : const Color(0x1A2D5A27);
          final spread = on ? 4.0 + 4.0 * glow.value : 0.0;

          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ringColor,
                  blurRadius: on ? 16 : 8,
                  spreadRadius: spread,
                ),
              ],
            ),
            child: child,
          );
        },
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
    );
  }
}
