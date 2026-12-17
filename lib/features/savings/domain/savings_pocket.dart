import 'package:flutter/material.dart';

/// Preset icon choices for savings pockets.
enum PocketIconPreset {
  savings('savings', 'Tabungan', Icons.savings_rounded),
  shield('shield', 'Dana Darurat', Icons.health_and_safety_rounded),
  phone('phone', 'Gadget', Icons.smartphone_rounded),
  flight('flight', 'Liburan', Icons.flight_takeoff_rounded),
  home('home', 'Rumah', Icons.home_rounded),
  car('car', 'Kendaraan', Icons.directions_car_rounded),
  school('school', 'Pendidikan', Icons.school_rounded),
  gift('gift', 'Hadiah', Icons.card_giftcard_rounded);

  const PocketIconPreset(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static PocketIconPreset fromKey(String? key) {
    for (final preset in PocketIconPreset.values) {
      if (preset.key == key) return preset;
    }
    return PocketIconPreset.savings;
  }
}

/// Preset accent color choices for savings pockets.
const List<int> pocketColorPresets = [
  0xFF10B981, // Emerald
  0xFF2563EB, // Electric Blue
  0xFFF59E0B, // Amber
  0xFF8B5CF6, // Violet
  0xFFEC4899, // Pink
  0xFF06B6D4, // Cyan
];

@immutable
class SavingsPocket {
  const SavingsPocket({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetAmount,
    this.allocatedAmount = 0,
    this.deadline,
    this.iconKey = 'savings',
    this.colorHex = 0xFF10B981,
    this.isPrimary = false,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final double targetAmount;
  final double allocatedAmount;
  final DateTime? deadline;
  final String iconKey;
  final int colorHex;
  final bool isPrimary;
  final DateTime createdAt;

  PocketIconPreset get iconPreset => PocketIconPreset.fromKey(iconKey);
  Color get accentColor => Color(colorHex);

  double get progressRatio {
    if (targetAmount <= 0) return 0;
    return (allocatedAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get progressPercentage => progressRatio * 100;

  double get remainingAmount =>
      (targetAmount - allocatedAmount).clamp(0.0, double.infinity);

  bool get isCompleted => targetAmount > 0 && allocatedAmount >= targetAmount;

  int? get daysLeft {
    if (deadline == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return deadline!.difference(today).inDays;
  }

  double? get dailyNeeded {
    final days = daysLeft;
    if (days == null || days <= 0 || remainingAmount <= 0) return null;
    return remainingAmount / days;
  }

  factory SavingsPocket.fromJson(Map<String, dynamic> json) {
    return SavingsPocket(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Kantong Tabungan',
      targetAmount: _toDouble(json['target_amount']),
      allocatedAmount: _toDouble(json['allocated_amount']),
      deadline: json['deadline'] != null
          ? DateTime.tryParse(json['deadline'].toString())
          : null,
      iconKey: (json['icon_key'] as String?) ?? 'savings',
      colorHex: (json['color_hex'] as num?)?.toInt() ?? 0xFF10B981,
      isPrimary: json['is_primary'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'target_amount': targetAmount,
      'allocated_amount': allocatedAmount,
      'deadline': deadline?.toIso8601String().split('T').first,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'is_primary': isPrimary,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  SavingsPocket copyWith({
    String? id,
    String? title,
    double? targetAmount,
    double? allocatedAmount,
    DateTime? deadline,
    bool clearDeadline = false,
    String? iconKey,
    int? colorHex,
    bool? isPrimary,
  }) {
    return SavingsPocket(
      id: id ?? this.id,
      userId: userId,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isPrimary: isPrimary ?? this.isPrimary,
      createdAt: createdAt,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
