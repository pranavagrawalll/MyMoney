import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted preference store for the per-page guided tutorial system.
///
/// - Enabled by default on native platforms (`Android`, `iOS`, `macOS`, `Windows`).
/// - Disabled by default on Web (`kIsWeb`) so first-time web users are not
///   blocked by spotlight overlays; users can toggle tutorials ON anytime from
///   **More** and their explicit choice is persisted.
/// - Skipping a page only disables tutorials for that specific `pageKey`;
///   other pages remain enabled.
/// - Re-enabling the global toggle from **More** turns tutorials back on and
///   clears per-page dismissals so every page guide is available again.
class TutorialPreferences extends ChangeNotifier {
  TutorialPreferences._();

  static final TutorialPreferences instance = TutorialPreferences._();

  static const String _globalEnabledKey = 'mymoney_tutorials_enabled';
  static const String _dismissedPagesKey = 'mymoney_tutorials_dismissed_pages';

  static const String syncGlobalEnabledKey = 'tutorials_enabled';
  static const String syncDismissedPagesKey = 'tutorials_dismissed_pages';

  bool _globalEnabled = !kIsWeb;
  final Set<String> _dismissedPages = <String>{};
  bool isLoaded = false;
  String? _accountId;

  bool get isGlobalEnabled => _globalEnabled;

  Set<String> get dismissedPages => Set<String>.unmodifiable(_dismissedPages);

  int get dismissedCount => _dismissedPages.length;

  /// Whether the guided tutorial for [pageKey] should be shown.
  bool shouldShowForPage(String pageKey) {
    if (pageKey.trim().isEmpty) return false;
    return _globalEnabled && !_dismissedPages.contains(pageKey);
  }

  /// Loads persisted tutorial preferences for the active (or specified) account.
  Future<void> load({
    String? accountId,
    bool force = false,
    bool? isWebOverride,
  }) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    if (!force && isLoaded && _accountId == resolvedAccountId) return;

    final prefs = await SharedPreferences.getInstance();
    final enabledRaw = prefs.getBool(
      AccountStorageService.instance.scopedPrefKey(
        _globalEnabledKey,
        accountId: resolvedAccountId,
      ),
    );
    final dismissedRaw = prefs.getStringList(
      AccountStorageService.instance.scopedPrefKey(
        _dismissedPagesKey,
        accountId: resolvedAccountId,
      ),
    );

    final isWeb = isWebOverride ?? kIsWeb;
    _accountId = resolvedAccountId;
    _globalEnabled = enabledRaw ?? !isWeb;
    _dismissedPages
      ..clear()
      ..addAll(
        (dismissedRaw ?? const <String>[]).where((k) => k.trim().isNotEmpty),
      );
    isLoaded = true;
    notifyListeners();
  }

  /// Toggles tutorials globally.
  ///
  /// When [enabled] is set to `true`, all previously skipped/dismissed pages
  /// are cleared so the user cleanly gets tutorials back across all pages.
  Future<void> setGlobalEnabled(
    bool enabled, {
    String? accountId,
  }) async {
    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    final prefs = await SharedPreferences.getInstance();

    _accountId = resolvedAccountId;
    _globalEnabled = enabled;
    if (enabled) {
      _dismissedPages.clear();
    }
    isLoaded = true;

    await prefs.setBool(
      AccountStorageService.instance.scopedPrefKey(
        _globalEnabledKey,
        accountId: resolvedAccountId,
      ),
      _globalEnabled,
    );
    await prefs.setStringList(
      AccountStorageService.instance.scopedPrefKey(
        _dismissedPagesKey,
        accountId: resolvedAccountId,
      ),
      _dismissedPages.toList()..sort(),
    );
    notifyListeners();
  }

  /// Disables tutorials only for [pageKey]. Other pages remain unaffected.
  Future<void> skipPage(
    String pageKey, {
    String? accountId,
  }) async {
    final key = pageKey.trim();
    if (key.isEmpty) return;

    final resolvedAccountId =
        accountId ?? AccountStorageService.instance.activeAccountId;
    final prefs = await SharedPreferences.getInstance();

    _accountId = resolvedAccountId;
    final changed = _dismissedPages.add(key);
    isLoaded = true;

    if (changed) {
      await prefs.setStringList(
        AccountStorageService.instance.scopedPrefKey(
          _dismissedPagesKey,
          accountId: resolvedAccountId,
        ),
        _dismissedPages.toList()..sort(),
      );
      notifyListeners();
    }
  }

  /// Marks [pageKey] as completed (same persistence semantics as [skipPage] so
  /// completed guides do not reappear on every visit until reset).
  Future<void> completePage(
    String pageKey, {
    String? accountId,
  }) {
    return skipPage(pageKey, accountId: accountId);
  }

  /// Re-enables all page tutorials and clears every per-page dismissal.
  Future<void> resetAllPages({String? accountId}) async {
    await setGlobalEnabled(true, accountId: accountId);
  }

  Future<Map<String, Object?>> profileSettingsForSync(String accountId) async {
    await load(accountId: accountId);
    final sortedDismissed = _dismissedPages.toList()..sort();
    return {
      syncGlobalEnabledKey: _globalEnabled,
      syncDismissedPagesKey: sortedDismissed,
    };
  }

  Future<void> applyProfileSettings(
    Map<String, dynamic>? settings, {
    required String accountId,
  }) async {
    if (settings == null) return;
    final hasEnabled = settings.containsKey(syncGlobalEnabledKey);
    final hasDismissed = settings.containsKey(syncDismissedPagesKey);
    if (!hasEnabled && !hasDismissed) return;

    final prefs = await SharedPreferences.getInstance();
    var changed = false;

    if (hasEnabled && settings[syncGlobalEnabledKey] is bool) {
      final incomingEnabled = settings[syncGlobalEnabledKey] as bool;
      if (_globalEnabled != incomingEnabled || !isLoaded || _accountId != accountId) {
        _globalEnabled = incomingEnabled;
        changed = true;
      }
      await prefs.setBool(
        AccountStorageService.instance.scopedPrefKey(
          _globalEnabledKey,
          accountId: accountId,
        ),
        _globalEnabled,
      );
    }

    if (hasDismissed && settings[syncDismissedPagesKey] is List) {
      final incomingList = (settings[syncDismissedPagesKey] as List)
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
      _dismissedPages
        ..clear()
        ..addAll(incomingList);
      changed = true;
      await prefs.setStringList(
        AccountStorageService.instance.scopedPrefKey(
          _dismissedPagesKey,
          accountId: accountId,
        ),
        _dismissedPages.toList()..sort(),
      );
    }

    _accountId = accountId;
    isLoaded = true;
    if (changed) notifyListeners();
  }
}
