import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/error_mapper.dart';
import '../../auth/application/auth_controller.dart';
import '../data/savings_pocket_repository.dart';
import '../domain/savings_pocket.dart';

@immutable
class SavingsPocketsState {
  const SavingsPocketsState({
    this.pockets = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final List<SavingsPocket> pockets;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  double get totalAllocated =>
      pockets.fold<double>(0, (sum, item) => sum + item.allocatedAmount);

  double unallocatedBalance(double totalBalance) =>
      (totalBalance - totalAllocated).clamp(0.0, double.infinity);

  SavingsPocketsState copyWith({
    List<SavingsPocket>? pockets,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SavingsPocketsState(
      pockets: pockets ?? this.pockets,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SavingsPocketsController extends StateNotifier<SavingsPocketsState> {
  SavingsPocketsController({
    required SavingsPocketRepository? repository,
    required AuthControllerState authState,
  })  : _repository = repository,
        _authState = authState,
        super(const SavingsPocketsState()) {
    if (_authState.status == AuthStatus.authenticated) {
      unawaited(refresh());
    }
  }

  final SavingsPocketRepository? _repository;
  final AuthControllerState _authState;

  Future<void> refresh() async {
    final repo = _repository;
    if (repo == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final pockets = await repo.fetchPockets();
      state = state.copyWith(pockets: pockets, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ErrorMapper.toUserMessage(e),
      );
    }
  }

  Future<String?> createPocket({
    required String title,
    required double targetAmount,
    DateTime? deadline,
    String iconKey = 'savings',
    int colorHex = 0xFF10B981,
  }) async {
    final repo = _repository;
    if (repo == null) return 'Backend belum terkonfigurasi.';

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final created = await repo.createPocket(
        title: title,
        targetAmount: targetAmount,
        deadline: deadline,
        iconKey: iconKey,
        colorHex: colorHex,
      );
      state = state.copyWith(
        pockets: [...state.pockets, created],
        isSaving: false,
      );
      return null;
    } catch (e) {
      final msg = ErrorMapper.toUserMessage(e);
      state = state.copyWith(isSaving: false, errorMessage: msg);
      return msg;
    }
  }

  Future<String?> updatePocket(SavingsPocket pocket) async {
    final repo = _repository;
    if (repo == null) return 'Backend belum terkonfigurasi.';

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final updated = await repo.updatePocket(pocket);
      state = state.copyWith(
        pockets: [
          for (final item in state.pockets)
            item.id == updated.id ? updated : item,
        ],
        isSaving: false,
      );
      return null;
    } catch (e) {
      final msg = ErrorMapper.toUserMessage(e);
      state = state.copyWith(isSaving: false, errorMessage: msg);
      return msg;
    }
  }

  Future<String?> allocateFunds({
    required SavingsPocket pocket,
    required double delta,
    required double totalBalance,
  }) async {
    if (delta == 0) return null;

    if (delta > 0) {
      final available = state.unallocatedBalance(totalBalance);
      if (delta > available) {
        return 'Saldo belum dialokasikan tidak mencukupi.';
      }
    } else if (pocket.allocatedAmount + delta < 0) {
      return 'Jumlah penarikan melebihi dana di kantong ini.';
    }

    final nextAmount =
        (pocket.allocatedAmount + delta).clamp(0.0, double.infinity);
    return updatePocket(pocket.copyWith(allocatedAmount: nextAmount));
  }

  Future<String?> deletePocket(String id) async {
    final repo = _repository;
    if (repo == null) return 'Backend belum terkonfigurasi.';

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await repo.deletePocket(id);
      state = state.copyWith(
        pockets: state.pockets.where((p) => p.id != id).toList(),
        isSaving: false,
      );
      return null;
    } catch (e) {
      final msg = ErrorMapper.toUserMessage(e);
      state = state.copyWith(isSaving: false, errorMessage: msg);
      return msg;
    }
  }
}

final savingsPocketsControllerProvider =
    StateNotifierProvider<SavingsPocketsController, SavingsPocketsState>((ref) {
  return SavingsPocketsController(
    repository: ref.watch(savingsPocketRepositoryProvider),
    authState: ref.watch(authControllerProvider),
  );
});
