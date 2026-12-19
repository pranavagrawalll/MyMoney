import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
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
  }) : _database = database ?? AppDatabase.instance,
       _client = client ?? http.Client();

  static final CloudSyncService instance = CloudSyncService();

  final AppDatabase _database;
  final http.Client _client;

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
        final msg =
            'Local-only mode: configure free Supabase Sync to sync across macOS, Android & Web.';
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
      final token = bearerTokenOverride ?? config.supabaseAnonKey.trim();
      final headers = {
        'Content-Type': 'application/json',
        'apikey': config.supabaseAnonKey.trim(),
        'Authorization': 'Bearer $token',
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      };

      final prefs = await SharedPreferences.getInstance();
      final lastSyncIso = prefs.getString('$_prefLastSyncPrefix${account.id}');

      var pushed = 0;
      var pulled = 0;

      // 1. Push local rows scoped to owner_account_id = account.id
      for (final table in _syncedTables) {
        final rows = await db.query(table);
        if (rows.isEmpty) continue;

        final payload = rows.map((row) {
          final copy = Map<String, dynamic>.from(row);
          copy['owner_account_id'] = account.id;
          copy.remove('sync_status');
          return copy;
        }).toList();

        final uri = Uri.parse('${config.normalizedSupabaseUrl}/rest/v1/$table');
        final res = await _client
            .post(uri, headers: headers, body: jsonEncode(payload))
            .timeout(const Duration(seconds: 20));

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
          'owner_account_id': 'eq.${account.id}',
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

  /// Ready-to-run PostgreSQL Row Level Security schema for free-tier Supabase
  /// supporting macOS, Android, and Web clients under strict per-user isolation.
  static const String supabaseRlsSchemaSql = '''
-- Run inside your free Supabase SQL Editor to enable cross-platform sync & OTP:
create table if not exists public.accounts (
  id text primary key,
  owner_account_id text not null,
  name text not null,
  type text not null,
  balance double precision not null default 0,
  currency text not null default 'INR',
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz
);

create table if not exists public.finance_transactions (
  id text primary key,
  owner_account_id text not null,
  account_id text,
  title text not null,
  category text not null,
  payment_method text not null,
  amount double precision not null check (amount >= 0),
  is_income integer not null default 0,
  transaction_date text not null,
  description text,
  is_emergency integer not null default 0,
  emergency_reason text,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz
);

create table if not exists public.transfers (
  id text primary key,
  owner_account_id text not null,
  from_account_id text not null,
  to_account_id text not null,
  amount double precision not null check (amount > 0),
  transfer_date text not null,
  description text,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz
);

create table if not exists public.budgets (
  id text primary key,
  owner_account_id text not null,
  name text not null,
  amount double precision not null,
  start_date text not null,
  end_date text not null,
  category_id text,
  budget_scope text not null default 'overall',
  category_name text,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz
);

create table if not exists public.investment_transactions (
  id text primary key,
  owner_account_id text not null,
  asset_type text not null,
  asset_name text not null,
  symbol text,
  purity text,
  account_id text,
  payment_method text not null default 'Cash',
  transaction_type text not null,
  quantity double precision not null,
  quantity_unit text not null default 'unit',
  unit_price double precision not null,
  total_amount double precision not null,
  currency text not null default 'INR',
  transaction_date text not null,
  notes text,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz
);

alter table public.accounts enable row level security;
alter table public.finance_transactions enable row level security;
alter table public.transfers enable row level security;
alter table public.budgets enable row level security;
alter table public.investment_transactions enable row level security;

-- Restrict each authenticated user solely to their own owner_account_id rows:
create policy "owner_isolation_accounts" on public.accounts
  for all using (auth.uid()::text = owner_account_id)
  with check (auth.uid()::text = owner_account_id);
create policy "owner_isolation_tx" on public.finance_transactions
  for all using (auth.uid()::text = owner_account_id)
  with check (auth.uid()::text = owner_account_id);
create policy "owner_isolation_transfers" on public.transfers
  for all using (auth.uid()::text = owner_account_id)
  with check (auth.uid()::text = owner_account_id);
create policy "owner_isolation_budgets" on public.budgets
  for all using (auth.uid()::text = owner_account_id)
  with check (auth.uid()::text = owner_account_id);
create policy "owner_isolation_investments" on public.investment_transactions
  for all using (auth.uid()::text = owner_account_id)
  with check (auth.uid()::text = owner_account_id);
''';
}
