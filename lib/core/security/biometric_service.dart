import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/theme_provider.dart';

const _biometricEnabledKey = 'biometric_unlock_enabled';

class BiometricService {
  BiometricService(this._prefs, [LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final SharedPreferences _prefs;
  final LocalAuthentication _auth;

  bool get isEnabled => _prefs.getBool(_biometricEnabledKey) ?? false;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(_biometricEnabledKey, enabled);
  }

  Future<bool> isSupported() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck || !isSupported) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Tempelkan sidik jari untuk membuka Pockiva',
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

class BiometricEnabledNotifier extends StateNotifier<bool> {
  BiometricEnabledNotifier(this._service) : super(_service.isEnabled);

  final BiometricService _service;

  Future<void> setEnabled(bool value) async {
    await _service.setEnabled(value);
    state = value;
  }
}

final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService(ref.watch(sharedPreferencesProvider));
});

final biometricEnabledProvider =
    StateNotifierProvider<BiometricEnabledNotifier, bool>((ref) {
  return BiometricEnabledNotifier(ref.watch(biometricServiceProvider));
});
