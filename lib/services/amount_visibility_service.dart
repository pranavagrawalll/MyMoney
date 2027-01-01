import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global "Hide Amount" privacy toggle controller.
///
/// When enabled, monetary values across Normal View, Launcher View, headers,
/// balances, summaries, widgets, and transaction lists render as clean,
/// uniform rounded dot glyphs (e.g. `₹•••••`) rather than messy randomized
/// ASCII characters. Optional auth verification protects unhiding when enabled.
class AmountVisibilityService extends ChangeNotifier {
  AmountVisibilityService._();

  static final AmountVisibilityService instance = AmountVisibilityService._();
  static const String _prefKey = 'mymoney_hide_amounts_v1';
  static const String _authPrefKey = 'mymoney_hide_amounts_auth_v1';

  /// Clean, uniform rounded bullet dot used for reference-style masking.
  static const String maskGlyph = '•';

  /// Default uniform masked string (five crisp rounded dots).
  static const String maskedValue = '•••••';

  bool _isHidden = false;
  bool _requireAuthToUnhide = false;
  String? _loadedAccountId;

  bool get isHidden => _isHidden;
  bool get requireAuthToUnhide => _requireAuthToUnhide;

  String _scopedKey(String base, String? accountId) {
    if (accountId != null && accountId.isNotEmpty) {
      return '${base}_$accountId';
    }
    return AccountStorageService.instance.scopedPrefKey(base);
  }

  /// Builds a clean, cohesive, uniform rounded-dot mask of consistent length.
  /// Keeps a clean appearance across KPIs, cards, widgets, and summaries.
  static String buildCleanMask({int length = 5}) {
    final safeLength = length.clamp(4, 8).toInt();
    return maskGlyph * safeLength;
  }

  /// Compatibility alias retained for existing callers; outputs clean uniform
  /// rounded dots rather than randomized ASCII symbols.
  static String buildSpecialMask(
    String seedKey, {
    int length = 5,
    int sessionSeed = 1,
  }) {
    return buildCleanMask(length: length);
  }

  /// Returns a uniform rounded-dot mask token.
  String maskToken(String seedKey, {int length = 5}) =>
      buildCleanMask(length: length);

  /// Generates a clean, uniform masked dot string for a numeric amount.
  String maskForAmount(double amount, {int? length}) {
    return buildCleanMask(length: length ?? 5);
  }

  Future<void> load({String? accountId}) async {
    final key = _scopedKey(_prefKey, accountId);
    final authKey = _scopedKey(_authPrefKey, accountId);
    final prefs = await SharedPreferences.getInstance();
    _loadedAccountId = accountId;
    final stored = prefs.getBool(key) ?? false;
    final storedAuth = prefs.getBool(authKey) ?? false;
    if (stored != _isHidden || storedAuth != _requireAuthToUnhide) {
      _isHidden = stored;
      _requireAuthToUnhide = storedAuth;
      notifyListeners();
    }
  }

  Future<void> setHidden(bool hidden, {String? accountId}) async {
    _isHidden = hidden;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      _scopedKey(_prefKey, accountId ?? _loadedAccountId),
      hidden,
    );
  }

  Future<void> setRequireAuthToUnhide(
    bool requireAuth, {
    String? accountId,
  }) async {
    _requireAuthToUnhide = requireAuth;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      _scopedKey(_authPrefKey, accountId ?? _loadedAccountId),
      requireAuth,
    );
  }

  Future<void> toggle({String? accountId}) =>
      setHidden(!_isHidden, accountId: accountId);

  /// Returns a clean uniform masked glyph string when amounts are hidden,
  /// otherwise [formatted].
  String mask(String formatted, {String currencyPrefix = ''}) {
    if (!_isHidden) return formatted;
    final token = buildCleanMask(length: 5);
    return currencyPrefix.isEmpty ? token : '$currencyPrefix$token';
  }

  @visibleForTesting
  void resetForTesting({
    bool hidden = false,
    bool requireAuthToUnhide = false,
  }) {
    _isHidden = hidden;
    _requireAuthToUnhide = requireAuthToUnhide;
    _loadedAccountId = null;
    notifyListeners();
  }
}
