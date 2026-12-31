import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reusable one-tap transaction template (e.g., "Coffee — ₹50").
class TransactionTemplate {
  final String id;
  final String title;
  final double amount;
  final String category;
  final String method;
  final String? accountId;
  final bool isIncome;
  final bool isVisible;
  final DateTime createdAt;

  const TransactionTemplate({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.method,
    this.accountId,
    this.isIncome = false,
    this.isVisible = true,
    required this.createdAt,
  });

  TransactionTemplate copyWith({
    String? id,
    String? title,
    double? amount,
    String? category,
    String? method,
    String? accountId,
    bool clearAccountId = false,
    bool? isIncome,
    bool? isVisible,
    DateTime? createdAt,
  }) => TransactionTemplate(
    id: id ?? this.id,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    category: category ?? this.category,
    method: method ?? this.method,
    accountId: clearAccountId ? null : (accountId ?? this.accountId),
    isIncome: isIncome ?? this.isIncome,
    isVisible: isVisible ?? this.isVisible,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'method': method,
    'accountId': accountId,
    'isIncome': isIncome,
    'isVisible': isVisible,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TransactionTemplate.fromJson(Map<String, dynamic> json) =>
      TransactionTemplate(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        category: json['category']?.toString() ?? 'Other',
        method: json['method']?.toString() ?? 'Cash',
        accountId: json['accountId']?.toString(),
        isIncome: json['isIncome'] == true,
        isVisible: json['isVisible'] != false,
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// Manages saved one-tap transaction templates and visibility toggles per account.
/// Templates appear on the Home dashboard (`Quick add`), on the Launcher Screen,
/// and can be pushed into Home Screen widgets for instant logging using the
/// current local date & time.
class TransactionTemplateService extends ChangeNotifier {
  TransactionTemplateService._();

  static final TransactionTemplateService instance =
      TransactionTemplateService._();

  static const String _prefKey = 'mymoney_tx_templates_v1';
  static const String _showOnLauncherPrefKey =
      'mymoney_tx_templates_show_launcher_v1';
  static const String _showOnHomePrefKey = 'mymoney_tx_templates_show_home_v1';

  List<TransactionTemplate> _templates = [];
  bool _showOnLauncher = true;
  bool _showOnHome = true;
  bool _loaded = false;
  String? _loadedScopeKey;
  int _mutationVersion = 0;

  List<TransactionTemplate> get templates => List.unmodifiable(_templates);
  List<TransactionTemplate> get visibleTemplates =>
      List.unmodifiable(_templates.where((t) => t.isVisible));
  bool get showOnLauncher => _showOnLauncher;
  bool get showOnHome => _showOnHome;
  bool get isLoaded => _loaded;

  String _scopedKey(String baseKey, {String? accountId}) =>
      AccountStorageService.instance.scopedPrefKey(
        baseKey,
        accountId: accountId,
      );

  /// Loads templates only if not yet loaded for the active account scope.
  Future<void> ensureLoaded({String? accountId}) async {
    final targetScopeKey = _scopedKey(_prefKey, accountId: accountId);
    if (_loaded && _loadedScopeKey == targetScopeKey) return;
    await load(accountId: accountId);
  }

  Future<void> load({String? accountId}) async {
    final versionAtStart = _mutationVersion;
    final scopeKey = _scopedKey(_prefKey, accountId: accountId);
    final launcherKey = _scopedKey(_showOnLauncherPrefKey, accountId: accountId);
    final homeKey = _scopedKey(_showOnHomePrefKey, accountId: accountId);

    final prefs = await SharedPreferences.getInstance();
    // Guard against in-flight loads overwriting newer in-memory mutations
    // (e.g. saving a transaction with "Save as quick one-tap template" while
    // _loadFinanceData triggers an overlapping refresh).
    if (_mutationVersion != versionAtStart) {
      return;
    }

    final raw = prefs.getString(scopeKey);
    final loaded = <TransactionTemplate>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded.whereType<Map>()) {
          final tpl = TransactionTemplate.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (tpl.id.isNotEmpty && tpl.title.isNotEmpty && tpl.amount > 0) {
            loaded.add(tpl);
          }
        }
      } catch (_) {}
    }
    _templates = loaded;
    _showOnLauncher = prefs.getBool(launcherKey) ?? true;
    _showOnHome = prefs.getBool(homeKey) ?? true;
    _loaded = true;
    _loadedScopeKey = scopeKey;
    notifyListeners();
  }

  Future<TransactionTemplate> addTemplate({
    required String title,
    required double amount,
    required String category,
    required String method,
    String? accountId,
    bool isIncome = false,
    bool isVisible = true,
  }) async {
    final cleanTitle = InputSanitizer.sanitizeDisplayText(title, maxLength: 60);
    if (cleanTitle.isEmpty) {
      throw ArgumentError('Enter a template name.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Template amount must be greater than zero.');
    }
    final tpl = TransactionTemplate(
      id: 'tpl_${DateTime.now().microsecondsSinceEpoch}',
      title: cleanTitle,
      amount: amount,
      category: category,
      method: method,
      accountId: accountId,
      isIncome: isIncome,
      isVisible: isVisible,
      createdAt: DateTime.now(),
    );
    _mutationVersion++;
    _templates = [tpl, ..._templates];
    _loaded = true;
    _loadedScopeKey = _scopedKey(_prefKey);
    notifyListeners();
    await _persistTemplates();
    return tpl;
  }

  Future<TransactionTemplate> updateTemplate(
    String id, {
    required String title,
    required double amount,
    required String category,
    required String method,
    String? accountId,
    bool clearAccountId = false,
    required bool isIncome,
    bool? isVisible,
  }) async {
    final cleanTitle = InputSanitizer.sanitizeDisplayText(title, maxLength: 60);
    if (cleanTitle.isEmpty) {
      throw ArgumentError('Enter a template name.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Template amount must be greater than zero.');
    }
    final idx = _templates.indexWhere((t) => t.id == id);
    if (idx < 0) {
      throw StateError('Template not found.');
    }
    final updated = _templates[idx].copyWith(
      title: cleanTitle,
      amount: amount,
      category: category,
      method: method,
      accountId: accountId,
      clearAccountId: clearAccountId,
      isIncome: isIncome,
      isVisible: isVisible,
    );
    _mutationVersion++;
    final next = List<TransactionTemplate>.of(_templates);
    next[idx] = updated;
    _templates = next;
    _loaded = true;
    _loadedScopeKey = _scopedKey(_prefKey);
    notifyListeners();
    await _persistTemplates();
    return updated;
  }

  Future<void> setTemplateVisible(String id, bool visible) async {
    final idx = _templates.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    _mutationVersion++;
    final next = List<TransactionTemplate>.of(_templates);
    next[idx] = next[idx].copyWith(isVisible: visible);
    _templates = next;
    notifyListeners();
    await _persistTemplates();
  }

  Future<void> reorderTemplates(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _templates.length) return;
    if (newIndex < 0 || newIndex >= _templates.length || newIndex == oldIndex) {
      return;
    }
    _mutationVersion++;
    final next = List<TransactionTemplate>.of(_templates);
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    _templates = next;
    notifyListeners();
    await _persistTemplates();
  }

  Future<void> deleteTemplate(String id) async {
    _mutationVersion++;
    _templates = _templates.where((t) => t.id != id).toList();
    notifyListeners();
    await _persistTemplates();
  }

  Future<void> restoreTemplate(TransactionTemplate template, {int? index}) async {
    if (_templates.any((t) => t.id == template.id)) return;
    _mutationVersion++;
    final next = List<TransactionTemplate>.of(_templates);
    if (index != null && index >= 0 && index <= next.length) {
      next.insert(index, template);
    } else {
      next.insert(0, template);
    }
    _templates = next;
    notifyListeners();
    await _persistTemplates();
  }

  Future<void> setShowOnLauncher(bool visible) async {
    if (_showOnLauncher == visible && _loaded) return;
    _mutationVersion++;
    _showOnLauncher = visible;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_scopedKey(_showOnLauncherPrefKey), visible);
  }

  Future<void> setShowOnHome(bool visible) async {
    if (_showOnHome == visible && _loaded) return;
    _mutationVersion++;
    _showOnHome = visible;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_scopedKey(_showOnHomePrefKey), visible);
  }

  Future<void> _persistTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _scopedKey(_prefKey),
      jsonEncode(_templates.map((t) => t.toJson()).toList()),
    );
  }

  @visibleForTesting
  void resetForTesting() {
    _mutationVersion++;
    _templates = [];
    _showOnLauncher = true;
    _showOnHome = true;
    _loaded = false;
    _loadedScopeKey = null;
    notifyListeners();
  }
}
