import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Customizable transaction category with color, icon, and visibility metadata.
class AppCategoryItem {
  final String id;
  final String name;
  final String type; // 'expense', 'income', or 'both'
  final Color color;
  final IconData icon;
  final int iconCodePoint;
  final bool isCustom;
  final bool isHidden;

  const AppCategoryItem({
    required this.id,
    required this.name,
    this.type = 'both',
    required this.color,
    required this.icon,
    required this.iconCodePoint,
    this.isCustom = false,
    this.isHidden = false,
  });

  String get colorHex =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

  AppCategoryItem copyWith({
    String? name,
    String? type,
    Color? color,
    IconData? icon,
    int? iconCodePoint,
    bool? isCustom,
    bool? isHidden,
  }) => AppCategoryItem(
    id: id,
    name: name ?? this.name,
    type: type ?? this.type,
    color: color ?? this.color,
    icon: icon ?? this.icon,
    iconCodePoint: iconCodePoint ?? this.iconCodePoint,
    isCustom: isCustom ?? this.isCustom,
    isHidden: isHidden ?? this.isHidden,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'color': color.toARGB32(),
    'icon': iconCodePoint,
    'isCustom': isCustom,
    'isHidden': isHidden,
  };

  factory AppCategoryItem.fromJson(Map<String, dynamic> json) {
    final codePoint =
        (json['icon'] as num?)?.toInt() ?? Icons.category_rounded.codePoint;
    return AppCategoryItem(
      id: json['id']?.toString() ?? 'cat_custom',
      name: json['name']?.toString() ?? 'Other',
      type: json['type']?.toString() ?? 'both',
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF64748B),
      icon: CustomCategoryService.iconForCodePoint(codePoint),
      iconCodePoint: codePoint,
      isCustom: json['isCustom'] == true,
      isHidden: json['isHidden'] == true,
    );
  }
}

/// Manages customizable multicolour categories for Add Transaction and ledger
/// filtering. Syncs custom categories to SQLite `categories` table (for cloud
/// sync) and persists visibility overrides per account in SharedPreferences.
class CustomCategoryService extends ChangeNotifier {
  CustomCategoryService._();

  static final CustomCategoryService instance = CustomCategoryService._();
  static const String _hiddenPrefKey = 'mymoney_hidden_categories_v1';
  static const String _customPrefKey = 'mymoney_custom_categories_v1';

  /// Curated palette for quick multicolour category customization.
  static const List<Color> selectableColors = [
    Color(0xFFEF4444), // Red
    Color(0xFFF97316), // Orange
    Color(0xFFF59E0B), // Amber
    Color(0xFFEAB308), // Yellow
    Color(0xFF84CC16), // Lime
    Color(0xFF10B981), // Emerald
    Color(0xFF14B8A6), // Teal
    Color(0xFF06B6D4), // Cyan
    Color(0xFF3B82F6), // Blue
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Violet
    Color(0xFFA855F7), // Purple
    Color(0xFFEC4899), // Pink
    Color(0xFFF43F5E), // Rose
    Color(0xFF78716C), // Warm Grey
    Color(0xFF475569), // Slate
  ];

  static final List<IconData> selectableIcons = [
    Icons.restaurant_rounded,
    Icons.local_cafe_rounded,
    Icons.local_grocery_store_rounded,
    Icons.local_gas_station_rounded,
    Icons.directions_car_rounded,
    Icons.flight_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
    Icons.autorenew_rounded,
    Icons.movie_rounded,
    Icons.checkroom_rounded,
    Icons.groups_rounded,
    Icons.school_rounded,
    Icons.favorite_rounded,
    Icons.person_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.business_center_rounded,
    Icons.work_rounded,
    Icons.home_rounded,
    Icons.pets_rounded,
    Icons.fitness_center_rounded,
    Icons.sports_esports_rounded,
    Icons.card_giftcard_rounded,
    Icons.savings_rounded,
    Icons.category_rounded,
  ];

  static IconData iconForCodePoint(int codePoint) {
    for (final icon in selectableIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.category_rounded;
  }

  static final List<AppCategoryItem> defaultCategories = [
    AppCategoryItem(
      id: 'default_food',
      name: 'Food',
      type: 'expense',
      color: const Color(0xFFEF4444),
      icon: Icons.restaurant_rounded,
      iconCodePoint: Icons.restaurant_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_groceries',
      name: 'Groceries',
      type: 'expense',
      color: const Color(0xFF84CC16),
      icon: Icons.local_grocery_store_rounded,
      iconCodePoint: Icons.local_grocery_store_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_fuel',
      name: 'Fuel',
      type: 'expense',
      color: const Color(0xFFF97316),
      icon: Icons.local_gas_station_rounded,
      iconCodePoint: Icons.local_gas_station_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_travel',
      name: 'Travel',
      type: 'expense',
      color: const Color(0xFF06B6D4),
      icon: Icons.directions_car_rounded,
      iconCodePoint: Icons.directions_car_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_shopping',
      name: 'Shopping',
      type: 'expense',
      color: const Color(0xFFEC4899),
      icon: Icons.shopping_bag_rounded,
      iconCodePoint: Icons.shopping_bag_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_bills',
      name: 'Bills',
      type: 'expense',
      color: const Color(0xFF6366F1),
      icon: Icons.receipt_long_rounded,
      iconCodePoint: Icons.receipt_long_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_subscriptions',
      name: 'Subscriptions',
      type: 'expense',
      color: const Color(0xFF8B5CF6),
      icon: Icons.autorenew_rounded,
      iconCodePoint: Icons.autorenew_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_entertainment',
      name: 'Entertainment',
      type: 'expense',
      color: const Color(0xFFA855F7),
      icon: Icons.movie_rounded,
      iconCodePoint: Icons.movie_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_clothing',
      name: 'Clothing',
      type: 'expense',
      color: const Color(0xFFF43F5E),
      icon: Icons.checkroom_rounded,
      iconCodePoint: Icons.checkroom_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_friends',
      name: 'Friends',
      type: 'both',
      color: const Color(0xFF14B8A6),
      icon: Icons.groups_rounded,
      iconCodePoint: Icons.groups_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_education',
      name: 'Education',
      type: 'expense',
      color: const Color(0xFF3B82F6),
      icon: Icons.school_rounded,
      iconCodePoint: Icons.school_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_health',
      name: 'Health',
      type: 'expense',
      color: const Color(0xFF10B981),
      icon: Icons.favorite_rounded,
      iconCodePoint: Icons.favorite_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_personal',
      name: 'Personal',
      type: 'both',
      color: const Color(0xFFEAB308),
      icon: Icons.person_rounded,
      iconCodePoint: Icons.person_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_salary',
      name: 'Salary',
      type: 'income',
      color: const Color(0xFF059669),
      icon: Icons.account_balance_wallet_rounded,
      iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_business',
      name: 'Business',
      type: 'both',
      color: const Color(0xFF0284C7),
      icon: Icons.business_center_rounded,
      iconCodePoint: Icons.business_center_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_work',
      name: 'Work',
      type: 'both',
      color: const Color(0xFF475569),
      icon: Icons.work_rounded,
      iconCodePoint: Icons.work_rounded.codePoint,
    ),
    AppCategoryItem(
      id: 'default_other',
      name: 'Other',
      type: 'both',
      color: const Color(0xFF78716C),
      icon: Icons.category_rounded,
      iconCodePoint: Icons.category_rounded.codePoint,
    ),
  ];

  List<AppCategoryItem> _customCategories = [];
  Set<String> _hiddenNames = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  List<AppCategoryItem> get allCategories {
    final hiddenLower = _hiddenNames.map((e) => e.toLowerCase()).toSet();
    final combined = <AppCategoryItem>[
      for (final d in defaultCategories)
        d.copyWith(isHidden: hiddenLower.contains(d.name.toLowerCase())),
      for (final c in _customCategories)
        c.copyWith(isHidden: hiddenLower.contains(c.name.toLowerCase())),
    ];
    return combined;
  }

  List<AppCategoryItem> visibleCategories({String? forType}) {
    return allCategories.where((c) {
      if (c.isHidden) return false;
      if (forType == null) return true;
      return c.type == 'both' || c.type == forType;
    }).toList();
  }

  AppCategoryItem resolve(String name) {
    final lower = name.trim().toLowerCase();
    for (final item in allCategories) {
      if (item.name.toLowerCase() == lower) return item;
    }
    return AppCategoryItem(
      id: 'resolved_$lower',
      name: name,
      color: const Color(0xFF64748B),
      icon: Icons.category_rounded,
      iconCodePoint: Icons.category_rounded.codePoint,
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final hiddenKey = AccountStorageService.instance.scopedPrefKey(
      _hiddenPrefKey,
    );
    final customKey = AccountStorageService.instance.scopedPrefKey(
      _customPrefKey,
    );
    _hiddenNames = (prefs.getStringList(hiddenKey) ?? const []).toSet();

    final customById = <String, AppCategoryItem>{};
    final rawCustom = prefs.getString(customKey);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        for (final entry in decoded.whereType<Map>()) {
          final item = AppCategoryItem.fromJson(
            Map<String, dynamic>.from(entry),
          );
          customById[item.id] = item;
        }
      } catch (_) {}
    }

    // Also pull custom categories persisted in SQLite (synced across devices).
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.query(
        'categories',
        where: 'deleted_at IS NULL',
        orderBy: 'created_at ASC',
      );
      for (final row in rows) {
        final id = row['id']?.toString() ?? '';
        final name = row['name']?.toString() ?? '';
        if (id.isEmpty || name.isEmpty) continue;
        final isDefaultName = defaultCategories.any(
          (d) => d.name.toLowerCase() == name.toLowerCase(),
        );
        if (isDefaultName) continue;
        final colorVal = _parseColor(row['color']?.toString());
        final iconVal =
            int.tryParse(row['icon']?.toString() ?? '') ??
            Icons.category_rounded.codePoint;
        customById[id] = AppCategoryItem(
          id: id,
          name: name,
          type: row['type']?.toString() ?? 'both',
          color: colorVal,
          icon: iconForCodePoint(iconVal),
          iconCodePoint: iconVal,
          isCustom: true,
        );
      }
    } catch (_) {
      // Safe fallback when database isn't opened yet (e.g. unit tests).
    }

    _customCategories = customById.values.toList();
    _loaded = true;
    notifyListeners();
  }

  static Color _parseColor(String? raw) {
    if (raw == null || raw.isEmpty) return const Color(0xFF064635);
    final hex = raw.replaceFirst('#', '');
    final parsed = int.tryParse(hex, radix: 16);
    if (parsed == null) return const Color(0xFF064635);
    if (hex.length <= 6) return Color(0xFF000000 | parsed);
    return Color(parsed);
  }

  Future<AppCategoryItem> addCategory({
    required String name,
    required Color color,
    required IconData icon,
    String type = 'both',
  }) async {
    final cleanName = InputSanitizer.sanitizeDisplayText(name, maxLength: 30);
    if (cleanName.isEmpty) {
      throw ArgumentError('Enter a valid category name.');
    }
    final duplicate = allCategories.any(
      (c) => c.name.toLowerCase() == cleanName.toLowerCase() && !c.isHidden,
    );
    if (duplicate) {
      throw ArgumentError('Category "$cleanName" already exists.');
    }
    // If a default or existing category was hidden, unhide it instead.
    if (_hiddenNames.any((h) => h.toLowerCase() == cleanName.toLowerCase())) {
      await setHidden(cleanName, false);
      return resolve(cleanName);
    }

    final item = AppCategoryItem(
      id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      type: type,
      color: color,
      icon: icon,
      iconCodePoint: icon.codePoint,
      isCustom: true,
    );
    _customCategories = [..._customCategories, item];
    await _persistCustom();
    await _upsertToDb(item);
    notifyListeners();
    return item;
  }

  Future<void> setHidden(String name, bool hidden) async {
    final lower = name.trim().toLowerCase();
    _hiddenNames.removeWhere((e) => e.toLowerCase() == lower);
    if (hidden) {
      _hiddenNames.add(name.trim());
    }
    final prefs = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_hiddenPrefKey);
    await prefs.setStringList(key, _hiddenNames.toList());
    notifyListeners();
  }

  Future<void> deleteCustomCategory(String id) async {
    final idx = _customCategories.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final removed = _customCategories[idx];
    _customCategories = _customCategories.where((c) => c.id != id).toList();
    _hiddenNames.removeWhere(
      (h) => h.toLowerCase() == removed.name.toLowerCase(),
    );
    await _persistCustom();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      AccountStorageService.instance.scopedPrefKey(_hiddenPrefKey),
      _hiddenNames.toList(),
    );
    try {
      final db = await AppDatabase.instance.database;
      final now = DateTime.now().toUtc().toIso8601String();
      await db.update(
        'categories',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      CloudSyncService.instance.notifyLocalChange();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _persistCustom() async {
    final prefs = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_customPrefKey);
    await prefs.setString(
      key,
      jsonEncode(_customCategories.map((c) => c.toJson()).toList()),
    );
  }

  Future<void> _upsertToDb(AppCategoryItem item) async {
    try {
      final db = await AppDatabase.instance.database;
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert(
        'categories',
        {
          'id': item.id,
          'name': item.name,
          'type': item.type,
          'icon': item.iconCodePoint.toString(),
          'color': item.colorHex,
          'created_at': now,
          'updated_at': now,
          'deleted_at': null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      CloudSyncService.instance.notifyLocalChange();
    } catch (_) {}
  }

  @visibleForTesting
  void resetForTesting() {
    _customCategories = [];
    _hiddenNames = {};
    _loaded = false;
    notifyListeners();
  }
}
