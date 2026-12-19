import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Manages per-user physical data isolation on disk:
/// `<root>/accounts/<accountId>/` holds the user's dedicated SQLite database
/// (`mymoney_<accountId>.db`), `settings.json`, `attachments/`, and `cache/`.
class AccountStorageService {
  AccountStorageService._();

  static final AccountStorageService instance = AccountStorageService._();

  static String? _rootDirectoryOverride;
  String? _activeAccountId;

  String? get activeAccountId => _activeAccountId;

  @visibleForTesting
  static void setRootDirectoryForTesting(String? path) {
    _rootDirectoryOverride = path;
  }

  void setActiveAccountId(String? accountId) {
    _activeAccountId = accountId;
  }

  /// Resolves a scoped preference key so different local users never share
  /// theme palettes, sidebar widths, badges, or market cache keys.
  String scopedPrefKey(String baseKey, {String? accountId}) {
    final id = accountId ?? _activeAccountId;
    if (id == null || id.isEmpty) return baseKey;
    return 'acc_${id}_$baseKey';
  }

  Future<String> getRootDirectoryPath() async {
    if (_rootDirectoryOverride != null) {
      await Directory(_rootDirectoryOverride!).create(recursive: true);
      return _rootDirectoryOverride!;
    }
    try {
      final supportDir = await getApplicationSupportDirectory();
      final root = p.join(supportDir.path, 'mymoney_storage');
      await Directory(root).create(recursive: true);
      return root;
    } on MissingPluginException {
      return _fallbackDatabaseRootPath();
    } catch (_) {
      return _fallbackDatabaseRootPath();
    }
  }

  Future<String> _fallbackDatabaseRootPath() async {
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbRoot = await getDatabasesPath();
    final root = p.join(dbRoot, 'mymoney_storage');
    await Directory(root).create(recursive: true);
    return root;
  }

  Future<Directory> accountDirectory(String accountId) async {
    final root = await getRootDirectoryPath();
    final dir = Directory(p.join(root, 'accounts', accountId));
    await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> attachmentsDirectory(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final dir = Directory(p.join(accDir.path, 'attachments'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> cacheDirectory(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final dir = Directory(p.join(accDir.path, 'cache'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<String> databasePathForAccount(String accountId) async {
    final accDir = await accountDirectory(accountId);
    return p.join(accDir.path, 'mymoney_$accountId.db');
  }

  Future<File> registryFile() async {
    final root = await getRootDirectoryPath();
    return File(p.join(root, 'accounts_registry.json'));
  }

  Future<Map<String, dynamic>> readAccountSettings(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final file = File(p.join(accDir.path, 'settings.json'));
    if (!await file.exists()) return {};
    try {
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> writeAccountSettings(
    String accountId,
    Map<String, dynamic> settings,
  ) async {
    final accDir = await accountDirectory(accountId);
    final file = File(p.join(accDir.path, 'settings.json'));
    await file.writeAsString(jsonEncode(settings));
  }

  Future<String> legacyDatabasePath() async {
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbDir = await getDatabasesPath();
    return p.join(dbDir, 'mymoney.db');
  }

  /// Checks whether a pre-existing un-scoped `mymoney.db` has user data and
  /// hasn't been attached to a user account yet.
  Future<bool> hasPendingLegacyDatabase() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('mymoney_legacy_db_migrated') == true) {
      return false;
    }
    try {
      final legacyPath = await legacyDatabasePath();
      final legacyFile = File(legacyPath);
      if (!await legacyFile.exists()) return false;
      final size = await legacyFile.length();
      return size > 0;
    } catch (_) {
      return false;
    }
  }

  /// Safely copies an existing un-scoped `mymoney.db` (and its legacy
  /// SharedPreferences settings) into [accountId]'s dedicated folder while
  /// keeping a `.legacy_backup` copy untouched so zero user data can be lost.
  Future<bool> migrateLegacyDatabaseToAccount(String accountId) async {
    final legacyPath = await legacyDatabasePath();
    final legacyFile = File(legacyPath);
    if (!await legacyFile.exists()) return false;

    await AppDatabase.instance.close();

    final targetDbPath = await databasePathForAccount(accountId);
    final targetDbFile = File(targetDbPath);
    if (!await targetDbFile.exists()) {
      await legacyFile.copy(targetDbPath);
      for (final suffix in ['-wal', '-shm']) {
        final aux = File('$legacyPath$suffix');
        if (await aux.exists()) {
          await aux.copy('$targetDbPath$suffix');
        }
      }
    }

    // Preserve a safety backup of the legacy file before clearing/marking done.
    final backupFile = File('$legacyPath.legacy_backup');
    if (!await backupFile.exists()) {
      await legacyFile.copy(backupFile.path);
    }

    // Copy un-scoped theme/sidebar/trash prefs into the new account scope.
    final prefs = await SharedPreferences.getInstance();
    const keysToCopy = [
      'mymoney_theme_mode',
      'mymoney_global_palette',
      'mymoney_tab_overrides',
      'mymoney_custom_presets',
      'mymoney_active_preset',
      'mymoney_dashboard_layout',
      'mymoney_sidebar_style',
      'mymoney_sidebar_width',
      'mymoney_seen_tx_ids',
      'mymoney_seen_inv_keys',
      'trash_retention_days',
    ];
    for (final k in keysToCopy) {
      final scoped = scopedPrefKey(k, accountId: accountId);
      final strVal = prefs.getString(k);
      if (strVal != null) {
        await prefs.setString(scoped, strVal);
        continue;
      }
      final dblVal = prefs.getDouble(k);
      if (dblVal != null) {
        await prefs.setDouble(scoped, dblVal);
        continue;
      }
      final intVal = prefs.getInt(k);
      if (intVal != null) {
        await prefs.setInt(scoped, intVal);
        continue;
      }
      final listVal = prefs.getStringList(k);
      if (listVal != null) {
        await prefs.setStringList(scoped, listVal);
      }
    }

    await prefs.setBool('mymoney_legacy_db_migrated', true);
    return true;
  }

  Future<void> markLegacyMigrationDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mymoney_legacy_db_migrated', true);
  }
}
