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
}
