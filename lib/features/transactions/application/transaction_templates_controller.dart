import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/security/secure_storage_service.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_template.dart';

class TransactionTemplatesController
    extends StateNotifier<List<TransactionTemplate>> {
  TransactionTemplatesController(this._storage) : super(const []) {
    unawaited(_load());
  }

  final SecureStorageService _storage;
  static const _uuid = Uuid();

  Future<void> _load() async {
    try {
      final raw =
          await _storage.read(SecureStorageKeys.transactionTemplatesJson);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      state = decoded
          .map((e) => TransactionTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Ignore corrupt cache
    }
  }

  Future<void> _persist(List<TransactionTemplate> items) async {
    try {
      await _storage.write(
        SecureStorageKeys.transactionTemplatesJson,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort local persistence
    }
  }

  Future<void> addTemplate({
    required String title,
    required TransactionType type,
    required double amount,
    required String category,
    String? note,
  }) async {
    final created = TransactionTemplate(
      id: _uuid.v4(),
      title: title.trim(),
      type: type,
      amount: amount,
      category: category,
      note: note,
    );
    final next = [created, ...state];
    state = next;
    await _persist(next);
  }

  Future<void> deleteTemplate(String id) async {
    final next = state.where((t) => t.id != id).toList();
    state = next;
    await _persist(next);
  }
}

final transactionTemplatesControllerProvider = StateNotifierProvider<
    TransactionTemplatesController, List<TransactionTemplate>>((ref) {
  return TransactionTemplatesController(ref.watch(secureStorageProvider));
});
