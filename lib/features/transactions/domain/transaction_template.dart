import 'package:flutter/foundation.dart';
import 'transaction_category.dart';

@immutable
class TransactionTemplate {
  const TransactionTemplate({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.category,
    this.note,
  });

  final String id;
  final String title;
  final TransactionType type;
  final double amount;
  final String category;
  final String? note;

  TransactionCategory get categoryInfo =>
      TransactionCategory.byCode(category, fallbackType: type);

  bool get isSaving => type == TransactionType.saving;

  factory TransactionTemplate.fromJson(Map<String, dynamic> json) {
    return TransactionTemplate(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Template',
      type: TransactionType.fromValue((json['type'] as String?) ?? 'saving'),
      amount: _toDouble(json['amount']),
      category: (json['category'] as String?) ?? 'other',
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type.value,
      'amount': amount,
      'category': category,
      'note': note,
    };
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
