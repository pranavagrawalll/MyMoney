import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-switchable tracking mode for the Refund Tracker feature.
enum RefundTrackingMode {
  standard,
  rbiProtection;

  static RefundTrackingMode fromStorageValue(String? raw) {
    if (raw == 'rbi_protection') return RefundTrackingMode.rbiProtection;
    return RefundTrackingMode.standard;
  }

  String get storageValue {
    switch (this) {
      case RefundTrackingMode.standard:
        return 'standard';
      case RefundTrackingMode.rbiProtection:
        return 'rbi_protection';
    }
  }

  bool get isRbiProtection => this == RefundTrackingMode.rbiProtection;
}

/// Persisted preference controlling whether the Refund Tracker runs in
/// Standard Mode (default) or RBI Protection Mode (auto-compensation estimates
/// under RBI/DPSS/2026-27/484).
class RefundModePreferences extends ChangeNotifier {
  RefundModePreferences._();

  static final RefundModePreferences instance = RefundModePreferences._();
  static const String _modeKey = 'mymoney_refund_tracking_mode';
  static const String syncSettingKey = 'refund_tracking_mode';

  RefundTrackingMode mode = RefundTrackingMode.standard;
  bool isLoaded = false;
  String? _accountId;

  bool get isRbiProtectionMode => mode.isRbiProtection;

  Future<void> load({String? accountId}) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    if (isLoaded && _accountId == resolvedAccountId) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(
      AccountStorageService.instance.scopedPrefKey(
        _modeKey,
        accountId: resolvedAccountId,
      ),
    );
    _accountId = resolvedAccountId;
    mode = RefundTrackingMode.fromStorageValue(raw);
    isLoaded = true;
    notifyListeners();
  }

  Future<void> setMode(
    RefundTrackingMode value, {
    String? accountId,
  }) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AccountStorageService.instance.scopedPrefKey(
        _modeKey,
        accountId: resolvedAccountId,
      ),
      value.storageValue,
    );
    _accountId = resolvedAccountId;
    isLoaded = true;
    if (mode == value) return;
    mode = value;
    notifyListeners();
  }

  Future<Map<String, Object?>> profileSettingsForSync(String accountId) async {
    await load(accountId: accountId);
    return {syncSettingKey: mode.storageValue};
  }

  Future<void> applyProfileSettings(
    Map<String, dynamic>? settings, {
    required String accountId,
  }) async {
    final raw = settings?[syncSettingKey];
    if (raw is String &&
        (raw == 'standard' || raw == 'rbi_protection')) {
      await setMode(
        RefundTrackingMode.fromStorageValue(raw),
        accountId: accountId,
      );
    }
  }
}
