import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deep-link targets launched from home-screen widgets, desktop widgets,
/// and the Windows system tray menu.
enum WidgetDeepLinkTarget {
  addExpense,
  addIncome,
  addTransfer,
  markets,
  analytics,
  calculator,
}

/// Parsed deep-link route from a `mymoney://` URI.
class WidgetDeepLink {
  final WidgetDeepLinkTarget target;
  final Uri uri;

  const WidgetDeepLink({required this.target, required this.uri});

  static Uri uriFor(WidgetDeepLinkTarget target) => switch (target) {
    WidgetDeepLinkTarget.addExpense => Uri.parse('mymoney://add?type=expense'),
    WidgetDeepLinkTarget.addIncome => Uri.parse('mymoney://add?type=income'),
    WidgetDeepLinkTarget.addTransfer =>
      Uri.parse('mymoney://add?type=transfer'),
    WidgetDeepLinkTarget.markets => Uri.parse('mymoney://markets'),
    WidgetDeepLinkTarget.analytics => Uri.parse('mymoney://analytics'),
    WidgetDeepLinkTarget.calculator => Uri.parse('mymoney://calculator'),
  };

  /// Parses `mymoney://` widget deep links. Returns `null` for unsupported URIs.
  static WidgetDeepLink? parse(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'mymoney') return null;

    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();

    if (host == 'add' || path == '/add') {
      final type = (uri.queryParameters['type'] ?? 'expense').toLowerCase();
      return switch (type) {
        'income' => WidgetDeepLink(
          target: WidgetDeepLinkTarget.addIncome,
          uri: uri,
        ),
        'transfer' => WidgetDeepLink(
          target: WidgetDeepLinkTarget.addTransfer,
          uri: uri,
        ),
        _ => WidgetDeepLink(
          target: WidgetDeepLinkTarget.addExpense,
          uri: uri,
        ),
      };
    }

    if (host == 'markets' || path == '/markets') {
      return WidgetDeepLink(target: WidgetDeepLinkTarget.markets, uri: uri);
    }
    if (host == 'analytics' || path == '/analytics') {
      return WidgetDeepLink(target: WidgetDeepLinkTarget.analytics, uri: uri);
    }
    if (host == 'calculator' || path == '/calculator') {
      return WidgetDeepLink(target: WidgetDeepLinkTarget.calculator, uri: uri);
    }
    return null;
  }
}

class WidgetMarketSymbolOption {
  final String symbol;
  final String label;
  final String subtitle;

  const WidgetMarketSymbolOption({
    required this.symbol,
    required this.label,
    required this.subtitle,
  });
}

class WidgetDailyExpense {
  final String dayLabel;
  final double amount;
  final String dateIso;

  const WidgetDailyExpense({
    required this.dayLabel,
    required this.amount,
    required this.dateIso,
  });

  Map<String, dynamic> toJson() => {
    'dayLabel': dayLabel,
    'amount': amount,
    'dateIso': dateIso,
  };

  factory WidgetDailyExpense.fromJson(Map<String, dynamic> json) =>
      WidgetDailyExpense(
        dayLabel: json['dayLabel']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        dateIso: json['dateIso']?.toString() ?? '',
      );
}

class WidgetMarketRate {
  final String symbol;
  final String label;
  final double price;
  final double? changePercent;
  final String currency;
  final String unit;

  const WidgetMarketRate({
    required this.symbol,
    required this.label,
    required this.price,
    this.changePercent,
    this.currency = 'INR',
    this.unit = '',
  });

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'label': label,
    'price': price,
    'changePercent': changePercent,
    'currency': currency,
    'unit': unit,
  };

  factory WidgetMarketRate.fromJson(Map<String, dynamic> json) =>
      WidgetMarketRate(
        symbol: json['symbol']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        changePercent: (json['changePercent'] as num?)?.toDouble(),
        currency: json['currency']?.toString() ?? 'INR',
        unit: json['unit']?.toString() ?? '',
      );
}

class WidgetTransactionItem {
  final String id;
  final String title;
  final String category;
  final double amount;
  final bool isIncome;
  final bool isTransfer;
  final String dateIso;

  const WidgetTransactionItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.isIncome,
    this.isTransfer = false,
    required this.dateIso,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'amount': amount,
    'isIncome': isIncome,
    'isTransfer': isTransfer,
    'dateIso': dateIso,
  };

  factory WidgetTransactionItem.fromJson(Map<String, dynamic> json) =>
      WidgetTransactionItem(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        category: json['category']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        isIncome: json['isIncome'] == true,
        isTransfer: json['isTransfer'] == true,
        dateIso: json['dateIso']?.toString() ?? '',
      );
}

class WidgetCustomization {
  /// Color theme identifier: 'emerald', 'midnight', 'minimal_white', 'amber', 'ocean'
  final String themeId;

  /// Background style: 'theme', 'visual', or 'gallery'
  final String backgroundStyle;

  /// Visual preset identifier when [backgroundStyle] == 'visual'.
  final String visualPresetId;

  /// Optional local path to a user-selected gallery image.
  final String? backgroundImagePath;

  final bool showMonthlySummary;
  final bool showQuickActions;
  final bool hideBalance;
  final bool compactMode;
  final bool showSparkline;
  final bool requireAuthToUnhide;
  final String cornerStyle; // 'rounded' | 'soft' | 'sharp'
  final String activeWidgetPreset;

  const WidgetCustomization({
    this.themeId = 'emerald',
    this.backgroundStyle = 'theme',
    this.visualPresetId = 'emerald_aurora',
    this.backgroundImagePath,
    this.showMonthlySummary = true,
    this.showQuickActions = true,
    this.hideBalance = false,
    this.compactMode = false,
    this.showSparkline = true,
    this.requireAuthToUnhide = true,
    this.cornerStyle = 'rounded',
    this.activeWidgetPreset = 'quick_balance',
  });

  WidgetCustomization copyWith({
    String? themeId,
    String? backgroundStyle,
    String? visualPresetId,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
    bool? showMonthlySummary,
    bool? showQuickActions,
    bool? hideBalance,
    bool? compactMode,
    bool? showSparkline,
    bool? requireAuthToUnhide,
    String? cornerStyle,
    String? activeWidgetPreset,
  }) => WidgetCustomization(
    themeId: themeId ?? this.themeId,
    backgroundStyle: backgroundStyle ?? this.backgroundStyle,
    visualPresetId: visualPresetId ?? this.visualPresetId,
    backgroundImagePath: clearBackgroundImage
        ? null
        : (backgroundImagePath ?? this.backgroundImagePath),
    showMonthlySummary: showMonthlySummary ?? this.showMonthlySummary,
    showQuickActions: showQuickActions ?? this.showQuickActions,
    hideBalance: hideBalance ?? this.hideBalance,
    compactMode: compactMode ?? this.compactMode,
    showSparkline: showSparkline ?? this.showSparkline,
    requireAuthToUnhide: requireAuthToUnhide ?? this.requireAuthToUnhide,
    cornerStyle: cornerStyle ?? this.cornerStyle,
    activeWidgetPreset: activeWidgetPreset ?? this.activeWidgetPreset,
  );

  Map<String, dynamic> toJson() => {
    'themeId': themeId,
    'backgroundStyle': backgroundStyle,
    'visualPresetId': visualPresetId,
    'backgroundImagePath': backgroundImagePath,
    'showMonthlySummary': showMonthlySummary,
    'showQuickActions': showQuickActions,
    'hideBalance': hideBalance,
    'compactMode': compactMode,
    'showSparkline': showSparkline,
    'requireAuthToUnhide': requireAuthToUnhide,
    'cornerStyle': cornerStyle,
    'activeWidgetPreset': activeWidgetPreset,
  };

  factory WidgetCustomization.fromJson(Map<String, dynamic> json) =>
      WidgetCustomization(
        themeId: json['themeId']?.toString() ?? 'emerald',
        backgroundStyle: json['backgroundStyle']?.toString() ?? 'theme',
        visualPresetId: json['visualPresetId']?.toString() ?? 'emerald_aurora',
        backgroundImagePath: json['backgroundImagePath']?.toString(),
        showMonthlySummary: json['showMonthlySummary'] != false,
        showQuickActions: json['showQuickActions'] != false,
        hideBalance: json['hideBalance'] == true,
        compactMode: json['compactMode'] == true,
        showSparkline: json['showSparkline'] != false,
        requireAuthToUnhide: json['requireAuthToUnhide'] != false,
        cornerStyle: json['cornerStyle']?.toString() ?? 'rounded',
        activeWidgetPreset:
            json['activeWidgetPreset']?.toString() ?? 'quick_balance',
      );
}

class WidgetSnapshot {
  final double totalBalance;
  final double cashBalance;
  final double cardBalance;
  final double upiBalance;
  final double todayIncome;
  final double todayExpense;
  final double monthlyIncome;
  final double monthlyExpense;
  final double netSavings;
  final List<WidgetDailyExpense> dailyExpenses7d;
  final List<WidgetMarketRate> marketRates;
  final List<WidgetTransactionItem> recentTransactions;
  final String currencySymbol;
  final DateTime updatedAt;
  final WidgetCustomization customization;

  const WidgetSnapshot({
    required this.totalBalance,
    this.cashBalance = 0.0,
    this.cardBalance = 0.0,
    this.upiBalance = 0.0,
    this.todayIncome = 0.0,
    this.todayExpense = 0.0,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.netSavings,
    required this.dailyExpenses7d,
    required this.marketRates,
    required this.recentTransactions,
    this.currencySymbol = '₹',
    required this.updatedAt,
    this.customization = const WidgetCustomization(),
  });

  Map<String, dynamic> toJson() => {
    'totalBalance': totalBalance,
    'cashBalance': cashBalance,
    'cardBalance': cardBalance,
    'upiBalance': upiBalance,
    'todayIncome': todayIncome,
    'todayExpense': todayExpense,
    'monthlyIncome': monthlyIncome,
    'monthlyExpense': monthlyExpense,
    'netSavings': netSavings,
    'dailyExpenses7d': dailyExpenses7d.map((e) => e.toJson()).toList(),
    'marketRates': marketRates.map((e) => e.toJson()).toList(),
    'recentTransactions': recentTransactions.map((e) => e.toJson()).toList(),
    'currencySymbol': currencySymbol,
    'updatedAt': updatedAt.toIso8601String(),
    'customization': customization.toJson(),
  };

  String toJsonString() => jsonEncode(toJson());

  factory WidgetSnapshot.fromJson(Map<String, dynamic> json) {
    final dailyRaw = json['dailyExpenses7d'];
    final marketsRaw = json['marketRates'];
    final txRaw = json['recentTransactions'];

    return WidgetSnapshot(
      totalBalance: (json['totalBalance'] as num?)?.toDouble() ?? 0.0,
      cashBalance: (json['cashBalance'] as num?)?.toDouble() ?? 0.0,
      cardBalance: (json['cardBalance'] as num?)?.toDouble() ?? 0.0,
      upiBalance: (json['upiBalance'] as num?)?.toDouble() ?? 0.0,
      todayIncome: (json['todayIncome'] as num?)?.toDouble() ?? 0.0,
      todayExpense: (json['todayExpense'] as num?)?.toDouble() ?? 0.0,
      monthlyIncome: (json['monthlyIncome'] as num?)?.toDouble() ?? 0.0,
      monthlyExpense: (json['monthlyExpense'] as num?)?.toDouble() ?? 0.0,
      netSavings: (json['netSavings'] as num?)?.toDouble() ?? 0.0,
      dailyExpenses7d: dailyRaw is List
          ? dailyRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      WidgetDailyExpense.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      marketRates: marketsRaw is List
          ? marketsRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      WidgetMarketRate.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      recentTransactions: txRaw is List
          ? txRaw
                .whereType<Map>()
                .map(
                  (e) => WidgetTransactionItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      currencySymbol: json['currencySymbol']?.toString() ?? '₹',
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      customization: json['customization'] is Map
          ? WidgetCustomization.fromJson(
              Map<String, dynamic>.from(json['customization'] as Map),
            )
          : const WidgetCustomization(),
    );
  }

  factory WidgetSnapshot.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('WidgetSnapshot JSON must be an object.');
    }
    return WidgetSnapshot.fromJson(decoded);
  }
}

/// Synchronizes live financial & cached market snapshots to Android AppWidgets,
/// iOS/macOS WidgetKit extensions (via `home_widget` App Group storage), and
/// desktop consumers (e.g., Windows System Tray).
class WidgetSyncService {
  WidgetSyncService._();

  static final WidgetSyncService instance = WidgetSyncService._();

  /// App Group ID shared between the main app and the WidgetKit extension.
  /// Update this in Xcode Signing & Capabilities if you change your Team ID / Bundle ID.
  static const String appGroupId = 'group.com.mymoney.widgets';

  /// Storage keys inside HomeWidget / App Group UserDefaults / SharedPreferences.
  static const String keySnapshotJson = 'mymoney_widget_snapshot';
  static const String keyTotalBalance = 'mymoney_widget_total_balance';
  static const String keyCashBalance = 'mymoney_widget_cash_balance';
  static const String keyCardBalance = 'mymoney_widget_card_balance';
  static const String keyUpiBalance = 'mymoney_widget_upi_balance';
  static const String keyTodayIncome = 'mymoney_widget_today_income';
  static const String keyTodayExpense = 'mymoney_widget_today_expense';
  static const String keyMonthlyIncome = 'mymoney_widget_monthly_income';
  static const String keyMonthlyExpense = 'mymoney_widget_monthly_expense';
  static const String keyNetSavings = 'mymoney_widget_net_savings';
  static const String keyUpdatedAt = 'mymoney_widget_updated_at';
  static const String keyCustomizationJson = 'mymoney_widget_customization';
  static const String keyHideAmounts = 'mymoney_widget_hide_amounts';

  /// Preference keys inside Flutter `SharedPreferences`.
  static const String prefAutoSync = 'mymoney_widget_auto_sync';
  static const String prefMarketSymbols = 'mymoney_widget_market_symbols';
  static const String prefLastSyncedAt = 'mymoney_widget_last_synced_at';
  static const String prefLastSnapshot = 'mymoney_widget_last_snapshot_json';
  static const String prefCustomization = 'mymoney_widget_customization_v1';

  /// Native Android AppWidgetProvider class names.
  static const List<String> androidWidgetNames = [
    'QuickBalanceWidgetProvider',
    'MonthlySummaryWidgetProvider',
    'MarketRatesWidgetProvider',
    'RecentTransactionsWidgetProvider',
  ];

  /// Native iOS/macOS WidgetKit `kind` identifiers.
  static const List<String> appleWidgetKinds = [
    'MyMoneyQuickBalanceWidget',
    'MyMoneyMonthlySummaryWidget',
    'MyMoneyMarketRatesWidget',
    'MyMoneyRecentTransactionsWidget',
  ];

  static const List<String> defaultMarketSymbols = [
    'GOLD',
    'SILVER',
    'USDINR',
    'EURINR',
  ];

  static const List<WidgetMarketSymbolOption> availableMarketSymbols = [
    WidgetMarketSymbolOption(
      symbol: 'GOLD',
      label: 'Gold',
      subtitle: 'Cached INR price per gram',
    ),
    WidgetMarketSymbolOption(
      symbol: 'SILVER',
      label: 'Silver',
      subtitle: 'Cached INR price per gram',
    ),
    WidgetMarketSymbolOption(
      symbol: 'USDINR',
      label: 'USD / INR',
      subtitle: 'US Dollar cached FX rate',
    ),
    WidgetMarketSymbolOption(
      symbol: 'EURINR',
      label: 'EUR / INR',
      subtitle: 'Euro cached FX rate',
    ),
    WidgetMarketSymbolOption(
      symbol: 'GBPINR',
      label: 'GBP / INR',
      subtitle: 'British Pound cached FX rate',
    ),
    WidgetMarketSymbolOption(
      symbol: 'AEDINR',
      label: 'AED / INR',
      subtitle: 'UAE Dirham cached FX rate',
    ),
    WidgetMarketSymbolOption(
      symbol: 'SGDINR',
      label: 'SGD / INR',
      subtitle: 'Singapore Dollar cached FX rate',
    ),
    WidgetMarketSymbolOption(
      symbol: 'JPYINR',
      label: 'JPY / INR',
      subtitle: 'Japanese Yen cached FX rate',
    ),
  ];

  final ValueNotifier<WidgetSnapshot?> latestSnapshot =
      ValueNotifier<WidgetSnapshot?>(null);
  final ValueNotifier<WidgetDeepLink?> pendingDeepLinkNotifier =
      ValueNotifier<WidgetDeepLink?>(null);

  @visibleForTesting
  bool? isWebOverride;

  bool get _isWeb => isWebOverride ?? kIsWeb;

  bool _isInitialized = false;
  StreamSubscription<Uri?>? _widgetClickSub;
  WidgetDeepLink? _pendingDeepLink;

  /// Saves a deep link received before auth restoration completes.
  void setPendingDeepLink(WidgetDeepLink link) {
    if (_isWeb) return;
    _pendingDeepLink = link;
    pendingDeepLinkNotifier.value = link;
  }

  /// Returns and clears any queued widget deep link.
  WidgetDeepLink? consumePendingDeepLink() {
    if (_isWeb) return null;
    final next = _pendingDeepLink;
    _pendingDeepLink = null;
    pendingDeepLinkNotifier.value = null;
    return next;
  }

  bool get _supportsHomeWidget {
    if (_isWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  Future<void> initialize({
    required void Function(WidgetDeepLink link) onDeepLink,
  }) async {
    if (_isWeb) return;
    if (!_isInitialized) {
      _isInitialized = true;
      if (_supportsHomeWidget) {
        try {
          await HomeWidget.setAppGroupId(appGroupId);
        } catch (error) {
          debugPrint('WidgetSyncService setAppGroupId skipped: $error');
        }
      }
      await _hydrateLatestSnapshot();
    }

    if (!_supportsHomeWidget) return;

    await _widgetClickSub?.cancel();
    try {
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      final initialLink = WidgetDeepLink.parse(initialUri);
      if (initialLink != null) {
        onDeepLink(initialLink);
      }
    } catch (error) {
      debugPrint('WidgetSyncService initial launch URI check skipped: $error');
    }

    try {
      _widgetClickSub = HomeWidget.widgetClicked.listen(
        (uri) {
          final link = WidgetDeepLink.parse(uri);
          if (link != null) {
            onDeepLink(link);
          }
        },
        onError: (Object error) {
          debugPrint('WidgetSyncService widgetClicked stream skipped: $error');
        },
      );
    } catch (error) {
      debugPrint('WidgetSyncService widgetClicked listener skipped: $error');
    }
  }

  Future<void> disposeListeners() async {
    await _widgetClickSub?.cancel();
    _widgetClickSub = null;
  }

  Future<void> _hydrateLatestSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefLastSnapshot);
      if (raw != null && raw.isNotEmpty) {
        latestSnapshot.value = WidgetSnapshot.fromJsonString(raw);
      }
    } catch (error) {
      debugPrint('WidgetSyncService hydrate error: $error');
    }
  }

  Future<bool> isAutoSyncEnabled() async {
    if (_isWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefAutoSync) ?? true;
  }

  Future<void> setAutoSyncEnabled(bool enabled) async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefAutoSync, enabled);
  }

  Future<List<String>> getSelectedMarketSymbols() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(prefMarketSymbols);
    if (saved == null || saved.isEmpty) {
      return List<String>.from(defaultMarketSymbols);
    }
    return saved;
  }

  Future<void> setSelectedMarketSymbols(List<String> symbols) async {
    if (_isWeb) return;
    final cleaned = symbols
        .map((s) => s.trim().toUpperCase())
        .where((s) => s.isNotEmpty)
        .toSet()
        .take(4)
        .toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      prefMarketSymbols,
      cleaned.isEmpty ? defaultMarketSymbols : cleaned,
    );
  }

  Future<WidgetCustomization> getCustomization() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefCustomization);
    if (raw == null || raw.isEmpty) return const WidgetCustomization();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WidgetCustomization.fromJson(decoded);
      }
    } catch (_) {
      // Fall back cleanly to default emerald theme.
    }
    return const WidgetCustomization();
  }

  Future<void> saveCustomization(
    WidgetCustomization customization, {
    bool syncAppPrivacy = false,
  }) async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(customization.toJson());
    await prefs.setString(prefCustomization, jsonString);
    if (syncAppPrivacy &&
        AmountVisibilityService.instance.isHidden !=
            customization.hideBalance) {
      await AmountVisibilityService.instance.setHidden(
        customization.hideBalance,
      );
    }
    if (_supportsHomeWidget) {
      try {
        await Future.wait([
          HomeWidget.saveWidgetData<String>(keyCustomizationJson, jsonString),
          HomeWidget.saveWidgetData<bool>(
            keyHideAmounts,
            customization.hideBalance,
          ),
        ]);
        await _reloadNativeWidgets();
      } catch (error) {
        debugPrint('WidgetSyncService customization push skipped: $error');
      }
    }
  }

  /// Pushes the app's privacy/hide-amounts preference directly to home-screen
  /// widgets without needing a full ledger reload.
  Future<void> syncPrivacyState(bool isHidden) async {
    if (_isWeb) return;
    final current = await getCustomization();
    if (current.hideBalance == isHidden &&
        latestSnapshot.value?.customization.hideBalance == isHidden) {
      return;
    }
    final next = current.copyWith(hideBalance: isHidden);
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(next.toJson());
    await prefs.setString(prefCustomization, jsonString);

    final prevSnapshot = latestSnapshot.value;
    if (prevSnapshot != null) {
      final updatedSnapshot = WidgetSnapshot(
        totalBalance: prevSnapshot.totalBalance,
        cashBalance: prevSnapshot.cashBalance,
        cardBalance: prevSnapshot.cardBalance,
        upiBalance: prevSnapshot.upiBalance,
        todayIncome: prevSnapshot.todayIncome,
        todayExpense: prevSnapshot.todayExpense,
        monthlyIncome: prevSnapshot.monthlyIncome,
        monthlyExpense: prevSnapshot.monthlyExpense,
        netSavings: prevSnapshot.netSavings,
        dailyExpenses7d: prevSnapshot.dailyExpenses7d,
        marketRates: prevSnapshot.marketRates,
        recentTransactions: prevSnapshot.recentTransactions,
        currencySymbol: prevSnapshot.currencySymbol,
        updatedAt: prevSnapshot.updatedAt,
        customization: next,
      );
      latestSnapshot.value = updatedSnapshot;
      await prefs.setString(prefLastSnapshot, updatedSnapshot.toJsonString());
    }

    if (_supportsHomeWidget) {
      try {
        await Future.wait([
          HomeWidget.saveWidgetData<String>(keyCustomizationJson, jsonString),
          HomeWidget.saveWidgetData<bool>(keyHideAmounts, isHidden),
        ]);
        await _reloadNativeWidgets();
      } catch (error) {
        debugPrint('WidgetSyncService privacy sync skipped: $error');
      }
    }
  }

  /// Reads the widget's privacy toggle state on app resume so tapping the eye
  /// button directly on a home-screen widget syncs back into the app.
  Future<bool?> pullPrivacyFromWidgetIfChanged() async {
    if (!_supportsHomeWidget) return null;
    try {
      final raw = await HomeWidget.getWidgetData<String>(keyCustomizationJson);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final widgetHidden = decoded['hideBalance'] == true;
      final current = await getCustomization();
      final prefs = await SharedPreferences.getInstance();
      if (current.hideBalance != widgetHidden) {
        final next = current.copyWith(hideBalance: widgetHidden);
        await prefs.setString(prefCustomization, jsonEncode(next.toJson()));
      }
      if (AmountVisibilityService.instance.isHidden != widgetHidden) {
        await AmountVisibilityService.instance.setHidden(widgetHidden);
      }
      return widgetHidden;
    } catch (error) {
      debugPrint('WidgetSyncService pullPrivacy skipped: $error');
      return null;
    }
  }

  Future<void> _reloadNativeWidgets() async {
    if (Platform.isAndroid) {
      for (final androidName in androidWidgetNames) {
        await HomeWidget.updateWidget(androidName: androidName);
      }
    } else if (Platform.isIOS || Platform.isMacOS) {
      for (final kind in appleWidgetKinds) {
        await HomeWidget.updateWidget(iOSName: kind, name: kind);
      }
    }
  }

  Future<DateTime?> getLastSyncedAt() async {
    if (_isWeb) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefLastSyncedAt);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Builds a pure [WidgetSnapshot] from in-memory accounting totals,
  /// transactions, and cached market rates.
  /// Total Balance strictly reflects Cash + Card + UPI (never investments).
  static WidgetSnapshot buildSnapshot({
    required double totalBalance,
    double cashBalance = 0.0,
    double cardBalance = 0.0,
    double upiBalance = 0.0,
    required double monthlyIncome,
    required double monthlyExpense,
    required List<Transaction> transactions,
    required List<WidgetMarketRate> marketRates,
    String currencySymbol = '₹',
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final dailyTotals = <DateTime, double>{};
    for (var offset = 6; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      dailyTotals[day] = 0.0;
    }

    var todayIncome = 0.0;
    var todayExpense = 0.0;
    for (final tx in transactions) {
      if (tx.isTransfer || tx.isLending || tx.isSafekeeping) continue;
      final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (day == today) {
        if (tx.isIncome && !tx.isInvestment) {
          todayIncome += tx.amount;
        } else if (!tx.isIncome) {
          todayExpense += tx.amount;
        }
      }
      if (tx.isIncome) continue;
      if (dailyTotals.containsKey(day)) {
        dailyTotals[day] = (dailyTotals[day] ?? 0.0) + tx.amount;
      }
    }

    final dailyExpenses7d = dailyTotals.entries
        .map(
          (entry) => WidgetDailyExpense(
            dayLabel: weekdayLabels[entry.key.weekday - 1],
            amount: entry.value,
            dateIso: entry.key.toIso8601String(),
          ),
        )
        .toList();

    final sortedRecent = List<Transaction>.from(
      transactions.where((tx) => tx.isVisibleOnHome),
    )..sort((a, b) => b.date.compareTo(a.date));

    final recentItems = sortedRecent
        .take(4)
        .map(
          (tx) => WidgetTransactionItem(
            id: tx.id,
            title: tx.title,
            category: tx.category,
            amount: tx.amount,
            isIncome: tx.isIncome,
            isTransfer: tx.isTransfer,
            dateIso: tx.date.toIso8601String(),
          ),
        )
        .toList();

    return WidgetSnapshot(
      totalBalance: totalBalance,
      cashBalance: cashBalance,
      cardBalance: cardBalance,
      upiBalance: upiBalance,
      todayIncome: todayIncome,
      todayExpense: todayExpense,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      netSavings: monthlyIncome - monthlyExpense,
      dailyExpenses7d: dailyExpenses7d,
      marketRates: marketRates.take(4).toList(),
      recentTransactions: recentItems,
      currencySymbol: currencySymbol,
      updatedAt: current,
    );
  }

  /// Loads cached market rates ONLY from local SQLite / SharedPreferences cache.
  /// Never invents synthetic or estimated prices.
  Future<List<WidgetMarketRate>> loadCachedMarketRates({
    List<String>? symbols,
  }) async {
    final selected =
        symbols ?? await getSelectedMarketSymbols();
    final selectedUpper = selected.map((s) => s.toUpperCase()).toList();
    final resultBySymbol = <String, WidgetMarketRate>{};

    // 1. Cached Gold/Silver prices from SQLite `investment_price_cache`
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.query(
        'investment_price_cache',
        where: "asset_type IN ('Gold', 'Silver')",
        orderBy: 'fetched_at DESC',
      );
      for (final row in rows) {
        final assetType = (row['asset_type']?.toString() ?? '').toUpperCase();
        if (assetType != 'GOLD' && assetType != 'SILVER') continue;
        if (!selectedUpper.contains(assetType)) continue;
        if (resultBySymbol.containsKey(assetType)) continue;
        final price = (row['price'] as num?)?.toDouble();
        if (price == null || !price.isFinite || price <= 0) continue;
        resultBySymbol[assetType] = WidgetMarketRate(
          symbol: assetType,
          label: assetType == 'GOLD' ? 'Gold' : 'Silver',
          price: price,
          changePercent: null,
          currency: row['currency']?.toString() ?? 'INR',
          unit: row['price_unit']?.toString() ?? 'g',
        );
      }
    } catch (error) {
      debugPrint('WidgetSyncService market DB cache read skipped: $error');
    }

    // 2. Cached FX rates from `CurrencyExchangeService` SharedPreferences cache
    final fxService = CurrencyExchangeService();
    try {
      final cachedInr = await fxService.loadCachedRates(baseCurrency: 'INR');
      if (cachedInr != null) {
        for (final sym in selectedUpper) {
          if (!sym.endsWith('INR') || sym.length != 6) continue;
          if (resultBySymbol.containsKey(sym)) continue;
          final foreign = sym.substring(0, 3);
          final perInr = cachedInr.rateFor(foreign);
          if (perInr != null && perInr > 0) {
            final inrPerUnit = 1.0 / perInr;
            resultBySymbol[sym] = WidgetMarketRate(
              symbol: sym,
              label: '$foreign/INR',
              price: inrPerUnit,
              changePercent: null,
              currency: 'INR',
              unit: '',
            );
          }
        }
      }
    } catch (error) {
      debugPrint('WidgetSyncService FX cache read skipped: $error');
    } finally {
      fxService.close();
    }

    // Preserve user selection order
    return [
      for (final sym in selectedUpper)
        if (resultBySymbol.containsKey(sym)) resultBySymbol[sym]!,
    ];
  }

  /// Pushes a live snapshot to SharedPreferences, HomeWidget (Android/iOS/macOS),
  /// and notifies listeners (in-app preview / Windows tray).
  Future<WidgetSnapshot?> sync({
    required double totalBalance,
    double cashBalance = 0.0,
    double cardBalance = 0.0,
    double upiBalance = 0.0,
    required double monthlyIncome,
    required double monthlyExpense,
    required List<Transaction> transactions,
    List<WidgetMarketRate>? marketRates,
    bool force = false,
  }) async {
    if (_isWeb) return null;
    if (!force && !await isAutoSyncEnabled()) {
      return latestSnapshot.value;
    }

    final resolvedMarkets = marketRates ?? await loadCachedMarketRates();
    final savedCustomization = await getCustomization();
    final customization = savedCustomization.copyWith(
      hideBalance: AmountVisibilityService.instance.isHidden,
    );
    final baseSnapshot = buildSnapshot(
      totalBalance: totalBalance,
      cashBalance: cashBalance,
      cardBalance: cardBalance,
      upiBalance: upiBalance,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      transactions: transactions,
      marketRates: resolvedMarkets,
    );
    final snapshot = WidgetSnapshot(
      totalBalance: baseSnapshot.totalBalance,
      cashBalance: baseSnapshot.cashBalance,
      cardBalance: baseSnapshot.cardBalance,
      upiBalance: baseSnapshot.upiBalance,
      todayIncome: baseSnapshot.todayIncome,
      todayExpense: baseSnapshot.todayExpense,
      monthlyIncome: baseSnapshot.monthlyIncome,
      monthlyExpense: baseSnapshot.monthlyExpense,
      netSavings: baseSnapshot.netSavings,
      dailyExpenses7d: baseSnapshot.dailyExpenses7d,
      marketRates: baseSnapshot.marketRates,
      recentTransactions: baseSnapshot.recentTransactions,
      currencySymbol: baseSnapshot.currencySymbol,
      updatedAt: baseSnapshot.updatedAt,
      customization: customization,
    );

    final jsonString = snapshot.toJsonString();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefCustomization, jsonEncode(customization.toJson()));
    await prefs.setString(prefLastSnapshot, jsonString);
    await prefs.setString(prefLastSyncedAt, snapshot.updatedAt.toIso8601String());
    latestSnapshot.value = snapshot;

    if (_supportsHomeWidget) {
      await _pushToHomeWidget(snapshot, jsonString);
    }

    return snapshot;
  }

  Future<void> _pushToHomeWidget(
    WidgetSnapshot snapshot,
    String jsonString,
  ) async {
    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>(keySnapshotJson, jsonString),
        HomeWidget.saveWidgetData<String>(
          'saved_templates_json',
          jsonEncode(
            TransactionTemplateService.instance.templates
                .take(6)
                .map((t) => t.toJson())
                .toList(),
          ),
        ),
        HomeWidget.saveWidgetData<double>(
          keyTotalBalance,
          snapshot.totalBalance,
        ),
        HomeWidget.saveWidgetData<double>(
          keyCashBalance,
          snapshot.cashBalance,
        ),
        HomeWidget.saveWidgetData<double>(
          keyCardBalance,
          snapshot.cardBalance,
        ),
        HomeWidget.saveWidgetData<double>(
          keyUpiBalance,
          snapshot.upiBalance,
        ),
        HomeWidget.saveWidgetData<double>(
          keyTodayIncome,
          snapshot.todayIncome,
        ),
        HomeWidget.saveWidgetData<double>(
          keyTodayExpense,
          snapshot.todayExpense,
        ),
        HomeWidget.saveWidgetData<double>(
          keyMonthlyIncome,
          snapshot.monthlyIncome,
        ),
        HomeWidget.saveWidgetData<double>(
          keyMonthlyExpense,
          snapshot.monthlyExpense,
        ),
        HomeWidget.saveWidgetData<double>(keyNetSavings, snapshot.netSavings),
        HomeWidget.saveWidgetData<String>(
          keyUpdatedAt,
          snapshot.updatedAt.toIso8601String(),
        ),
        HomeWidget.saveWidgetData<String>(
          keyCustomizationJson,
          jsonEncode(snapshot.customization.toJson()),
        ),
        HomeWidget.saveWidgetData<bool>(
          keyHideAmounts,
          snapshot.customization.hideBalance,
        ),
      ]);

      await _reloadNativeWidgets();
    } catch (error) {
      debugPrint('WidgetSyncService native push skipped: $error');
    }
  }
}
