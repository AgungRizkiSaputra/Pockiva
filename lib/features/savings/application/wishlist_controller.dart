import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/security/secure_storage_service.dart';
import '../domain/wishlist_item.dart';

class WishlistController extends StateNotifier<List<WishlistItem>> {
  WishlistController(this._storage) : super(const []) {
    unawaited(_load());
  }

  final SecureStorageService _storage;
  static const _uuid = Uuid();

  Future<void> _load() async {
    try {
      final raw = await _storage.read(SecureStorageKeys.wishlistItemsJson);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      state = decoded
          .map((e) => WishlistItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Ignore corrupt cache
    }
  }

  Future<void> _persist(List<WishlistItem> items) async {
    try {
      await _storage.write(
        SecureStorageKeys.wishlistItemsJson,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort local persistence
    }
  }

  Future<void> addItem({
    required String title,
    required double price,
    WishlistPriority priority = WishlistPriority.medium,
    String? note,
  }) async {
    final created = WishlistItem(
      id: _uuid.v4(),
      title: title.trim(),
      price: price,
      priority: priority,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      createdAt: DateTime.now(),
    );
    final next = [created, ...state];
    state = next;
    await _persist(next);
  }

  Future<void> updateItem(WishlistItem updated) async {
    final next = [
      for (final item in state) item.id == updated.id ? updated : item,
    ];
    state = next;
    await _persist(next);
  }

  Future<void> togglePurchased(String id) async {
    final next = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(isPurchased: !item.isPurchased)
        else
          item,
    ];
    state = next;
    await _persist(next);
  }

  Future<void> deleteItem(String id) async {
    final next = state.where((e) => e.id != id).toList();
    state = next;
    await _persist(next);
  }
}

final wishlistControllerProvider =
    StateNotifierProvider<WishlistController, List<WishlistItem>>((ref) {
  return WishlistController(ref.watch(secureStorageProvider));
});
