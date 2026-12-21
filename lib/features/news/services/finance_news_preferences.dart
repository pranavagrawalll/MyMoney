import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FinanceNewsPreferences extends ChangeNotifier {
  FinanceNewsPreferences._();

  static final FinanceNewsPreferences instance = FinanceNewsPreferences._();
  static const String _enabledKey = 'mymoney_finance_news_enabled';

  bool enabled = false;
  bool isLoaded = false;
  String? _accountId;

  Future<void> load({String? accountId}) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    if (isLoaded && _accountId == resolvedAccountId) return;

    final prefs = await SharedPreferences.getInstance();
    final value =
        prefs.getBool(
          AccountStorageService.instance.scopedPrefKey(
            _enabledKey,
            accountId: resolvedAccountId,
          ),
        ) ??
        false;
    _accountId = resolvedAccountId;
    enabled = value;
    isLoaded = true;
    notifyListeners();
  }

  Future<void> setEnabled(bool value, {String? accountId}) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      AccountStorageService.instance.scopedPrefKey(
        _enabledKey,
        accountId: resolvedAccountId,
      ),
      value,
    );
    _accountId = resolvedAccountId;
    isLoaded = true;
    if (enabled == value) return;
    enabled = value;
    notifyListeners();
  }

  Future<Map<String, Object?>> profileSettingsForSync(String accountId) async {
    await load(accountId: accountId);
    return {'finance_news_enabled': enabled};
  }

  Future<void> applyProfileSettings(
    Map<String, dynamic>? settings, {
    required String accountId,
  }) async {
    final value = settings?['finance_news_enabled'];
    if (value is bool) {
      await setEnabled(value, accountId: accountId);
    }
  }
}
