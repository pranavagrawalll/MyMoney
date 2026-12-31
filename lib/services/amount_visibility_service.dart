import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global "Hide Amount" privacy toggle controller.
///
/// When enabled, monetary values across Normal View, Launcher View, headers,
/// balances, summaries, and transaction lists render as masked placeholders
/// (`••••`).
class AmountVisibilityService extends ChangeNotifier {
  AmountVisibilityService._();

  static final AmountVisibilityService instance = AmountVisibilityService._();
  static const String _prefKey = 'mymoney_hide_amounts_v1';
  static const String maskedValue = '••••';

  bool _isHidden = false;
  String? _loadedAccountId;

  bool get isHidden => _isHidden;

  String _scopedKey(String? accountId) {
    if (accountId != null && accountId.isNotEmpty) {
      return '${_prefKey}_$accountId';
    }
    return AccountStorageService.instance.scopedPrefKey(_prefKey);
  }

  Future<void> load({String? accountId}) async {
    final key = _scopedKey(accountId);
    final prefs = await SharedPreferences.getInstance();
    _loadedAccountId = accountId;
    final stored = prefs.getBool(key) ?? false;
    if (stored != _isHidden) {
      _isHidden = stored;
      notifyListeners();
    }
  }

  Future<void> setHidden(bool hidden, {String? accountId}) async {
    _isHidden = hidden;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_scopedKey(accountId ?? _loadedAccountId), hidden);
  }

  Future<void> toggle({String? accountId}) =>
      setHidden(!_isHidden, accountId: accountId);

  /// Returns [maskedValue] when amounts are hidden, otherwise [formatted].
  String mask(String formatted, {String currencyPrefix = ''}) {
    if (!_isHidden) return formatted;
    return currencyPrefix.isEmpty ? maskedValue : '$currencyPrefix$maskedValue';
  }

  @visibleForTesting
  void resetForTesting({bool hidden = false}) {
    _isHidden = hidden;
    _loadedAccountId = null;
    notifyListeners();
  }
}
