import 'package:flutter/material.dart';

enum WishlistPriority {
  high('high', 'Prioritas Tinggi', Color(0xFFEF4444)),
  medium('medium', 'Sedang', Color(0xFFF59E0B)),
  low('low', 'Santai', Color(0xFF10B981));

  const WishlistPriority(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  static WishlistPriority fromValue(String? raw) {
    for (final p in WishlistPriority.values) {
      if (p.value == raw) return p;
    }
    return WishlistPriority.medium;
  }
}

@immutable
class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.title,
    required this.price,
    this.priority = WishlistPriority.medium,
    this.note,
    this.isPurchased = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final double price;
  final WishlistPriority priority;
  final String? note;
  final bool isPurchased;
  final DateTime createdAt;

  double affordabilityRatio(double availableBalance) {
    if (price <= 0) return 1.0;
    return (availableBalance / price).clamp(0.0, 1.0);
  }

  double shortage(double availableBalance) =>
      (price - availableBalance).clamp(0.0, double.infinity);

  bool canAfford(double availableBalance) =>
      price > 0 && availableBalance >= price;

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Keinginan',
      price: _toDouble(json['price']),
      priority: WishlistPriority.fromValue(json['priority'] as String?),
      note: json['note'] as String?,
      isPurchased: json['is_purchased'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'price': price,
      'priority': priority.value,
      'note': note,
      'is_purchased': isPurchased,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  WishlistItem copyWith({
    String? title,
    double? price,
    WishlistPriority? priority,
    String? note,
    bool clearNote = false,
    bool? isPurchased,
  }) {
    return WishlistItem(
      id: id,
      title: title ?? this.title,
      price: price ?? this.price,
      priority: priority ?? this.priority,
      note: clearNote ? null : (note ?? this.note),
      isPurchased: isPurchased ?? this.isPurchased,
      createdAt: createdAt,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
