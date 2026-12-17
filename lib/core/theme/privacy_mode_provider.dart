import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_provider.dart';

const _privacyModeKey = 'balance_privacy_mode';

class PrivacyModeNotifier extends StateNotifier<bool> {
  PrivacyModeNotifier(this._prefs)
      : super(_prefs.getBool(_privacyModeKey) ?? false);

  final SharedPreferences _prefs;

  Future<void> toggle() async {
    final next = !state;
    state = next;
    await _prefs.setBool(_privacyModeKey, next);
  }
}

final balancePrivacyProvider =
    StateNotifierProvider<PrivacyModeNotifier, bool>((ref) {
  return PrivacyModeNotifier(ref.watch(sharedPreferencesProvider));
});
