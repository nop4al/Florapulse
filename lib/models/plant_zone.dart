import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Model untuk alarm / jadwal penyiraman otomatis per baris
class ZoneAlarm {
  ZoneAlarm({
    required this.id,
    required this.time,
    this.level = 1,
    this.enabled = true,
  });

  final String id;
  TimeOfDay time;
  int level; // Level 1 - 5 (durasi detik diatur di Pengaturan)
  bool enabled;

  String get timeFormatted {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m WIB';
  }

  ZoneAlarm copyWith({
    String? id,
    TimeOfDay? time,
    int? level,
    bool? enabled,
  }) {
    return ZoneAlarm(
      id: id ?? this.id,
      time: time ?? this.time,
      level: level ?? this.level,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': time.hour,
        'minute': time.minute,
        'level': level,
        'enabled': enabled,
      };

  static ZoneAlarm fromJson(Map<String, dynamic> j) => ZoneAlarm(
        id: (j['id'] as String?) ?? DateTime.now().millisecondsSinceEpoch.toString(),
        time: TimeOfDay(
          hour: (j['hour'] as num?)?.toInt() ?? 6,
          minute: (j['minute'] as num?)?.toInt() ?? 0,
        ),
        level: ((j['level'] as num?)?.toInt() ?? 1).clamp(1, 3),
        enabled: (j['enabled'] as bool?) ?? true,
      );
}

/// Model untuk baris / jalur tanaman
class PlantZone {
  PlantZone({
    required this.name,
    required this.location,
    required this.durationSec,
    this.iconColor = AppColors.accent,
    this.enabled = true,
    this.valveIndex = 1,
    this.isWatering = false,
    List<ZoneAlarm>? alarms,
  }) : alarms = alarms ?? [];

  String name;
  String location;
  int durationSec;
  Color iconColor;
  bool enabled;
  int valveIndex;
  bool isWatering;
  List<ZoneAlarm> alarms;

  Map<String, dynamic> toJson() => {
        'name': name,
        'location': location,
        'durationSec': durationSec,
        'iconColor': iconColor.toARGB32(),
        'enabled': enabled,
        'valveIndex': valveIndex,
        'alarms': alarms.map((a) => a.toJson()).toList(),
      };

  static PlantZone fromJson(Map<String, dynamic> j) {
    final rawAlarms = j['alarms'];
    final parsedAlarms = <ZoneAlarm>[];
    if (rawAlarms is List) {
      for (final item in rawAlarms) {
        if (item is Map<String, dynamic>) {
          parsedAlarms.add(ZoneAlarm.fromJson(item));
        }
      }
    }
    return PlantZone(
      name: (j['name'] as String?) ?? 'Baris',
      location: (j['location'] as String?) ?? '',
      durationSec: (j['durationSec'] as num?)?.toInt() ?? 30,
      iconColor: j['iconColor'] is num ? Color((j['iconColor'] as num).toInt()) : AppColors.accent,
      enabled: (j['enabled'] as bool?) ?? true,
      valveIndex: (j['valveIndex'] as num?)?.toInt() ?? 1,
      alarms: parsedAlarms,
    );
  }
}
