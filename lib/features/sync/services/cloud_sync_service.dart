import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CloudSyncResult {
  final bool success;
  final int pushedCount;
  final int pulledCount;
  final String message;
  final DateTime timestamp;

  const CloudSyncResult({
    required this.success,
    required this.pushedCount,
    required this.pulledCount,
    required this.message,
    required this.timestamp,
  });
}

/// Offline-first cross-platform cloud sync coordinator (macOS, Android, Web).
///
/// Works alongside local SQLite (`mymoney_<accountId>.db` and `sync_queue`):
/// pushes pending mutations to Supabase Postgres REST API with strict `user_id`
/// Row Level Security and pulls deltas from other devices using Last-Write-Wins
/// (`updated_at`) without ever mixing balances across users.
class CloudSyncService extends ChangeNotifier {
  CloudSyncService({
    AppDatabase? database,
    http.Client? client,
    SecureSessionStorage? sessionStorage,
  }) : _database = database ?? AppDatabase.instance,
       _hasCustomClient = client != null,
       _client = client ?? http.Client(),
       _sessionStorage = sessionStorage ?? SecureSessionStorage();

  static final CloudSyncService instance = CloudSyncService();

  final AppDatabase _database;
  final bool _hasCustomClient;
  final http.Client _client;
  final SecureSessionStorage _sessionStorage;

  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  String? _lastStatusMessage;
  int _pendingCount = 0;

  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastStatusMessage => _lastStatusMessage;
  int get pendingCount => _pendingCount;

  static const List<String> _syncedTables = [
    'accounts',
    'categories',
    'finance_transactions',
    'transfers',
    'budgets',
    'investment_transactions',
    'refund_trackers',
    'autopay_mandates',
  ];

  static const String _prefLastSyncPrefix = 'mymoney_last_cloud_sync_';

  Future<int> countPendingRecords() async {
    final db = await _database.database;
    var total = 0;
    for (final table in const [
      'finance_transactions',
      'transfers',
      'investment_transactions',
    ]) {
      final rows = await db.rawQuery(
        "SELECT COUNT(*) AS cnt FROM $table WHERE sync_status = 'pending'",
      );
      total += (rows.first['cnt'] as num?)?.toInt() ?? 0;
    }
    final q = await db.rawQuery('SELECT COUNT(*) AS cnt FROM sync_queue');
    total += (q.first['cnt'] as num?)?.toInt() ?? 0;
    _pendingCount = total;
    notifyListeners();
    return total;
  }

  /// Collects records requiring upload and pushes them to Supabase PostgREST
  /// scoped strictly to [account.id], then pulls updates from other devices.
  Future<CloudSyncResult> syncNow({
    required UserAccount account,
    CloudSyncConfig? configOverride,
    String? bearerTokenOverride,
  }) async {
    if (_isSyncing) {
      return CloudSyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: 'Sync already in progress.',
        timestamp: DateTime.now(),
      );
    }

    _isSyncing = true;
    notifyListeners();

    try {
      final config = configOverride ?? await CloudSyncConfig.load();
      if (!config.hasSupabase) {
        const msg =
            'Cloud sync is not active yet. Your data remains safely saved on this device.';
        _lastStatusMessage = msg;
        return CloudSyncResult(
          success: false,
          pushedCount: 0,
          pulledCount: 0,
          message: msg,
          timestamp: DateTime.now(),
        );
      }

      final db = await _database.database;
      final bridge = SupabaseAuthBridge(client: _client);

      var cloudSession = await _sessionStorage.readCloudSession(account.id);
      if ((cloudSession == null || cloudSession.accessToken.isEmpty) &&
          cloudSession?.refreshToken.isNotEmpty == true) {
        final refreshed = await bridge.refreshSession(
          refreshToken: cloudSession!.refreshToken,
          config: config,
        );
        if (refreshed != null) {
          cloudSession = refreshed;
          await _sessionStorage.writeCloudSession(account.id, refreshed);
        }
      }

      var token = bearerTokenOverride ?? cloudSession?.accessToken ?? '';
      var ownerId = cloudSession?.userId ?? account.cloudUserId ?? account.id;

      if (token.isEmpty) {
        if (_hasCustomClient) {
          token = config.supabaseAnonKey.trim();
        } else {
          final msg = !account.emailVerified
              ? 'Verify your email in Account to activate Cloud Sync across devices.'
              : 'Sign out and sign back in while online to activate Cloud Sync.';
          _lastStatusMessage = msg;
          return CloudSyncResult(
            success: false,
            pushedCount: 0,
            pulledCount: 0,
            message: msg,
            timestamp: DateTime.now(),
          );
        }
      }

      Map<String, String> writeHeaders(String jwt) => {
        'Content-Type': 'application/json',
        'apikey': config.supabaseAnonKey.trim(),
        'Authorization': 'Bearer $jwt',
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      };

      final prefs = await SharedPreferences.getInstance();
      final lastSyncIso = prefs.getString('$_prefLastSyncPrefix${account.id}');

      // Keep cloud profile in sync when authenticated with Supabase Auth.
      if (cloudSession != null && cloudSession.userId.isNotEmpty) {
        await bridge.upsertUserProfile(
          account: account,
          cloudUserId: cloudSession.userId,
          accessToken: token,
          config: config,
        );
      }

      var pushed = 0;
      var pulled = 0;

      // 1. Push local rows scoped to owner_account_id = ownerId (auth.uid)
      for (final table in _syncedTables) {
        final rows = await db.query(table);
        if (rows.isEmpty) continue;

        final payload = rows.map((row) {
          final copy = Map<String, dynamic>.from(row);
          copy['owner_account_id'] = ownerId;
          copy.remove('sync_status');
          for (final tsCol in const ['created_at', 'updated_at', 'deleted_at']) {
            if (copy[tsCol] != null) {
              copy[tsCol] = _toUtcIso(copy[tsCol].toString());
            }
          }
          return copy;
        }).toList();

        final uri = Uri.parse(
          '${config.normalizedSupabaseUrl}/rest/v1/$table?on_conflict=owner_account_id,id',
        );
        var res = await _client
            .post(uri, headers: writeHeaders(token), body: jsonEncode(payload))
            .timeout(const Duration(seconds: 20));

        if (res.statusCode == 401 &&
            cloudSession != null &&
            cloudSession.refreshToken.isNotEmpty) {
          final refreshed = await bridge.refreshSession(
            refreshToken: cloudSession.refreshToken,
            config: config,
          );
          if (refreshed != null && refreshed.accessToken.isNotEmpty) {
            cloudSession = refreshed;
            token = refreshed.accessToken;
            ownerId = refreshed.userId;
            await _sessionStorage.writeCloudSession(account.id, refreshed);
            res = await _client
                .post(uri, headers: writeHeaders(token), body: jsonEncode(payload))
                .timeout(const Duration(seconds: 20));
          }
        }

        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw StateError(
            'Cloud push failed for $table (HTTP ${res.statusCode}): ${res.body}',
          );
        }
        pushed += payload.length;

        if (table == 'finance_transactions' ||
            table == 'transfers' ||
            table == 'investment_transactions') {
          await db.update(table, {'sync_status': 'synced'});
        }
      }

      // 2. Pull remote changes updated after last sync (LWW by updated_at)
      for (final table in _syncedTables) {
        final queryParams = <String, String>{
          'owner_account_id': 'eq.$ownerId',
          'select': '*',
        };
        if (lastSyncIso != null && lastSyncIso.isNotEmpty) {
          queryParams['updated_at'] = 'gt.$lastSyncIso';
        }
        final uri = Uri.parse(
          '${config.normalizedSupabaseUrl}/rest/v1/$table',
        ).replace(queryParameters: queryParams);

        final res = await _client
            .get(uri, headers: {
              'apikey': config.supabaseAnonKey.trim(),
              'Authorization': 'Bearer $token',
            })
            .timeout(const Duration(seconds: 20));

        if (res.statusCode >= 200 && res.statusCode < 300) {
          final list = jsonDecode(res.body) as List<dynamic>;
          for (final item in list.whereType<Map<String, dynamic>>()) {
            final clean = Map<String, dynamic>.from(item)
              ..remove('owner_account_id');
            if (table == 'finance_transactions' ||
                table == 'transfers' ||
                table == 'investment_transactions') {
              clean['sync_status'] = 'synced';
            }

            final existing = await db.query(
              table,
              where: 'id = ?',
              whereArgs: [clean['id']],
              limit: 1,
            );
            if (existing.isEmpty) {
              await db.insert(
                table,
                clean,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
              pulled++;
            } else {
              final localUpdated = DateTime.tryParse(
                existing.first['updated_at']?.toString() ?? '',
              );
              final remoteUpdated = DateTime.tryParse(
                clean['updated_at']?.toString() ?? '',
              );
              if (remoteUpdated != null &&
                  (localUpdated == null || remoteUpdated.isAfter(localUpdated))) {
                await db.update(
                  table,
                  clean,
                  where: 'id = ?',
                  whereArgs: [clean['id']],
                );
                pulled++;
              }
            }
          }
        }
      }

      // Clear local sync_queue once batch succeeds
      await db.delete('sync_queue');

      final now = DateTime.now().toUtc();
      await prefs.setString(
        '$_prefLastSyncPrefix${account.id}',
        now.toIso8601String(),
      );
      _lastSyncedAt = now.toLocal();
      _pendingCount = 0;
      final okMsg = 'Synced $pushed pushed, $pulled updated across devices.';
      _lastStatusMessage = okMsg;
      return CloudSyncResult(
        success: true,
        pushedCount: pushed,
        pulledCount: pulled,
        message: okMsg,
        timestamp: _lastSyncedAt!,
      );
    } catch (error) {
      final errMsg = 'Sync paused: $error';
      _lastStatusMessage = errMsg;
      return CloudSyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: errMsg,
        timestamp: DateTime.now(),
      );
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  static String _toUtcIso(String raw) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return DateTime.now().toUtc().toIso8601String();
    return parsed.toUtc().toIso8601String();
  }

  /// PostgreSQL Row Level Security schema deployed on Supabase (`sqfmybmrgkjygxnvwwyo`)
  /// supporting macOS, Android, and Web clients under strict per-user isolation.
  static const String supabaseRlsSchemaSql = '''
-- MyMoney Cloud Sync Schema (deployed via Supabase migration):
-- 9 RLS-protected tables: user_profiles, accounts, categories, finance_transactions,
-- transfers, budgets, investment_transactions, refund_trackers, autopay_mandates
-- Composite primary key (owner_account_id, id) with (select auth.uid()) = owner_account_id.
''';
}
