import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/local_fs.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class VaultDirectoryRef {
  final String path;
  const VaultDirectoryRef(this.path);

  Future<bool> exists() => LocalVaultFs.dirExists(path);
}

class VaultFileRef {
  final String path;
  const VaultFileRef(this.path);

  Future<bool> exists() => LocalVaultFs.fileExists(path);
  Future<String> readAsString() async => (await LocalVaultFs.readFile(path)) ?? '';
  Future<void> writeAsString(String contents) =>
      LocalVaultFs.writeFile(path, contents);
}

/// Manages per-user physical data isolation across macOS, Android, and Web:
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
      await LocalVaultFs.ensureDir(_rootDirectoryOverride!);
      return _rootDirectoryOverride!;
    }
    if (kIsWeb) {
      return 'mymoney_storage';
    }
    try {
      final supportDir = await getApplicationSupportDirectory();
      final root = p.join(supportDir.path, 'mymoney_storage');
      await LocalVaultFs.ensureDir(root);
      return root;
    } on MissingPluginException {
      return _fallbackDatabaseRootPath();
    } catch (_) {
      return _fallbackDatabaseRootPath();
    }
  }

  Future<String> _fallbackDatabaseRootPath() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbRoot = await getDatabasesPath();
    final root = p.join(dbRoot, 'mymoney_storage');
    await LocalVaultFs.ensureDir(root);
    return root;
  }

  Future<VaultDirectoryRef> accountDirectory(String accountId) async {
    final root = await getRootDirectoryPath();
    final dirPath = p.join(root, 'accounts', accountId);
    await LocalVaultFs.ensureDir(dirPath);
    return VaultDirectoryRef(dirPath);
  }

  Future<VaultDirectoryRef> attachmentsDirectory(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final dirPath = p.join(accDir.path, 'attachments');
    await LocalVaultFs.ensureDir(dirPath);
    return VaultDirectoryRef(dirPath);
  }

  Future<VaultDirectoryRef> cacheDirectory(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final dirPath = p.join(accDir.path, 'cache');
    await LocalVaultFs.ensureDir(dirPath);
    return VaultDirectoryRef(dirPath);
  }

  Future<String> databasePathForAccount(String accountId) async {
    if (kIsWeb) {
      return 'mymoney_$accountId.db';
    }
    final accDir = await accountDirectory(accountId);
    return p.join(accDir.path, 'mymoney_$accountId.db');
  }

  Future<VaultFileRef> registryFile() async {
    final root = await getRootDirectoryPath();
    return VaultFileRef(p.join(root, 'accounts_registry.json'));
  }

  Future<Map<String, dynamic>> readAccountSettings(String accountId) async {
    final accDir = await accountDirectory(accountId);
    final raw = await LocalVaultFs.readFile(p.join(accDir.path, 'settings.json'));
    if (raw == null) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> writeAccountSettings(
    String accountId,
    Map<String, dynamic> settings,
  ) async {
    final accDir = await accountDirectory(accountId);
    await LocalVaultFs.writeFile(
      p.join(accDir.path, 'settings.json'),
      jsonEncode(settings),
    );
  }

  /// Permanently removes ONLY [accountId]'s dedicated data directory and its
  /// scoped SharedPreferences keys, leaving all other accounts untouched.
  Future<void> deleteAccountVault(String accountId) async {
    final root = await getRootDirectoryPath();
    final dirPath = p.join(root, 'accounts', accountId);
    await LocalVaultFs.deleteDir(dirPath);

    final prefs = await SharedPreferences.getInstance();
    final scopedPrefix = 'acc_${accountId}_';
    final syncKey = 'mymoney_last_cloud_sync_$accountId';
    final keys = prefs
        .getKeys()
        .where((k) => k.startsWith(scopedPrefix) || k == syncKey)
        .toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  Future<String> legacyDatabasePath() async {
    if (kIsWeb) return 'mymoney.db';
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
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('mymoney_legacy_db_migrated') == true) {
      return false;
    }
    try {
      final legacyPath = await legacyDatabasePath();
      if (!await LocalVaultFs.fileExists(legacyPath)) return false;
      final size = await LocalVaultFs.fileLength(legacyPath);
      return size > 0;
    } catch (_) {
      return false;
    }
  }

  /// Safely copies an existing un-scoped `mymoney.db` (and its legacy
  /// SharedPreferences settings) into [accountId]'s dedicated folder while
  /// keeping a `.legacy_backup` copy untouched so zero user data can be lost.
  Future<bool> migrateLegacyDatabaseToAccount(String accountId) async {
    if (kIsWeb) return false;
    final legacyPath = await legacyDatabasePath();
    if (!await LocalVaultFs.fileExists(legacyPath)) return false;

    await AppDatabase.instance.close();

    final targetDbPath = await databasePathForAccount(accountId);
    if (!await LocalVaultFs.fileExists(targetDbPath)) {
      await LocalVaultFs.copyFile(legacyPath, targetDbPath);
      for (final suffix in ['-wal', '-shm']) {
        final auxPath = '$legacyPath$suffix';
        if (await LocalVaultFs.fileExists(auxPath)) {
          await LocalVaultFs.copyFile(auxPath, '$targetDbPath$suffix');
        }
      }
    }

    final backupPath = '$legacyPath.legacy_backup';
    if (!await LocalVaultFs.fileExists(backupPath)) {
      await LocalVaultFs.copyFile(legacyPath, backupPath);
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
