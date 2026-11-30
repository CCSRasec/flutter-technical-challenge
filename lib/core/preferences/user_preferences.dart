import 'package:shared_preferences/shared_preferences.dart';

abstract interface class UserPreferences {
  Future<bool> loadBalanceHidden();

  Future<void> saveBalanceHidden({required bool hidden});
}

/// Preferência de interface, não é dado sensível: não precisa de cofre.
final class SharedPreferencesUserPreferences implements UserPreferences {
  SharedPreferencesUserPreferences(this._preferences);

  static const _balanceHiddenKey = 'balance_hidden';

  final SharedPreferences _preferences;

  @override
  Future<bool> loadBalanceHidden() async =>
      _preferences.getBool(_balanceHiddenKey) ?? false;

  @override
  Future<void> saveBalanceHidden({required bool hidden}) async {
    await _preferences.setBool(_balanceHiddenKey, hidden);
  }
}
