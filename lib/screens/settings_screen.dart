import 'package:flutter/material.dart';

import '../services/mqtt_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Halaman Pengaturan dengan dua mode:
/// 1. Belum Disetup: Input ID Alat, tombol Sambungkan, tombol Advance Setting (IP MQTT).
/// 2. Sudah Disetup: Info alat terhubung, pengaturan durasi Level 1-5 (detik), Advance Setting, & opsi ganti alat.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.mqtt,
    this.onConnected,
  });

  final MqttService mqtt;
  final VoidCallback? onConnected;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Dialog untuk mengatur IP / Host dan Port Broker MQTT.
/// Bisa diakses kapan saja, baik sebelum maupun sesudah alat terhubung.
void showAdvanceSettingMqttDialog(BuildContext context, MqttService mqtt) {
  showDialog<void>(
    context: context,
    builder: (_) => _AdvanceSettingMqttDialog(mqtt: mqtt, parentContext: context),
  );
}

class _AdvanceSettingMqttDialog extends StatefulWidget {
  const _AdvanceSettingMqttDialog({
    required this.mqtt,
    required this.parentContext,
  });

  final MqttService mqtt;
  final BuildContext parentContext;

  @override
  State<_AdvanceSettingMqttDialog> createState() => _AdvanceSettingMqttDialogState();
}

class _AdvanceSettingMqttDialogState extends State<_AdvanceSettingMqttDialog> {
  late final TextEditingController _hostCtrl = TextEditingController(text: widget.mqtt.mqttHost);
  late final TextEditingController _portCtrl =
      TextEditingController(text: widget.mqtt.mqttPort.toString());
  late final TextEditingController _userCtrl =
      TextEditingController(text: widget.mqtt.mqttUsername);
  late final TextEditingController _passCtrl =
      TextEditingController(text: widget.mqtt.mqttPassword);

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.tune, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Advance Setting (MQTT)',
              style: AppText.jakarta(16, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Atur Host, Port, dan akun Broker MQTT untuk komunikasi dengan kotak alat.',
              style: AppText.inter(12, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hostCtrl,
              decoration: const InputDecoration(
                labelText: 'Host / IP Broker',
                hintText: 'broker.avisha.id atau IP Lokal',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.dns_outlined, size: 20),
              ),
              style: AppText.jakarta(13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Port',
                hintText: '1883',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers_outlined, size: 20),
              ),
              style: AppText.jakarta(13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _userCtrl,
              decoration: const InputDecoration(
                labelText: 'Username MQTT',
                hintText: 'FloraPulse001',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline, size: 20),
              ),
              style: AppText.jakarta(13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password MQTT',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline, size: 20),
              ),
              style: AppText.jakarta(13),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            _hostCtrl.text = MqttService.host;
            _portCtrl.text = '${MqttService.defaultPort}';
            _userCtrl.text = MqttService.defaultUsername;
            _passCtrl.text = MqttService.defaultPassword;
          },
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final port = int.tryParse(_portCtrl.text.trim()) ?? MqttService.defaultPort;
            final host = _hostCtrl.text.trim().isEmpty ? MqttService.host : _hostCtrl.text.trim();
            widget.mqtt.updateMqttSettings(
              host: host,
              port: port,
              username: _userCtrl.text,
              password: _passCtrl.text,
            );
            Navigator.of(context).pop();
            if (widget.parentContext.mounted) {
              showSnack(
                widget.parentContext,
                'Konfigurasi MQTT disimpan: $host:$port',
                icon: Icons.check,
              );
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _idController = TextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  void _onConnect() {
    final text = _idController.text.trim();
    if (text.isEmpty) {
      showSnack(
        context,
        'Silakan masukkan ID Alat terlebih dahulu (cth: FP-Desa-01).',
        icon: Icons.warning_amber_rounded,
      );
      return;
    }

    widget.mqtt.setupDevice(text);
    showSnack(
      context,
      'Alat $text berhasil disambungkan!',
      icon: Icons.check_circle_outline,
    );
    widget.onConnected?.call();
  }

  void _showAdvanceSettingDialog() {
    showAdvanceSettingMqttDialog(context, widget.mqtt);
  }

  void _confirmDisconnect() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Putus / Ganti Alat?',
          style: AppText.jakarta(16, weight: FontWeight.w700),
        ),
        content: Text(
          'Aplikasi akan kembali ke mode setup awal dan kontrol di Beranda dinonaktifkan sampai alat baru disambungkan.',
          style: AppText.inter(13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB3261E)),
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.mqtt.resetSetup();
              _idController.clear();
              showSnack(
                context,
                'Alat telah diputus. Silakan masukkan ID alat baru.',
                icon: Icons.link_off,
              );
            },
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.mqtt,
      builder: (context, _) {
        final mqtt = widget.mqtt;
        return Material(
          color: Colors.transparent,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!mqtt.isConfigured)
                  _buildInitialSetupView()
                else
                  _buildConfiguredSettingsView(),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Tampilan 1: Belum Disetup
  Widget _buildInitialSetupView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pengaturan',
          style: AppText.jakarta(28, height: 36, weight: FontWeight.w700, spacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          'Hubungkan ke kotak alat siram kebun Anda',
          style: AppText.inter(12, height: 18, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x122D5A27),
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.router_outlined,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Setup Alat Baru',
                          style: AppText.jakarta(18, weight: FontWeight.w700),
                        ),
                        Text(
                          'Sambungkan ke kotak alat FloraPulse',
                          style: AppText.inter(12, color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'ID ALAT',
                style: AppText.jakarta(
                  11,
                  weight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                  spacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _idController,
                decoration: InputDecoration(
                  hintText: 'Masukkan ID Alat (cth: FP-Desa-01)',
                  prefixIcon: const Icon(Icons.tag, size: 20, color: AppColors.primary),
                  filled: true,
                  fillColor: AppColors.container,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                style: AppText.jakarta(14),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.science_outlined, size: 16, color: AppColors.primary),
                    label: const Text('Isi ID Demo: ${MqttService.demoDeviceId}'),
                    onPressed: () {
                      _idController.text = MqttService.demoDeviceId;
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.memory_outlined, size: 16, color: AppColors.primary),
                    label: const Text('Isi ID Alat: FP-Desa-01'),
                    onPressed: () {
                      _idController.text = 'FP-Desa-01';
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Sambungkan',
                leading: Icons.link,
                onPressed: _onConnect,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  side: const BorderSide(color: AppColors.track),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _showAdvanceSettingDialog,
                icon: const Icon(Icons.tune, size: 18, color: AppColors.onSurface),
                label: Text(
                  'Advance Setting (IP MQTT)',
                  style: AppText.jakarta(13, color: AppColors.onSurface),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tampilan 2: Sudah Disetup
  Widget _buildConfiguredSettingsView() {
    final mqtt = widget.mqtt;
    final device = mqtt.selected;
    final online = mqtt.isConnected && (device?.isFresh ?? false);

    const cardShadow = [
      BoxShadow(
        color: Color(0x122D5A27),
        offset: Offset(0, 4),
        blurRadius: 10,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pengaturan',
          style: AppText.jakarta(28, height: 36, weight: FontWeight.w700, spacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          device == null
              ? 'Mencari status perangkat (${mqtt.configuredDeviceId})...'
              : '${device.id} • ${device.signalLabel}',
          style: AppText.inter(12, height: 18, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 24),

        // Section 1: Kotak Alat Kebun
        const SectionHeader(
          icon: Icons.router_outlined,
          title: 'Kotak Alat Kebun',
          subtitle: 'Status koneksi perangkat & broker server',
        ),
        const SizedBox(height: 12),

        // Kartu 1: Info Perangkat Terhubung
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device?.name ?? mqtt.configuredDeviceId,
                          style: AppText.jakarta(16, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ID: ${mqtt.configuredDeviceId} • ${online ? "Tersambung" : "Offline"}',
                          style: AppText.inter(12, color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Icon(Icons.dns_outlined, size: 16, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Broker: ${mqtt.mqttHost}:${mqtt.mqttPort}',
                      overflow: TextOverflow.ellipsis,
                      style: AppText.inter(12, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _showAdvanceSettingDialog,
                    icon: const Icon(Icons.edit, size: 14),
                    label: const Text('Ubah'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  foregroundColor: const Color(0xFFB3261E),
                  side: const BorderSide(color: Color(0xFFFFDAD6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _confirmDisconnect,
                icon: const Icon(Icons.link_off, size: 18),
                label: const Text('Putuskan / Ganti ID Alat'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Section 2: Durasi Level Siram
        const SectionHeader(
          icon: Icons.speed_outlined,
          title: 'Durasi Tiap Level Siram',
          subtitle: 'Waktu siram otomatis untuk Level 1, 2, dan 3',
        ),
        const SizedBox(height: 12),

        // Kartu 2: Pengaturan Durasi per Level Siram
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var level = 1; level <= 3; level++) ...[
                if (level > 1) const Divider(height: 16),
                _buildLevelRow(level, mqtt.levelDurations[level] ?? (level * 15)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLevelRow(int level, int seconds) {
    return Row(
      children: [
        Container(
          width: 68,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.container,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'Level $level',
            textAlign: TextAlign.center,
            style: AppText.jakarta(12, weight: FontWeight.w700, color: AppColors.primary),
          ),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, size: 22),
          color: seconds > 5 ? AppColors.primary : AppColors.track,
          onPressed: seconds > 5
              ? () => widget.mqtt.setLevelDuration(level, seconds - 5)
              : null,
          tooltip: 'Kurangi 5 detik',
        ),
        Container(
          constraints: const BoxConstraints(minWidth: 64),
          alignment: Alignment.center,
          child: Text(
            '$seconds dtk',
            style: AppText.jakarta(14, weight: FontWeight.w700),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, size: 22),
          color: seconds < 300 ? AppColors.primary : AppColors.track,
          onPressed: seconds < 300
              ? () => widget.mqtt.setLevelDuration(level, seconds + 5)
              : null,
          tooltip: 'Tambah 5 detik',
        ),
      ],
    );
  }
}
