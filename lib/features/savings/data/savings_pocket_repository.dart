import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../core/security/error_mapper.dart';
import '../../../core/security/secure_storage_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/savings_pocket.dart';

abstract class SavingsPocketRepository {
  Future<List<SavingsPocket>> fetchPockets();
  Future<SavingsPocket> createPocket({
    required String title,
    required double targetAmount,
    double allocatedAmount = 0,
    DateTime? deadline,
    String iconKey = 'savings',
    int colorHex = 0xFF10B981,
    bool isPrimary = false,
  });
  Future<SavingsPocket> updatePocket(SavingsPocket pocket);
  Future<void> deletePocket(String id);
}

class SupabaseSavingsPocketRepository implements SavingsPocketRepository {
  SupabaseSavingsPocketRepository(this._client, this._storage);

  final SupabaseClient _client;
  final SecureStorageService _storage;
  static const _uuid = Uuid();

  String? get _uid => _client.auth.currentUser?.id;

  Future<List<SavingsPocket>> _readLocalCache() async {
    try {
      final raw = await _storage.read(SecureStorageKeys.savingsPocketsJson);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => SavingsPocket.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalCache(List<SavingsPocket> pockets) async {
    try {
      await _storage.write(
        SecureStorageKeys.savingsPocketsJson,
        jsonEncode(pockets.map((p) => p.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort local cache write
    }
  }

  @override
  Future<List<SavingsPocket>> fetchPockets() async {
    final uid = _uid;
    if (uid == null) return const [];

    try {
      final rows = await _client
          .from('savings_pockets')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: true)
          .timeout(const Duration(seconds: 6));

      final pockets = (rows as List<dynamic>)
          .map((row) => SavingsPocket.fromJson(row as Map<String, dynamic>))
          .toList();
      await _writeLocalCache(pockets);
      return pockets;
    } catch (e) {
      if (ErrorMapper.isNetworkError(e)) {
        return _readLocalCache();
      }
      throw AppException('POCKETS_FETCH_FAILED', ErrorMapper.toUserMessage(e));
    }
  }

  @override
  Future<SavingsPocket> createPocket({
    required String title,
    required double targetAmount,
    double allocatedAmount = 0,
    DateTime? deadline,
    String iconKey = 'savings',
    int colorHex = 0xFF10B981,
    bool isPrimary = false,
  }) async {
    final uid = _uid;
    if (uid == null) {
      throw const AppException('UNAUTHENTICATED', 'Sesi tidak ditemukan.');
    }

    final id = _uuid.v4();
    final payload = <String, dynamic>{
      'id': id,
      'user_id': uid,
      'title': title.trim(),
      'target_amount': targetAmount,
      'allocated_amount': allocatedAmount,
      'deadline': deadline?.toIso8601String().split('T').first,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'is_primary': isPrimary,
    };

    try {
      final data = await _client
          .from('savings_pockets')
          .insert(payload)
          .select()
          .single()
          .timeout(const Duration(seconds: 8));

      final created = SavingsPocket.fromJson(data);
      final cached = await _readLocalCache();
      await _writeLocalCache([...cached, created]);
      return created;
    } catch (e) {
      throw AppException('POCKET_CREATE_FAILED', ErrorMapper.toUserMessage(e));
    }
  }

  @override
  Future<SavingsPocket> updatePocket(SavingsPocket pocket) async {
    final uid = _uid;
    if (uid == null) {
      throw const AppException('UNAUTHENTICATED', 'Sesi tidak ditemukan.');
    }

    final payload = <String, dynamic>{
      'title': pocket.title.trim(),
      'target_amount': pocket.targetAmount,
      'allocated_amount': pocket.allocatedAmount,
      'deadline': pocket.deadline?.toIso8601String().split('T').first,
      'icon_key': pocket.iconKey,
      'color_hex': pocket.colorHex,
      'is_primary': pocket.isPrimary,
    };

    try {
      final data = await _client
          .from('savings_pockets')
          .update(payload)
          .eq('id', pocket.id)
          .eq('user_id', uid)
          .select()
          .single()
          .timeout(const Duration(seconds: 8));

      final updated = SavingsPocket.fromJson(data);
      final cached = await _readLocalCache();
      await _writeLocalCache([
        for (final item in cached) item.id == updated.id ? updated : item,
      ]);
      return updated;
    } catch (e) {
      throw AppException('POCKET_UPDATE_FAILED', ErrorMapper.toUserMessage(e));
    }
  }

  @override
  Future<void> deletePocket(String id) async {
    final uid = _uid;
    if (uid == null) {
      throw const AppException('UNAUTHENTICATED', 'Sesi tidak ditemukan.');
    }

    try {
      await _client
          .from('savings_pockets')
          .delete()
          .eq('id', id)
          .eq('user_id', uid)
          .timeout(const Duration(seconds: 8));

      final cached = await _readLocalCache();
      await _writeLocalCache(cached.where((p) => p.id != id).toList());
    } catch (e) {
      throw AppException('POCKET_DELETE_FAILED', ErrorMapper.toUserMessage(e));
    }
  }
}

final savingsPocketRepositoryProvider = Provider<SavingsPocketRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return SupabaseSavingsPocketRepository(
    client,
    ref.watch(secureStorageProvider),
  );
});
