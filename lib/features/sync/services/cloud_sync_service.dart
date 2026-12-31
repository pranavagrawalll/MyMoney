import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/database/transaction_deduplication_helper.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/local_fs.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/services/refund_mode_preferences.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        PostgresChangeEvent,
        PostgresChangeFilter,
        PostgresChangeFilterType,
        RealtimeChannel,
        RealtimeClient,
        RealtimeSubscribeStatus;

enum CloudSyncState { idle, syncing, synced, offlineQueued, error }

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
/// - Debounced auto-sync triggered on every local write via [notifyLocalChange].
/// - Bidirectional per-record merge (`id` + `updated_at` LWW + `deleted_at`
///   tombstones) that never overwrites newer remote rows with stale local data.
/// - Processes `sync_queue` permanent deletions on Supabase.
/// - Live cross-device updates via Supabase Realtime `postgres_changes`.
/// - Offline retry queue with exponential backoff and lifecycle flush support.
class CloudSyncService extends ChangeNotifier {
  static const int _pullPageSize = 500;
  static const int _existingRowLookupBatchSize = 400;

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

  UserAccount? _activeAccount;
  CloudSyncConfig? _activeConfigOverride;
  Timer? _debounceTimer;
  Timer? _retryTimer;
  Timer? _periodicSyncTimer;
  bool _pendingResyncAfterCurrent = false;
  bool _hasQueuedChanges = false;
  int _retryAttempt = 0;
  int _consecutiveAutoResyncs = 0;
  DateTime? _lastPushCompletedAt;
  final Set<String> _recentPushedKeys = <String>{};

  RealtimeClient? _realtimeClient;
  RealtimeChannel? _realtimeChannel;
  String? _realtimeOwnerId;
  bool _isRealtimeSubscribed = false;
  bool _realtimeUsingPollingFallback = false;
  bool _loggedRealtimeFallbackNotice = false;
  Timer? _realtimeFallbackTimer;

  bool _isSyncing = false;
  CloudSyncState _syncState = CloudSyncState.idle;
  DateTime? _lastSyncedAt;
  String? _lastStatusMessage;
  int _pendingCount = 0;
  int _dataRevision = 0;
  final Set<String> _pendingRealtimeTables = <String>{};
  final Map<String, String> _lastSyncedRowHashes = <String, String>{};
  int _lastPulledTableCount = 0;
  int _lastSkippedWriteCount = 0;

  bool get isSyncing => _isSyncing;
  CloudSyncState get syncState => _syncState;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastStatusMessage => _lastStatusMessage;
  int get pendingCount => _pendingCount;
  int get dataRevision => _dataRevision;
  bool get isRealtimeConnected => _isRealtimeSubscribed;
  bool get isRealtimeUsingPollingFallback => _realtimeUsingPollingFallback;
  int get lastPulledTableCount => _lastPulledTableCount;
  int get lastSkippedWriteCount => _lastSkippedWriteCount;
  bool get hasPendingAutoSync =>
      _debounceTimer?.isActive == true ||
      _pendingResyncAfterCurrent ||
      _hasQueuedChanges;

  static const Duration defaultDebounceDelay = Duration(milliseconds: 350);
  static const Duration _realtimePullDelay = Duration(milliseconds: 400);
  static const Duration _realtimeEchoSuppressWindow = Duration(seconds: 4);
  static const Duration _realtimeFallbackPollInterval = Duration(seconds: 60);
  static const Duration _fullPullInterval = Duration(minutes: 5);
  static const Duration _incrementalCursorOverlap = Duration(minutes: 2);
  static const int _maxConsecutiveAutoResyncs = 2;
  static const int _deleteBatchSize = 100;
  static const List<Duration> _retryBackoffSteps = [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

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

  static const Map<String, String> _entityTypeToTable = {
    'account': 'accounts',
    'accounts': 'accounts',
    'category': 'categories',
    'categories': 'categories',
    'transaction': 'finance_transactions',
    'finance_transaction': 'finance_transactions',
    'finance_transactions': 'finance_transactions',
    'transfer': 'transfers',
    'transfers': 'transfers',
    'budget': 'budgets',
    'budgets': 'budgets',
    'investment_transaction': 'investment_transactions',
    'investment_transactions': 'investment_transactions',
    'refund': 'refund_trackers',
    'refund_tracker': 'refund_trackers',
    'refund_trackers': 'refund_trackers',
    'autopay': 'autopay_mandates',
    'autopay_mandate': 'autopay_mandates',
    'autopay_mandates': 'autopay_mandates',
  };

  static const Set<String> _localOnlyAccountColumns = {
    'account_nickname',
  };

  static const Set<String> _localOnlyFinanceTransactionColumns = {
    'bill_attachment_path',
    'bill_attachment_name',
    'bill_fingerprint',
    'bill_content_hash',
    'bill_gstin',
    'bill_invoice_number',
    'is_bill_scanned',
    'tags',
    'transaction_nickname',
    'transaction_time',
    'timezone_offset',
  };

  static const Set<String> _localOnlyRefundTrackerColumns = {
    'refund_type',
    'source_transaction_id',
    'expected_eta_date',
    'utr_ref',
    'detection_source',
    'duplicate_group_id',
  };

  static const Map<String, Set<String>> _localOnlyColumnsByTable = {
    'accounts': _localOnlyAccountColumns,
    'finance_transactions': _localOnlyFinanceTransactionColumns,
    'refund_trackers': _localOnlyRefundTrackerColumns,
  };

  static const String _prefLastSyncPrefix = 'mymoney_last_cloud_sync_';
  static const String _prefLastFullSyncPrefix = 'mymoney_last_full_cloud_sync_';

  /// Associates the currently signed-in account with this coordinator so
  /// repository writes can trigger debounced auto-sync automatically.
  void attachActiveAccount(
    UserAccount? account, {
    CloudSyncConfig? configOverride,
  }) {
    if (_activeAccount?.id != account?.id) {
      _debounceTimer?.cancel();
      _retryTimer?.cancel();
      _periodicSyncTimer?.cancel();
      _periodicSyncTimer = null;
      _pendingResyncAfterCurrent = false;
      _hasQueuedChanges = false;
      _retryAttempt = 0;
      _consecutiveAutoResyncs = 0;
      _lastPushCompletedAt = null;
      _recentPushedKeys.clear();
      _syncState = CloudSyncState.idle;
      _lastStatusMessage = null;
      _lastSyncedAt = null;
      _pendingCount = 0;
      _pendingRealtimeTables.clear();
      _lastSyncedRowHashes.clear();
      stopRealtimeSubscription();
    }
    _activeAccount = account;
    _activeConfigOverride = configOverride;
    if (account != null) {
      _startPeriodicSyncTimer();
    }
  }

  /// Starts a reliable periodic sync (default every 5 minutes, admin-configurable)
  /// so devices always converge even if a realtime socket drops silently.
  void _startPeriodicSyncTimer() {
    if (LocalVaultFs.isTestEnvironment) return;
    _periodicSyncTimer?.cancel();
    final mins = AppRemoteConfig.instance.syncIntervalMinutes.clamp(1, 60);
    _periodicSyncTimer = Timer.periodic(Duration(minutes: mins), (_) {
      final target = _activeAccount;
      if (target == null || _isSyncing) return;
      if (!AppRemoteConfig.instance.cloudSyncEnabled) return;
      unawaited(
        syncNow(account: target, configOverride: _activeConfigOverride),
      );
    });
  }

  /// Cancels any scheduled debounce or retry timers without clearing account
  /// state (used when widgets dispose).
  void cancelPendingTimers() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _retryTimer?.cancel();
    _retryTimer = null;
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = null;
  }

  /// Clears active account context and tears down timers and Realtime sockets.
  void detachActiveAccount() {
    _debounceTimer?.cancel();
    _retryTimer?.cancel();
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = null;
    _pendingResyncAfterCurrent = false;
    _hasQueuedChanges = false;
    _retryAttempt = 0;
    _consecutiveAutoResyncs = 0;
    _lastPushCompletedAt = null;
    _recentPushedKeys.clear();
    _activeAccount = null;
    _activeConfigOverride = null;
    _syncState = CloudSyncState.idle;
    _pendingRealtimeTables.clear();
    _lastSyncedRowHashes.clear();
    stopRealtimeSubscription();
  }

  /// Called by local repositories after any SQLite mutation.
  /// Batches rapid writes with a short debounce before pushing to Supabase.
  void notifyLocalChange() {
    final account = _activeAccount;
    if (account == null) return;
    _hasQueuedChanges = true;
    _consecutiveAutoResyncs = 0;
    if (LocalVaultFs.isTestEnvironment && !_hasCustomClient) return;
    scheduleAutoSync(account: account, delay: defaultDebounceDelay);
  }

  /// Schedules a debounced background bidirectional sync.
  /// If a sync is already in flight, marks a follow-up sync to run right after.
  void scheduleAutoSync({
    UserAccount? account,
    CloudSyncConfig? configOverride,
    Duration delay = defaultDebounceDelay,
  }) {
    final target = account ?? _activeAccount;
    if (target == null) return;
    if (account != null) _activeAccount = account;
    if (configOverride != null) _activeConfigOverride = configOverride;
    if (LocalVaultFs.isTestEnvironment && !_hasCustomClient) return;

    _retryTimer?.cancel();
    if (_isSyncing) {
      _pendingResyncAfterCurrent = true;
      return;
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, () {
      _debounceTimer = null;
      final current = _activeAccount;
      if (current == null) return;
      unawaited(
        syncNow(account: current, configOverride: _activeConfigOverride),
      );
    });
  }

  /// Cancels any pending debounce timer and runs an immediate sync so edits
  /// are flushed before app backgrounding or sign-out.
  Future<CloudSyncResult?> flushPendingSync({
    UserAccount? account,
    CloudSyncConfig? configOverride,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _retryTimer?.cancel();
    final target = account ?? _activeAccount;
    if (target == null) return null;
    try {
      return await syncNow(
        account: target,
        configOverride: configOverride ?? _activeConfigOverride,
      ).timeout(timeout);
    } catch (_) {
      return null;
    }
  }

  /// Subscribes to Supabase Realtime `postgres_changes` for the user's tables
  /// so edits on another device trigger an automatic pull + merge within seconds.
  Future<void> startRealtimeSubscription({
    UserAccount? account,
    CloudSyncConfig? configOverride,
  }) async {
    if (LocalVaultFs.isTestEnvironment && !_hasCustomClient) return;
    if (!AppRemoteConfig.instance.cloudSyncEnabled) return;

    final target = account ?? _activeAccount;
    if (target == null) return;
    if (account != null) _activeAccount = account;

    final config =
        configOverride ?? _activeConfigOverride ?? await CloudSyncConfig.load();
    if (!config.hasSupabase || !config.autoSyncEnabled) return;

    final session = await _sessionStorage.readCloudSession(target.id);
    final ownerId = session?.userId ?? target.cloudUserId ?? target.id;
    final token = session?.accessToken ?? '';
    if (ownerId.isEmpty || token.isEmpty) return;

    if (_isRealtimeSubscribed && _realtimeOwnerId == ownerId) {
      _realtimeClient?.setAuth(token);
      return;
    }

    stopRealtimeSubscription();

    try {
      final wsBase = config.normalizedSupabaseUrl
          .replaceFirst('https://', 'wss://')
          .replaceFirst('http://', 'ws://');
      final realtime = RealtimeClient(
        '$wsBase/realtime/v1',
        params: {'apikey': config.supabaseAnonKey.trim()},
      );
      realtime.setAuth(token);

      final channel = realtime.channel('mymoney_sync_$ownerId');
      for (final table in _syncedTables) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'owner_account_id',
            value: ownerId,
          ),
          callback: (payload) {
            // Suppress Realtime echo events caused by our own recent upsert so
            // syncing never enters a self-triggered infinite loop.
            final recordId =
                payload.newRecord['id']?.toString() ??
                payload.oldRecord['id']?.toString();
            final pushAt = _lastPushCompletedAt;
            if (pushAt != null &&
                DateTime.now().difference(pushAt) <
                    _realtimeEchoSuppressWindow) {
              if (recordId == null ||
                  _recentPushedKeys.contains('$table:$recordId')) {
                return;
              }
            }
            _pendingRealtimeTables.add(table);
            if (_isSyncing) {
              if (_consecutiveAutoResyncs < _maxConsecutiveAutoResyncs) {
                _pendingResyncAfterCurrent = true;
              }
              return;
            }
            scheduleAutoSync(
              account: _activeAccount ?? target,
              delay: _realtimePullDelay,
            );
          },
        );
      }

      channel.subscribe((status, [error]) {
        handleRealtimeStatus(status, error);
      });

      _realtimeClient = realtime;
      _realtimeChannel = channel;
      _realtimeOwnerId = ownerId;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('MYMONEY REALTIME INIT ERROR: $error');
      }
      stopRealtimeSubscription();
    }
  }

  /// Handles Supabase Realtime status transitions gracefully. On
  /// `channelError` or `timedOut`, switches silently to periodic pull refresh
  /// instead of spamming console exceptions.
  @visibleForTesting
  void handleRealtimeStatus(RealtimeSubscribeStatus status, [Object? error]) {
    if (status == RealtimeSubscribeStatus.subscribed) {
      _isRealtimeSubscribed = true;
      _realtimeUsingPollingFallback = false;
      _loggedRealtimeFallbackNotice = false;
      _realtimeFallbackTimer?.cancel();
      _realtimeFallbackTimer = null;
      return;
    }

    _isRealtimeSubscribed = false;
    if (status == RealtimeSubscribeStatus.channelError ||
        status == RealtimeSubscribeStatus.timedOut) {
      _activateRealtimePollingFallback(status: status, error: error);
    }
  }

  void _activateRealtimePollingFallback({
    required RealtimeSubscribeStatus status,
    Object? error,
  }) {
    final firstTransition = !_loggedRealtimeFallbackNotice;
    _realtimeUsingPollingFallback = true;
    _loggedRealtimeFallbackNotice = true;
    if (firstTransition && kDebugMode) {
      debugPrint(
        'MYMONEY REALTIME: Falling back to periodic pull sync ($status).',
      );
    }
    if (_realtimeFallbackTimer?.isActive == true) return;
    _realtimeFallbackTimer = Timer.periodic(_realtimeFallbackPollInterval, (_) {
      final target = _activeAccount;
      if (target == null || _isSyncing) return;
      scheduleAutoSync(account: target, delay: _realtimePullDelay);
    });
  }

  /// Closes the active Supabase Realtime channel and WebSocket connection.
  void stopRealtimeSubscription() {
    final channel = _realtimeChannel;
    final client = _realtimeClient;
    _realtimeChannel = null;
    _realtimeClient = null;
    _realtimeOwnerId = null;
    _isRealtimeSubscribed = false;
    _realtimeUsingPollingFallback = false;
    _loggedRealtimeFallbackNotice = false;
    _realtimeFallbackTimer?.cancel();
    _realtimeFallbackTimer = null;
    if (channel != null && client != null) {
      unawaited(client.removeChannel(channel).catchError((_) => ''));
    }
    if (client != null) {
      unawaited(client.disconnect().catchError((_) {}));
    }
  }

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

  /// Performs a full bidirectional sync for [account]:
  /// 1. Pulls remote rows for `owner_account_id = ownerId` (refreshing JWT on 401;
  ///    never pushes stale local state if pull fails).
  /// 2. Merges remote rows into local SQLite using per-record `id` + `updated_at`
  ///    (with `deleted_at` tombstone winning ties).
  /// 3. Processes pending permanent deletes from `sync_queue`.
  /// 4. Pushes only local rows that are newer than (or missing from) remote.
  Future<CloudSyncResult> syncNow({
    required UserAccount account,
    CloudSyncConfig? configOverride,
    String? bearerTokenOverride,
    Set<String>? tablesFilter,
  }) async {
    if (!AppRemoteConfig.instance.cloudSyncEnabled) {
      const message =
          'Cloud Sync is disabled by admin. Your data remains saved on this device.';
      _syncState = CloudSyncState.idle;
      _lastStatusMessage = message;
      notifyListeners();
      return CloudSyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: message,
        timestamp: DateTime.now(),
      );
    }
    if (_isSyncing) {
      _pendingResyncAfterCurrent = true;
      return CloudSyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: 'Sync already in progress.',
        timestamp: DateTime.now(),
      );
    }

    _debounceTimer?.cancel();
    _debounceTimer = null;
    _isSyncing = true;
    _pendingResyncAfterCurrent = false;
    _syncState = CloudSyncState.syncing;
    notifyListeners();

    var shouldRetryLater = false;

    try {
      final config =
          configOverride ??
          _activeConfigOverride ??
          await CloudSyncConfig.load();
      if (!config.hasSupabase) {
        const msg =
            'Cloud sync is not active yet. Your data remains safely saved on this device.';
        _syncState = CloudSyncState.idle;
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
          _syncState = CloudSyncState.error;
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

      Map<String, String> readHeaders(String jwt) => {
        'apikey': config.supabaseAnonKey.trim(),
        'Authorization': 'Bearer $jwt',
      };

      Map<String, String> writeHeaders(String jwt) => {
        'Content-Type': 'application/json',
        'apikey': config.supabaseAnonKey.trim(),
        'Authorization': 'Bearer $jwt',
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      };

      Future<http.Response> sendWithRefresh(
        Future<http.Response> Function(String jwt) request,
      ) async {
        var res = await request(token);
        if (res.statusCode == 401 &&
            cloudSession != null &&
            cloudSession!.refreshToken.isNotEmpty) {
          final refreshed = await bridge.refreshSession(
            refreshToken: cloudSession!.refreshToken,
            config: config,
          );
          if (refreshed != null && refreshed.accessToken.isNotEmpty) {
            cloudSession = refreshed;
            token = refreshed.accessToken;
            ownerId = refreshed.userId;
            await _sessionStorage.writeCloudSession(account.id, refreshed);
            _realtimeClient?.setAuth(token);
            res = await request(token);
          }
        }
        return res;
      }

      final prefs = await SharedPreferences.getInstance();
      final lastSyncIso = prefs.getString('$_prefLastSyncPrefix${account.id}');
      final lastFullSyncIso = prefs.getString(
        '$_prefLastFullSyncPrefix${account.id}',
      );
      final isFirstSync = lastSyncIso == null || lastSyncIso.isEmpty;
      final lastSyncUtc = _parseUtc(lastSyncIso);
      final lastFullSyncUtc = _parseUtc(lastFullSyncIso);
      final nowUtcStart = DateTime.now().toUtc();
      final useIncrementalCursor =
          !isFirstSync &&
          lastSyncUtc != null &&
          lastFullSyncUtc != null &&
          nowUtcStart.difference(lastFullSyncUtc) < _fullPullInterval;
      final cursorIso = useIncrementalCursor
          ? lastSyncUtc
                .subtract(_incrementalCursorOverlap)
                .toUtc()
                .toIso8601String()
          : null;

      final queuedRealtimeTables = Set<String>.from(_pendingRealtimeTables);
      _pendingRealtimeTables.clear();
      final validExplicitFilter = tablesFilter
          ?.where(_syncedTables.contains)
          .toSet();
      final targetTables =
          (validExplicitFilter != null && validExplicitFilter.isNotEmpty)
          ? _syncedTables.where(validExplicitFilter.contains).toList()
          : (useIncrementalCursor &&
                !_hasQueuedChanges &&
                queuedRealtimeTables.isNotEmpty)
          ? _syncedTables.where(queuedRealtimeTables.contains).toList()
          : _syncedTables;
      final isPartialTablePull = targetTables.length < _syncedTables.length;
      _lastPulledTableCount = targetTables.length;
      _lastSkippedWriteCount = 0;

      var pushed = 0;
      var pulled = 0;
      var localDataChanged = false;
      void recordLocalDataChange() {
        if (localDataChanged) return;
        localDataChanged = true;
        _dataRevision++;
      }

      // 1. Pull all synced tables concurrently (incremental cursor when safe)
      // alongside the profile upsert so routine syncs finish in ~1 RTT.
      final profileSyncFuture =
          (cloudSession != null && cloudSession!.userId.isNotEmpty)
          ? () async {
              try {
                await bridge.upsertUserProfile(
                  account: account,
                  cloudUserId: cloudSession!.userId,
                  accessToken: token,
                  config: config,
                  profileSettings: config.profileSettingsSyncEnabled
                      ? {
                          ...await FinanceNewsPreferences.instance
                              .profileSettingsForSync(account.id),
                          ...await RefundModePreferences.instance
                              .profileSettingsForSync(account.id),
                          ...await TutorialPreferences.instance
                              .profileSettingsForSync(account.id),
                        }
                      : null,
                );
              } catch (_) {
                // Non-fatal: profile sync must never block ledger sync.
              }
            }()
          : Future<void>.value();

      final pullResults = await Future.wait(
        targetTables.map((table) async {
          final rows = <dynamic>[];
          var offset = 0;
          while (true) {
            final queryParams = <String, String>{
              'owner_account_id': 'eq.$ownerId',
              'select': '*',
              'limit': '$_pullPageSize',
              'offset': '$offset',
            };
            if (cursorIso != null) {
              queryParams['updated_at'] = 'gte.$cursorIso';
            }
            final uri = Uri.parse(
              '${config.normalizedSupabaseUrl}/rest/v1/$table',
            ).replace(queryParameters: queryParams);

            final res = await sendWithRefresh(
              (jwt) => _client
                  .get(uri, headers: readHeaders(jwt))
                  .timeout(const Duration(seconds: 20)),
            );

            if (res.statusCode < 200 || res.statusCode >= 300) {
              throw StateError(
                'Cloud pull failed for $table (HTTP ${res.statusCode}): ${res.body}',
              );
            }

            final page = jsonDecode(res.body) as List<dynamic>;
            rows.addAll(page);
            if (page.length < _pullPageSize) break;
            offset += _pullPageSize;
          }
          return (table: table, rows: rows);
        }),
      );
      await profileSyncFuture;

      final remoteByTableAndId = <String, Map<String, Map<String, dynamic>>>{};
      final pulledFromRemoteKeys = <String>{};
      await db.transaction((txn) async {
        for (final entry in pullResults) {
          final table = entry.table;
          final remoteMap = <String, Map<String, dynamic>>{};
          remoteByTableAndId[table] = remoteMap;

          for (
            var start = 0;
            start < entry.rows.length;
            start += _existingRowLookupBatchSize
          ) {
            final pageEnd = (start + _existingRowLookupBatchSize).clamp(
              0,
              entry.rows.length,
            );
            final rows = entry.rows
                .sublist(start, pageEnd)
                .whereType<Map<String, dynamic>>()
                .map((item) {
                  final clean = Map<String, dynamic>.from(item)
                    ..remove('owner_account_id');
                  final id = clean['id']?.toString();
                  if (id == null || id.trim().isEmpty) {
                    throw FormatException(
                      'Cloud row in $table is missing its stable id.',
                    );
                  }
                  clean['id'] = id;
                  remoteMap[id] = clean;

                  if (table == 'finance_transactions' ||
                      table == 'transfers' ||
                      table == 'investment_transactions') {
                    clean['sync_status'] = 'synced';
                  }
                  return clean;
                })
                .toList();
            if (rows.isEmpty) continue;

            final ids = rows.map((row) => row['id'] as String).toSet().toList();
            final placeholders = List.filled(ids.length, '?').join(', ');
            final existingRows = await txn.query(
              table,
              where: 'id IN ($placeholders)',
              whereArgs: ids,
            );
            final existingById = <String, Map<String, Object?>>{
              for (final row in existingRows) row['id'].toString(): row,
            };

            for (final clean in rows) {
              final id = clean['id'] as String;
              final localRow = existingById[id];
              if (localRow == null) {
                await txn.insert(
                  table,
                  clean,
                  conflictAlgorithm: ConflictAlgorithm.replace,
                );
                existingById[id] = Map<String, Object?>.from(clean);
                _lastSyncedRowHashes['$table:$id'] = _computeRowHash(clean);
                recordLocalDataChange();
                pulled++;
              } else {
                final isSeededDefaultAccount =
                    isFirstSync &&
                    table == 'accounts' &&
                    AccountRepository.starterAccountIds.contains(id) &&
                    (localRow['balance'] as num?)?.toDouble() == 0;
                if (isSeededDefaultAccount ||
                    _shouldRemoteWin(localRow, clean)) {
                  await txn.update(
                    table,
                    clean,
                    where: 'id = ?',
                    whereArgs: [id],
                  );
                  existingById[id] = {...localRow, ...clean};
                  pulledFromRemoteKeys.add('$table:$id');
                  _lastSyncedRowHashes['$table:$id'] = _computeRowHash(clean);
                  recordLocalDataChange();
                  pulled++;
                }
              }
            }
          }
        }
      });

      // 2. Process queued permanent deletions in batched concurrent requests
      // (`id=in.(...)`) so deleted rows do not resurrect and bulk deletes stay fast.
      final queueRows = await db.query('sync_queue', orderBy: 'created_at ASC');
      final processedQueueIds = <String>[];
      final deletesByTable = <String, List<({String qId, String entityId})>>{};
      for (final qRow in queueRows) {
        final qId = qRow['id']?.toString();
        final entityType = qRow['entity_type']?.toString().toLowerCase() ?? '';
        final entityId = qRow['entity_id']?.toString() ?? '';
        final operation = qRow['operation']?.toString().toLowerCase() ?? '';
        final table = _entityTypeToTable[entityType];
        if (operation == 'delete' && table != null && entityId.isNotEmpty) {
          deletesByTable.putIfAbsent(table, () => []).add((
            qId: qId ?? '',
            entityId: entityId,
          ));
        } else if (qId != null) {
          processedQueueIds.add(qId);
        }
      }

      if (deletesByTable.isNotEmpty) {
        final deleteTasks = <Future<void>>[];
        for (final entry in deletesByTable.entries) {
          final table = entry.key;
          final items = entry.value;
          for (var i = 0; i < items.length; i += _deleteBatchSize) {
            final chunk = items.sublist(
              i,
              (i + _deleteBatchSize).clamp(0, items.length),
            );
            final uniqueIds = chunk.map((e) => e.entityId).toSet().toList();
            final inExpr = uniqueIds.map(_formatPostgrestInValue).join(',');
            final deleteUri =
                Uri.parse('${config.normalizedSupabaseUrl}/rest/v1/$table')
                    .replace(
                      queryParameters: {
                        'owner_account_id': 'eq.$ownerId',
                        'id': 'in.($inExpr)',
                      },
                    );
            deleteTasks.add(() async {
              final delRes = await sendWithRefresh(
                (jwt) => _client
                    .delete(deleteUri, headers: readHeaders(jwt))
                    .timeout(const Duration(seconds: 20)),
              );
              if ((delRes.statusCode >= 200 && delRes.statusCode < 300) ||
                  delRes.statusCode == 404) {
                final tableRemote = remoteByTableAndId[table];
                for (final item in chunk) {
                  tableRemote?.remove(item.entityId);
                  if (item.qId.isNotEmpty) {
                    processedQueueIds.add(item.qId);
                  }
                }
                pushed += uniqueIds.length;
              } else {
                throw StateError(
                  'Cloud delete failed for $table (${uniqueIds.length} rows, HTTP ${delRes.statusCode}).',
                );
              }
            }());
          }
        }
        await Future.wait(deleteTasks);
      }

      final removedDuplicateTransactions =
          await TransactionDeduplicationHelper.deduplicateFinanceTransactions(
            db,
          );
      if (removedDuplicateTransactions > 0) recordLocalDataChange();

      // Recompute every active account balance strictly from its persisted
      // non-deleted ledger so remote merges / deduplication never leave drift.
      final balancesCorrected =
          await AccountRepository.recomputeAllAccountBalancesInDb(
            db,
            onlyTouchUpdatedAtIfChanged: true,
          );
      if (balancesCorrected) recordLocalDataChange();

      // 3. Push local rows that are missing remotely or not older than remote.
      // Payloads are prepared from local SQLite and sent concurrently per table.
      final pushPayloads =
          <
            ({
              String table,
              List<Map<String, dynamic>> rows,
              Map<String, String> hashes,
            })
          >[];
      final tablesToPush = isPartialTablePull ? targetTables : _syncedTables;
      for (final table in tablesToPush) {
        final rows = await db.query(table);
        if (rows.isEmpty) continue;
        final remoteMap = remoteByTableAndId[table] ?? const {};

        final payload = <Map<String, dynamic>>[];
        final hashes = <String, String>{};
        for (final row in rows) {
          final id = row['id']?.toString();
          if (id == null || id.trim().isEmpty) {
            throw StateError('Cannot sync a $table row without a stable id.');
          }

          final remoteRow = remoteMap[id];
          final forcePushCorrectedAccount =
              table == 'accounts' &&
              remoteRow != null &&
              row['deleted_at'] == null &&
              (((row['balance'] as num?)?.toDouble() ?? 0.0) -
                          ((remoteRow['balance'] as num?)?.toDouble() ?? 0.0))
                      .abs() >
                  0.001;

          if (!forcePushCorrectedAccount &&
              remoteRow != null &&
              (_shouldRemoteWin(row, remoteRow) ||
                  (pulledFromRemoteKeys.contains('$table:$id') &&
                      removedDuplicateTransactions == 0 &&
                      !balancesCorrected))) {
            _lastSkippedWriteCount++;
            continue;
          }

          // When using an incremental cursor, skip clean rows that were
          // already synced and weren't updated remotely.
          if (useIncrementalCursor &&
              remoteRow == null &&
              (table == 'finance_transactions' ||
                  table == 'transfers' ||
                  table == 'investment_transactions') &&
              row['sync_status'] == 'synced' &&
              removedDuplicateTransactions == 0) {
            _lastSkippedWriteCount++;
            continue;
          }

          final copy = Map<String, dynamic>.from(row);
          copy['id'] = id;
          copy['owner_account_id'] = ownerId;
          copy.remove('sync_status');
          final localOnlyCols = _localOnlyColumnsByTable[table];
          if (localOnlyCols != null) {
            for (final col in localOnlyCols) {
              copy.remove(col);
            }
          }
          for (final tsCol in const [
            'created_at',
            'updated_at',
            'deleted_at',
          ]) {
            if (copy[tsCol] != null) {
              copy[tsCol] = _toUtcIso(copy[tsCol].toString());
            }
          }
          if (forcePushCorrectedAccount) {
            final localUpdated = _parseUtc(copy['updated_at']);
            final remoteUpdated = _parseUtc(remoteRow['updated_at']);
            final nowUtc = DateTime.now().toUtc();
            var bump = nowUtc;
            if (remoteUpdated != null && !bump.isAfter(remoteUpdated)) {
              bump = remoteUpdated.add(const Duration(milliseconds: 1));
            }
            if (localUpdated != null && localUpdated.isAfter(bump)) {
              bump = localUpdated;
            }
            copy['updated_at'] = bump.toIso8601String();
          }

          final rowHash = _computeRowHash(copy);
          final cachedHash = _lastSyncedRowHashes['$table:$id'];
          final isUnchangedFromRemote =
              remoteRow != null &&
              (rowHash == _computeRowHash(remoteRow) ||
                  _computeRowHash(copy, includeTimestamps: false) ==
                      _computeRowHash(remoteRow, includeTimestamps: false));
          if (!forcePushCorrectedAccount &&
              (isUnchangedFromRemote ||
                  (cachedHash != null && cachedHash == rowHash))) {
            _lastSkippedWriteCount++;
            continue;
          }

          hashes[id] = rowHash;
          payload.add(copy);
        }

        if (payload.isNotEmpty) {
          pushPayloads.add((table: table, rows: payload, hashes: hashes));
        }
      }

      if (pushPayloads.isNotEmpty) {
        final pushedTables = await Future.wait(
          pushPayloads.map((entry) async {
            final uri = Uri.parse(
              '${config.normalizedSupabaseUrl}/rest/v1/${entry.table}?on_conflict=owner_account_id,id',
            );
            final res = await sendWithRefresh(
              (jwt) => _client
                  .post(
                    uri,
                    headers: writeHeaders(jwt),
                    body: jsonEncode(entry.rows),
                  )
                  .timeout(const Duration(seconds: 20)),
            );

            if (res.statusCode < 200 || res.statusCode >= 300) {
              throw StateError(
                'Cloud push failed for ${entry.table} (HTTP ${res.statusCode}): ${res.body}',
              );
            }
            return (
              table: entry.table,
              count: entry.rows.length,
              hashes: entry.hashes,
            );
          }),
        );

        _lastPushCompletedAt = DateTime.now();
        _recentPushedKeys.clear();
        for (final res in pushedTables) {
          for (final id in res.hashes.keys) {
            _recentPushedKeys.add('${res.table}:$id');
          }
        }

        await db.transaction((txn) async {
          for (final res in pushedTables) {
            pushed += res.count;
            for (final entry in res.hashes.entries) {
              _lastSyncedRowHashes['${res.table}:${entry.key}'] = entry.value;
            }
            if (res.table == 'finance_transactions' ||
                res.table == 'transfers' ||
                res.table == 'investment_transactions') {
              final ids = res.hashes.keys.toList();
              for (var i = 0; i < ids.length; i += _deleteBatchSize) {
                final chunk = ids.sublist(
                  i,
                  (i + _deleteBatchSize).clamp(0, ids.length),
                );
                final placeholders = List.filled(chunk.length, '?').join(',');
                await txn.update(
                  res.table,
                  {'sync_status': 'synced'},
                  where: 'id IN ($placeholders)',
                  whereArgs: chunk,
                );
              }
            }
          }
        });
      }

      // Clear only processed sync_queue entries in batches so newly enqueued
      // offline mutations during this sync are preserved.
      if (processedQueueIds.isNotEmpty) {
        final uniqueQueueIds = processedQueueIds.toSet().toList();
        await db.transaction((txn) async {
          for (var i = 0; i < uniqueQueueIds.length; i += _deleteBatchSize) {
            final chunk = uniqueQueueIds.sublist(
              i,
              (i + _deleteBatchSize).clamp(0, uniqueQueueIds.length),
            );
            final placeholders = List.filled(chunk.length, '?').join(',');
            await txn.delete(
              'sync_queue',
              where: 'id IN ($placeholders)',
              whereArgs: chunk,
            );
          }
        });
      }

      final now = DateTime.now().toUtc();
      await prefs.setString(
        '$_prefLastSyncPrefix${account.id}',
        now.toIso8601String(),
      );
      if (!useIncrementalCursor && !isPartialTablePull) {
        await prefs.setString(
          '$_prefLastFullSyncPrefix${account.id}',
          now.toIso8601String(),
        );
      }
      _lastSyncedAt = now.toLocal();
      _pendingCount = 0;
      _hasQueuedChanges = false;
      _retryAttempt = 0;
      _syncState = CloudSyncState.synced;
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
      final errMsg = _friendlySyncError(error);
      _lastStatusMessage = errMsg;
      final offline = _isOfflineError(error);
      _syncState = offline
          ? CloudSyncState.offlineQueued
          : CloudSyncState.error;
      if (offline) {
        shouldRetryLater = true;
      }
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

      if (_pendingResyncAfterCurrent && _activeAccount != null) {
        _pendingResyncAfterCurrent = false;
        if (_hasQueuedChanges ||
            _consecutiveAutoResyncs < _maxConsecutiveAutoResyncs) {
          if (!_hasQueuedChanges) _consecutiveAutoResyncs++;
          scheduleAutoSync(
            account: _activeAccount,
            delay: const Duration(milliseconds: 500),
          );
        } else {
          _consecutiveAutoResyncs = 0;
        }
      } else if (shouldRetryLater && _activeAccount != null) {
        _scheduleOfflineRetry();
      } else {
        _consecutiveAutoResyncs = 0;
      }
    }
  }

  /// Last-Write-Wins comparison using UTC timestamps.
  /// If timestamps match, a soft-delete tombstone (`deleted_at != null`) wins
  /// so a deleted record on one device never resurrects from another device.
  static bool _shouldRemoteWin(
    Map<String, dynamic> localRow,
    Map<String, dynamic> remoteRow,
  ) {
    final localUpdated = _parseUtc(localRow['updated_at']);
    final remoteUpdated = _parseUtc(remoteRow['updated_at']);
    if (remoteUpdated == null) return false;
    if (localUpdated == null) return true;
    if (remoteUpdated.isAfter(localUpdated)) return true;
    if (remoteUpdated.isAtSameMomentAs(localUpdated)) {
      final remoteDeleted = remoteRow['deleted_at'] != null;
      final localDeleted = localRow['deleted_at'] != null;
      if (remoteDeleted && !localDeleted) return true;
    }
    return false;
  }

  void _scheduleOfflineRetry() {
    if (_retryTimer?.isActive == true) return;
    final stepIndex = _retryAttempt < _retryBackoffSteps.length
        ? _retryAttempt
        : _retryBackoffSteps.length - 1;
    final delay = _retryBackoffSteps[stepIndex];
    _retryAttempt++;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      final current = _activeAccount;
      if (current == null) return;
      unawaited(
        syncNow(account: current, configOverride: _activeConfigOverride),
      );
    });
  }

  Future<bool> syncProfileSettings({required UserAccount account}) async {
    if (_isSyncing || !AppRemoteConfig.instance.cloudSyncEnabled) return false;
    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase || !config.profileSettingsSyncEnabled) {
        return false;
      }
      final session = await _sessionStorage.readCloudSession(account.id);
      if (session == null || session.userId.isEmpty) return false;

      final bridge = SupabaseAuthBridge(client: _client);
      final settings = {
        ...await FinanceNewsPreferences.instance
            .profileSettingsForSync(account.id),
        ...await RefundModePreferences.instance
            .profileSettingsForSync(account.id),
        ...await TutorialPreferences.instance
            .profileSettingsForSync(account.id),
      };
      var synced = await bridge.upsertUserProfile(
        account: account,
        cloudUserId: session.userId,
        accessToken: session.accessToken,
        config: config,
        profileSettings: settings,
      );
      if (!synced && session.refreshToken.isNotEmpty) {
        final refreshed = await bridge.refreshSession(
          refreshToken: session.refreshToken,
          config: config,
        );
        if (refreshed != null && refreshed.userId == session.userId) {
          synced = await bridge.upsertUserProfile(
            account: account,
            cloudUserId: refreshed.userId,
            accessToken: refreshed.accessToken,
            config: config,
            profileSettings: settings,
          );
          if (synced) {
            await _sessionStorage.writeCloudSession(account.id, refreshed);
          }
        }
      }
      return synced;
    } catch (_) {
      return false;
    }
  }

  static bool _isOfflineError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('timeout') ||
        text.contains('socket') ||
        text.contains('network') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception');
  }

  String _friendlySyncError(Object error) {
    if (_isOfflineError(error)) {
      return 'Offline — changes queued locally and will sync automatically.';
    }
    final text = error.toString().toLowerCase();
    if (text.contains('401') || text.contains('403') || text.contains('jwt')) {
      return 'Sync paused: sign out and sign in again to reconnect securely.';
    }
    if (text.contains('429') || text.contains('rate limit')) {
      return 'Sync paused: too many requests. Please try again shortly.';
    }
    return 'Sync paused: your data is safe on this device. Try again shortly.';
  }

  static DateTime? _parseUtc(Object? raw) {
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw.toString().trim());
    return parsed?.toUtc();
  }

  static String _formatPostgrestInValue(String raw) {
    final safe = RegExp(r'^[A-Za-z0-9_-]+$');
    if (safe.hasMatch(raw)) return raw;
    final escaped = raw.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
    return '"$escaped"';
  }

  static String _toUtcIso(String raw) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return DateTime.now().toUtc().toIso8601String();
    return parsed.toUtc().toIso8601String();
  }

  static String _computeRowHash(
    Map<String, dynamic> row, {
    bool includeTimestamps = true,
  }) {
    final normalized = <String, dynamic>{};
    final keys =
        row.keys
            .where(
              (k) =>
                  k != 'sync_status' &&
                  k != 'owner_account_id' &&
                  (includeTimestamps ||
                      (k != 'created_at' && k != 'updated_at')) &&
                  !_localOnlyAccountColumns.contains(k) &&
                  !_localOnlyFinanceTransactionColumns.contains(k) &&
                  !_localOnlyRefundTrackerColumns.contains(k),
            )
            .toList()
          ..sort();
    for (final key in keys) {
      final value = row[key];
      if (value is num) {
        normalized[key] = value.toDouble();
      } else if ((key == 'created_at' ||
              key == 'updated_at' ||
              key == 'deleted_at') &&
          value != null) {
        normalized[key] = _toUtcIso(value.toString());
      } else {
        normalized[key] = value;
      }
    }
    return sha256.convert(utf8.encode(jsonEncode(normalized))).toString();
  }

  @visibleForTesting
  void resetForTesting() {
    detachActiveAccount();
    _isSyncing = false;
    _lastSyncedAt = null;
    _lastStatusMessage = null;
    _pendingCount = 0;
    _dataRevision = 0;
    _pendingRealtimeTables.clear();
    _lastSyncedRowHashes.clear();
    _lastPulledTableCount = 0;
    _lastSkippedWriteCount = 0;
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
