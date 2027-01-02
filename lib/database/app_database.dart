import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:path/path.dart';
import 'package:mymoney/database/transaction_deduplication_helper.dart';

class AppDatabase {
  AppDatabase._privateConstructor();

  static final AppDatabase instance = AppDatabase._privateConstructor();

  static Database? _database;
  static Future<Database>? _databaseOpening;
  static String? _databasePathOverride;
  static String? _activeAccountDatabasePath;
  static bool _enforceAccountScope = false;
  static Future<void>? _platformInitialization;
  static bool _platformInitialized = false;

  /// Installs the appropriate SQLite factory exactly once, before any global
  /// sqflite API is used. Web uses SQLite/WASM + IndexedDB; FFI is desktop
  /// only, and Android/iOS retain the native sqflite plugin factory.
  static Future<void> initializePlatform() {
    if (_platformInitialized) return Future<void>.value();
    return _platformInitialization ??= _initializePlatform();
  }

  static Future<void> _initializePlatform() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      _platformInitialized = true;
      return;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        _platformInitialized = true;
        return;
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        // sqflite registers its native platform factory automatically.
        _platformInitialized = true;
        return;
    }
  }

  /// Enables runtime strict guard blocking un-scoped SQLite access unless an
  /// authenticated user account vault (or explicit test path) is active.
  static void setEnforceAccountScope(bool enforce) {
    _enforceAccountScope = enforce;
  }

  /// Switches the active SQLite database file to the signed-in account's
  /// isolated directory (or `null` when signed out), closing any open handle.
  Future<void> switchAccountDatabasePath(String? path) async {
    if (_activeAccountDatabasePath == path) return;
    await close();
    _activeAccountDatabasePath = path;
  }

  /// Allows tests to use an isolated SQLite file without touching user data.
  @visibleForTesting
  static void setDatabasePathForTesting(String? path) {
    if (_database?.isOpen == true || _databaseOpening != null) {
      throw StateError('Close the database before changing its test path.');
    }
    _databasePathOverride = path;
  }

  static const int _databaseVersion = 20;
  static const String _databaseName = 'mymoney.db';

  static const String retentionSettingKey = 'trash_retention_days';

  static const String defaultRetentionDays = '7';

  Future<Database> get database async {
    if (_enforceAccountScope &&
        _databasePathOverride == null &&
        _activeAccountDatabasePath == null) {
      throw StateError(
        'Unauthenticated SQLite access blocked: sign in before accessing MyMoney data.',
      );
    }

    final current = _database;
    if (current != null && current.isOpen) return current;

    // Multiple repositories/screens can request the database during the same
    // frame. Share one opening Future so SQLite is never opened twice.
    final opening = _databaseOpening;
    if (opening != null) return opening;

    final pending = _initDatabase();
    _databaseOpening = pending;
    try {
      final opened = await pending;
      _database = opened;
      return opened;
    } finally {
      if (identical(_databaseOpening, pending)) _databaseOpening = null;
    }
  }

  Future<Database> _initDatabase() async {
    if (!_platformInitialized) {
      await initializePlatform();
    }

    final explicitPath = _databasePathOverride ?? _activeAccountDatabasePath;
    final path =
        explicitPath ?? join(await getDatabasesPath(), _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // ACCOUNTS
    batch.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0,
        currency TEXT NOT NULL DEFAULT 'INR',
        account_nickname TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // FINANCIAL TRANSACTIONS
    batch.execute('''
      CREATE TABLE finance_transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount >= 0),
        is_income INTEGER NOT NULL DEFAULT 0,
        transaction_date TEXT NOT NULL,
        description TEXT,
        is_emergency INTEGER NOT NULL DEFAULT 0 CHECK (is_emergency IN (0, 1)),
        emergency_reason TEXT,
        bill_attachment_path TEXT,
        bill_attachment_name TEXT,
        bill_fingerprint TEXT,
        bill_content_hash TEXT,
        bill_gstin TEXT,
        bill_invoice_number TEXT,
        is_bill_scanned INTEGER NOT NULL DEFAULT 0 CHECK (is_bill_scanned IN (0, 1)),
        tags TEXT,
        transaction_nickname TEXT,
        transaction_time TEXT,
        timezone_offset TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // ACCOUNT TRANSFERS
    batch.execute('''
      CREATE TABLE transfers (
        id TEXT PRIMARY KEY,
        from_account_id TEXT NOT NULL,
        to_account_id TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount > 0),
        transfer_date TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // CATEGORIES
    batch.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT,
        color TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // BUDGETS
    batch.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount >= 0),
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        category_id TEXT,
        budget_scope TEXT NOT NULL DEFAULT 'overall',
        category_name TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE savings_goals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL CHECK (target_amount > 0),
        saved_amount REAL NOT NULL DEFAULT 0 CHECK (saved_amount >= 0),
        target_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // INVESTMENT LEDGER: each buy/sell is stored as an immutable-style record.
    // Current holdings and cost basis are calculated from active ledger entries.
    batch.execute('''
      CREATE TABLE investment_transactions (
        id TEXT PRIMARY KEY,
        asset_type TEXT NOT NULL,
        asset_name TEXT NOT NULL,
        symbol TEXT,
        purity TEXT,
        account_id TEXT,
        payment_method TEXT NOT NULL DEFAULT 'Cash',
        transaction_type TEXT NOT NULL CHECK (transaction_type IN ('BUY', 'SELL')),
        quantity REAL NOT NULL CHECK (quantity > 0),
        quantity_unit TEXT NOT NULL DEFAULT 'unit',
        unit_price REAL NOT NULL CHECK (unit_price >= 0),
        total_amount REAL NOT NULL CHECK (total_amount >= 0),
        currency TEXT NOT NULL DEFAULT 'INR',
        transaction_date TEXT NOT NULL,
        notes TEXT,
        show_on_home INTEGER NOT NULL DEFAULT 0 CHECK (show_on_home IN (0, 1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // Cached market quotes are kept separately from the investment ledger.
    // Updating a quote must never change Cash/Card/UPI balances.
    batch.execute('''
      CREATE TABLE investment_price_cache (
        id TEXT PRIMARY KEY,
        asset_type TEXT NOT NULL,
        asset_name TEXT NOT NULL,
        symbol TEXT,
        market TEXT NOT NULL DEFAULT 'GLOBAL',
        price REAL NOT NULL CHECK (price >= 0),
        currency TEXT NOT NULL DEFAULT 'INR',
        price_unit TEXT NOT NULL DEFAULT 'unit',
        source TEXT NOT NULL,
        price_status TEXT NOT NULL DEFAULT 'stale',
        as_of TEXT NOT NULL,
        fetched_at TEXT NOT NULL
      )
    ''');

    // Append-only historical market prices. The latest quote cache above is
    // intentionally separate; refreshing a quote must never erase history.
    batch.execute('''
      CREATE TABLE investment_price_history (
        id TEXT PRIMARY KEY,
        asset_type TEXT NOT NULL,
        asset_name TEXT NOT NULL,
        symbol TEXT,
        market TEXT NOT NULL DEFAULT 'GLOBAL',
        purity TEXT,
        quote_side TEXT,
        price REAL NOT NULL CHECK (price >= 0),
        currency TEXT NOT NULL DEFAULT 'INR',
        price_unit TEXT NOT NULL DEFAULT 'unit',
        source TEXT NOT NULL,
        price_status TEXT NOT NULL DEFAULT 'historical',
        as_of TEXT NOT NULL,
        fetched_at TEXT NOT NULL,
        granularity TEXT NOT NULL DEFAULT 'snapshot'
      )
    ''');

    // NOTES AND REMINDERS
    batch.execute('''

      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        reminder_date TEXT,
        is_completed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // CLOUD SYNCHRONIZATION QUEUE
    batch.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        created_at TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // APP SETTINGS
    batch.execute('''
      CREATE TABLE app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // REFUND TRACKER (informational unless user explicitly logs settlement)
    batch.execute('''
      CREATE TABLE refund_trackers (
        id TEXT PRIMARY KEY,
        source TEXT NOT NULL,
        reason TEXT NOT NULL,
        expected_amount REAL NOT NULL CHECK (expected_amount > 0),
        blocked_date TEXT NOT NULL,
        annual_interest_rate REAL NOT NULL DEFAULT 6.0,
        interest_source TEXT NOT NULL,
        received_date TEXT,
        actual_received_amount REAL,
        status TEXT NOT NULL DEFAULT 'pending',
        notes TEXT,
        refund_type TEXT NOT NULL DEFAULT 'general',
        source_transaction_id TEXT,
        expected_eta_date TEXT,
        utr_ref TEXT,
        detection_source TEXT,
        duplicate_group_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // AUTOPAY / AUTO-DEBIT MANDATES
    batch.execute('''
      CREATE TABLE autopay_mandates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount > 0),
        billing_cycle TEXT NOT NULL DEFAULT 'Monthly',
        next_debit_date TEXT NOT NULL,
        account_id TEXT,
        payment_method TEXT NOT NULL DEFAULT 'UPI',
        alert_days_before INTEGER NOT NULL DEFAULT 1,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_alert_for_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // ANDROID SMS / NOTIFICATION DEDUP QUEUE
    batch.execute('''
      CREATE TABLE detected_notifications (
        id TEXT PRIMARY KEY,
        dedup_hash TEXT NOT NULL UNIQUE,
        source_package TEXT NOT NULL,
        raw_text TEXT NOT NULL,
        parsed_amount REAL NOT NULL,
        is_income INTEGER NOT NULL DEFAULT 0,
        merchant TEXT NOT NULL,
        payment_mode TEXT NOT NULL,
        detected_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        utr_ref TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // MYMONEY COINS LEDGER (bill scan rewards, deduplication & reversals)
    batch.execute('''
      CREATE TABLE coins_ledger (
        id TEXT PRIMARY KEY,
        transaction_id TEXT,
        bill_fingerprint TEXT,
        bill_content_hash TEXT,
        delta INTEGER NOT NULL,
        reason TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // LENDING & BORROWING (IOU) LEDGER — strictly separate from Total Balance
    batch.execute('''
      CREATE TABLE lending_entries (
        id TEXT PRIMARY KEY,
        counterparty TEXT NOT NULL,
        direction TEXT NOT NULL CHECK (direction IN ('LENT', 'BORROWED')),
        principal_amount REAL NOT NULL CHECK (principal_amount > 0),
        interest_rate REAL NOT NULL DEFAULT 0,
        interest_type TEXT NOT NULL DEFAULT 'none' CHECK (interest_type IN ('none', 'simple', 'compound')),
        start_date TEXT NOT NULL,
        due_date TEXT,
        reminder_days_before INTEGER NOT NULL DEFAULT 3,
        last_alert_for_date TEXT,
        notes TEXT,
        account_id TEXT,
        linked_member_name TEXT,
        linked_member_identifier TEXT,
        linked_member_status TEXT NOT NULL DEFAULT 'none',
        status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'settled')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE safekeeping_entries (
        id TEXT PRIMARY KEY,
        counterparty TEXT NOT NULL CHECK (length(trim(counterparty)) > 0),
        direction TEXT NOT NULL CHECK (direction IN ('given', 'taken')),
        amount REAL NOT NULL CHECK (amount > 0),
        entry_date TEXT NOT NULL,
        notes TEXT,
        account_id TEXT,
        linked_member_name TEXT,
        linked_member_identifier TEXT,
        linked_member_status TEXT NOT NULL DEFAULT 'none',
        status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'returned')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE lending_repayments (
        id TEXT PRIMARY KEY,
        lending_id TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount > 0),
        repayment_date TEXT NOT NULL,
        notes TEXT,
        account_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // SPLIT TRANSACTIONS — line items that sum to a single parent transaction
    batch.execute('''
      CREATE TABLE transaction_splits (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        label TEXT NOT NULL,
        category TEXT NOT NULL,
        tags TEXT,
        amount REAL NOT NULL CHECK (amount > 0),
        created_at TEXT NOT NULL
      )
    ''');

    // SMART CATEGORY RULES (contains / prefix / regex)
    batch.execute('''
      CREATE TABLE category_rules (
        id TEXT PRIMARY KEY,
        pattern TEXT NOT NULL,
        match_type TEXT NOT NULL DEFAULT 'contains' CHECK (match_type IN ('contains', 'prefix', 'regex')),
        category TEXT NOT NULL,
        tags TEXT,
        priority INTEGER NOT NULL DEFAULT 0,
        is_enabled INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // MUTUAL FUND / CAS HOLDINGS — strictly separate from Total Balance
    batch.execute('''
      CREATE TABLE cas_holdings (
        id TEXT PRIMARY KEY,
        folio TEXT NOT NULL,
        amc TEXT NOT NULL,
        scheme_name TEXT NOT NULL,
        isin TEXT,
        units REAL NOT NULL DEFAULT 0,
        nav REAL NOT NULL DEFAULT 0,
        invested_value REAL NOT NULL DEFAULT 0,
        current_value REAL NOT NULL DEFAULT 0,
        cashflows_json TEXT,
        as_of_date TEXT NOT NULL,
        source_file TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    // Default Trash retention: 7 days.
    final now = DateTime.now().toIso8601String();

    batch.execute(
      '''
      INSERT OR IGNORE INTO app_settings (
        setting_key,
        setting_value,
        updated_at
      ) VALUES (?, ?, ?)
      ''',
      [retentionSettingKey, defaultRetentionDays, now],
    );

    // INDEXES
    batch.execute('''
      CREATE INDEX idx_transactions_date
      ON finance_transactions(transaction_date)
    ''');

    batch.execute('''
      CREATE INDEX idx_transactions_category
      ON finance_transactions(category)
    ''');

    batch.execute('''
      CREATE INDEX idx_transactions_account
      ON finance_transactions(account_id)
    ''');

    batch.execute('''
      CREATE INDEX idx_transactions_deleted
      ON finance_transactions(deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_transactions_emergency
      ON finance_transactions(is_emergency, transaction_date)
    ''');

    batch.execute('''
      CREATE INDEX idx_budgets_dates
      ON budgets(start_date, end_date, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_accounts_deleted
      ON accounts(deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_investment_transactions_date
      ON investment_transactions(transaction_date, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_investment_transactions_asset
      ON investment_transactions(asset_type, asset_name, deleted_at)
    ''');
    batch.execute('''
      CREATE INDEX idx_investment_transactions_account
      ON investment_transactions(account_id, transaction_date, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_investment_price_cache_asset
      ON investment_price_cache(asset_type, asset_name, market)
    ''');

    batch.execute('''
      CREATE INDEX idx_investment_price_history_asset_date
      ON investment_price_history(asset_type, asset_name, as_of)
    ''');

    batch.execute('''
      CREATE INDEX idx_investment_price_history_market_purity_date
      ON investment_price_history(market, purity, as_of)
    ''');

    batch.execute('''
      CREATE INDEX idx_sync_queue_created
      ON sync_queue(created_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_refund_trackers_status_date
      ON refund_trackers(status, blocked_date, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_refund_trackers_type_status
      ON refund_trackers(refund_type, status, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_autopay_next_debit
      ON autopay_mandates(is_active, next_debit_date, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_detected_notifications_hash
      ON detected_notifications(dedup_hash, status)
    ''');

    batch.execute('''
      CREATE INDEX idx_coins_ledger_tx
      ON coins_ledger(transaction_id)
    ''');

    batch.execute('''
      CREATE INDEX idx_coins_ledger_fp
      ON coins_ledger(bill_fingerprint)
    ''');

    batch.execute('''
      CREATE INDEX idx_lending_entries_status_due
      ON lending_entries(status, due_date, deleted_at)
    ''');
    batch.execute('''
      CREATE INDEX idx_safekeeping_status_direction
      ON safekeeping_entries(status, direction, deleted_at)
    ''');

    batch.execute('''
      CREATE INDEX idx_lending_repayments_lending
      ON lending_repayments(lending_id)
    ''');

    batch.execute('''
      CREATE INDEX idx_transaction_splits_tx
      ON transaction_splits(transaction_id)
    ''');

    batch.execute('''
      CREATE INDEX idx_cas_holdings_folio
      ON cas_holdings(folio, deleted_at)
    ''');

    await batch.commit(noResult: true);
  }

  // DATABASE MIGRATIONS
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE app_settings (
          setting_key TEXT PRIMARY KEY,
          setting_value TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      final now = DateTime.now().toIso8601String();

      await db.insert('app_settings', {
        'setting_key': retentionSettingKey,
        'setting_value': defaultRetentionDays,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    if (oldVersion < 3) {
      // Existing transactions remain normal transactions by default.
      await db.execute('''
        ALTER TABLE finance_transactions
        ADD COLUMN is_emergency INTEGER NOT NULL DEFAULT 0
        CHECK (is_emergency IN (0, 1))
      ''');

      await db.execute('''
        ALTER TABLE finance_transactions
        ADD COLUMN emergency_reason TEXT
      ''');

      await db.execute('''
        CREATE INDEX idx_transactions_emergency
        ON finance_transactions(is_emergency, transaction_date)
      ''');
    }

    if (oldVersion < 4) {
      await db.execute('''
        ALTER TABLE budgets
        ADD COLUMN budget_scope TEXT NOT NULL DEFAULT 'overall'
      ''');
      await db.execute('''
        ALTER TABLE budgets
        ADD COLUMN category_name TEXT
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_budgets_dates
        ON budgets(start_date, end_date, deleted_at)
      ''');
    }

    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE investment_transactions (
          id TEXT PRIMARY KEY,
          asset_type TEXT NOT NULL,
          asset_name TEXT NOT NULL,
          symbol TEXT,
          transaction_type TEXT NOT NULL CHECK (transaction_type IN ('BUY', 'SELL')),
          quantity REAL NOT NULL CHECK (quantity > 0),
          unit_price REAL NOT NULL CHECK (unit_price >= 0),
          total_amount REAL NOT NULL CHECK (total_amount >= 0),
          currency TEXT NOT NULL DEFAULT 'INR',
          transaction_date TEXT NOT NULL,
          notes TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT,
          sync_status TEXT NOT NULL DEFAULT 'pending'
        )
      ''');

      await db.execute('''
        CREATE TABLE investment_price_cache (
          id TEXT PRIMARY KEY,
          asset_type TEXT NOT NULL,
          asset_name TEXT NOT NULL,
          symbol TEXT,
          market TEXT NOT NULL DEFAULT 'GLOBAL',
          price REAL NOT NULL CHECK (price >= 0),
          currency TEXT NOT NULL DEFAULT 'INR',
          price_unit TEXT NOT NULL DEFAULT 'unit',
          source TEXT NOT NULL,
          price_status TEXT NOT NULL DEFAULT 'stale',
          as_of TEXT NOT NULL,
          fetched_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE INDEX idx_investment_transactions_date
        ON investment_transactions(transaction_date, deleted_at)
      ''');

      await db.execute('''
        CREATE INDEX idx_investment_transactions_asset
        ON investment_transactions(asset_type, asset_name, deleted_at)
      ''');

      await db.execute('''
        CREATE INDEX idx_investment_price_cache_asset
        ON investment_price_cache(asset_type, asset_name, market)
      ''');
    }

    if (oldVersion < 6) {
      // Track which money account funded each purchase/sale and the unit
      // used for quantity (grams, shares, units, etc.). Existing ledger rows
      // receive safe defaults and all existing data is preserved.
      await db.execute('''
        ALTER TABLE investment_transactions
        ADD COLUMN account_id TEXT
      ''');
      await db.execute('''
        ALTER TABLE investment_transactions
        ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'Cash'
      ''');
      await db.execute('''
        ALTER TABLE investment_transactions
        ADD COLUMN quantity_unit TEXT NOT NULL DEFAULT 'unit'
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_investment_transactions_account
        ON investment_transactions(account_id, transaction_date, deleted_at)
      ''');
    }

    if (oldVersion < 7) {
      // Keep every fetched/verified quote as a dated record. Existing v6
      // cache and investment ledger rows are deliberately left untouched.
      await db.execute('''
        CREATE TABLE investment_price_history (
          id TEXT PRIMARY KEY,
          asset_type TEXT NOT NULL,
          asset_name TEXT NOT NULL,
          symbol TEXT,
          market TEXT NOT NULL DEFAULT 'GLOBAL',
          purity TEXT,
          quote_side TEXT,
          price REAL NOT NULL CHECK (price >= 0),
          currency TEXT NOT NULL DEFAULT 'INR',
          price_unit TEXT NOT NULL DEFAULT 'unit',
          source TEXT NOT NULL,
          price_status TEXT NOT NULL DEFAULT 'historical',
          as_of TEXT NOT NULL,
          fetched_at TEXT NOT NULL,
          granularity TEXT NOT NULL DEFAULT 'snapshot'
        )
      ''');

      await db.execute('''
        CREATE INDEX idx_investment_price_history_asset_date
        ON investment_price_history(asset_type, asset_name, as_of)
      ''');

      await db.execute('''
        CREATE INDEX idx_investment_price_history_market_purity_date
        ON investment_price_history(market, purity, as_of)
      ''');
    }

    if (oldVersion < 8) {
      // Preserve the selected metal purity on every investment ledger entry.
      await db.execute(
        'ALTER TABLE investment_transactions ADD COLUMN purity TEXT',
      );
    }

    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS refund_trackers (
          id TEXT PRIMARY KEY,
          source TEXT NOT NULL,
          reason TEXT NOT NULL,
          expected_amount REAL NOT NULL CHECK (expected_amount > 0),
          blocked_date TEXT NOT NULL,
          annual_interest_rate REAL NOT NULL DEFAULT 6.0,
          interest_source TEXT NOT NULL,
          received_date TEXT,
          actual_received_amount REAL,
          status TEXT NOT NULL DEFAULT 'pending',
          notes TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS autopay_mandates (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          amount REAL NOT NULL CHECK (amount > 0),
          billing_cycle TEXT NOT NULL DEFAULT 'Monthly',
          next_debit_date TEXT NOT NULL,
          account_id TEXT,
          payment_method TEXT NOT NULL DEFAULT 'UPI',
          alert_days_before INTEGER NOT NULL DEFAULT 1,
          is_active INTEGER NOT NULL DEFAULT 1,
          last_alert_for_date TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS detected_notifications (
          id TEXT PRIMARY KEY,
          dedup_hash TEXT NOT NULL UNIQUE,
          source_package TEXT NOT NULL,
          raw_text TEXT NOT NULL,
          parsed_amount REAL NOT NULL,
          is_income INTEGER NOT NULL DEFAULT 0,
          merchant TEXT NOT NULL,
          payment_mode TEXT NOT NULL,
          detected_at TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'pending',
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_refund_trackers_status_date
        ON refund_trackers(status, blocked_date, deleted_at)
      ''');

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_autopay_next_debit
        ON autopay_mandates(is_active, next_debit_date, deleted_at)
      ''');

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_detected_notifications_hash
        ON detected_notifications(dedup_hash, status)
      ''');
    }

    if (oldVersion < 10) {
      await TransactionDeduplicationHelper.deduplicateFinanceTransactions(db);
    }

    if (oldVersion < 11) {
      await db.execute('''
        CREATE TABLE savings_goals (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          target_amount REAL NOT NULL CHECK (target_amount > 0),
          saved_amount REAL NOT NULL DEFAULT 0 CHECK (saved_amount >= 0),
          target_date TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');
    }

    if (oldVersion < 12) {
      final columns = await db.rawQuery(
        'PRAGMA table_info(finance_transactions)',
      );
      final existingCols = columns
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingCols.contains('bill_attachment_path')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_attachment_path TEXT',
        );
      }
      if (!existingCols.contains('bill_attachment_name')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_attachment_name TEXT',
        );
      }
      if (!existingCols.contains('bill_fingerprint')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_fingerprint TEXT',
        );
      }
      if (!existingCols.contains('is_bill_scanned')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN is_bill_scanned INTEGER NOT NULL DEFAULT 0 CHECK (is_bill_scanned IN (0, 1))',
        );
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS coins_ledger (
          id TEXT PRIMARY KEY,
          transaction_id TEXT,
          bill_fingerprint TEXT,
          delta INTEGER NOT NULL,
          reason TEXT NOT NULL,
          description TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_coins_ledger_tx
        ON coins_ledger(transaction_id)
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_coins_ledger_fp
        ON coins_ledger(bill_fingerprint)
      ''');
    }

    if (oldVersion < 13) {
      final refundCols = await db.rawQuery(
        'PRAGMA table_info(refund_trackers)',
      );
      final existingRefundCols = refundCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingRefundCols.contains('refund_type')) {
        await db.execute(
          "ALTER TABLE refund_trackers ADD COLUMN refund_type TEXT NOT NULL DEFAULT 'general'",
        );
      }
      if (!existingRefundCols.contains('source_transaction_id')) {
        await db.execute(
          'ALTER TABLE refund_trackers ADD COLUMN source_transaction_id TEXT',
        );
      }
      if (!existingRefundCols.contains('expected_eta_date')) {
        await db.execute(
          'ALTER TABLE refund_trackers ADD COLUMN expected_eta_date TEXT',
        );
      }
      if (!existingRefundCols.contains('utr_ref')) {
        await db.execute('ALTER TABLE refund_trackers ADD COLUMN utr_ref TEXT');
      }
      if (!existingRefundCols.contains('detection_source')) {
        await db.execute(
          'ALTER TABLE refund_trackers ADD COLUMN detection_source TEXT',
        );
      }
      if (!existingRefundCols.contains('duplicate_group_id')) {
        await db.execute(
          'ALTER TABLE refund_trackers ADD COLUMN duplicate_group_id TEXT',
        );
      }
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_refund_trackers_type_status
        ON refund_trackers(refund_type, status, deleted_at)
      ''');

      final detCols = await db.rawQuery(
        'PRAGMA table_info(detected_notifications)',
      );
      final existingDetCols = detCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingDetCols.contains('utr_ref')) {
        await db.execute(
          'ALTER TABLE detected_notifications ADD COLUMN utr_ref TEXT',
        );
      }
    }

    if (oldVersion < 14) {
      final txCols = await db.rawQuery(
        'PRAGMA table_info(finance_transactions)',
      );
      final existingTxCols = txCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingTxCols.contains('tags')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN tags TEXT',
        );
      }

      await db.execute('''
        CREATE TABLE IF NOT EXISTS lending_entries (
          id TEXT PRIMARY KEY,
          counterparty TEXT NOT NULL,
          direction TEXT NOT NULL CHECK (direction IN ('LENT', 'BORROWED')),
          principal_amount REAL NOT NULL CHECK (principal_amount > 0),
          interest_rate REAL NOT NULL DEFAULT 0,
          interest_type TEXT NOT NULL DEFAULT 'none' CHECK (interest_type IN ('none', 'simple', 'compound')),
          start_date TEXT NOT NULL,
          due_date TEXT,
          reminder_days_before INTEGER NOT NULL DEFAULT 3,
          last_alert_for_date TEXT,
          notes TEXT,
          status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'settled')),
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS lending_repayments (
          id TEXT PRIMARY KEY,
          lending_id TEXT NOT NULL,
          amount REAL NOT NULL CHECK (amount > 0),
          repayment_date TEXT NOT NULL,
          notes TEXT,
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS transaction_splits (
          id TEXT PRIMARY KEY,
          transaction_id TEXT NOT NULL,
          label TEXT NOT NULL,
          category TEXT NOT NULL,
          tags TEXT,
          amount REAL NOT NULL CHECK (amount > 0),
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS category_rules (
          id TEXT PRIMARY KEY,
          pattern TEXT NOT NULL,
          match_type TEXT NOT NULL DEFAULT 'contains' CHECK (match_type IN ('contains', 'prefix', 'regex')),
          category TEXT NOT NULL,
          tags TEXT,
          priority INTEGER NOT NULL DEFAULT 0,
          is_enabled INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS cas_holdings (
          id TEXT PRIMARY KEY,
          folio TEXT NOT NULL,
          amc TEXT NOT NULL,
          scheme_name TEXT NOT NULL,
          isin TEXT,
          units REAL NOT NULL DEFAULT 0,
          nav REAL NOT NULL DEFAULT 0,
          invested_value REAL NOT NULL DEFAULT 0,
          current_value REAL NOT NULL DEFAULT 0,
          cashflows_json TEXT,
          as_of_date TEXT NOT NULL,
          source_file TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_lending_entries_status_due
        ON lending_entries(status, due_date, deleted_at)
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_lending_repayments_lending
        ON lending_repayments(lending_id)
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_transaction_splits_tx
        ON transaction_splits(transaction_id)
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_cas_holdings_folio
        ON cas_holdings(folio, deleted_at)
      ''');
    }

    if (oldVersion < 15) {
      final txCols = await db.rawQuery(
        'PRAGMA table_info(finance_transactions)',
      );
      final existingTxCols = txCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingTxCols.contains('bill_gstin')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_gstin TEXT',
        );
      }
      if (!existingTxCols.contains('bill_invoice_number')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_invoice_number TEXT',
        );
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS safekeeping_entries (
          id TEXT PRIMARY KEY,
          counterparty TEXT NOT NULL CHECK (length(trim(counterparty)) > 0),
          direction TEXT NOT NULL CHECK (direction IN ('given', 'taken')),
          amount REAL NOT NULL CHECK (amount > 0),
          entry_date TEXT NOT NULL,
          notes TEXT,
          status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'returned')),
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        )
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_safekeeping_status_direction
        ON safekeeping_entries(status, direction, deleted_at)
      ''');
    }

    if (oldVersion < 16) {
      final txCols = await db.rawQuery(
        'PRAGMA table_info(finance_transactions)',
      );
      final existingTxCols = txCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingTxCols.contains('bill_content_hash')) {
        await db.execute(
          'ALTER TABLE finance_transactions ADD COLUMN bill_content_hash TEXT',
        );
      }

      final coinCols = await db.rawQuery('PRAGMA table_info(coins_ledger)');
      final existingCoinCols = coinCols
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!existingCoinCols.contains('bill_content_hash')) {
        await db.execute(
          'ALTER TABLE coins_ledger ADD COLUMN bill_content_hash TEXT',
        );
      }
    }

    Future<void> addColIfMissing(
      String table,
      String column,
      String definition,
    ) async {
      final cols = await db.rawQuery('PRAGMA table_info($table)');
      final names = cols
          .map((r) => r['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!names.contains(column)) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN $column $definition',
        );
      }
    }

    if (oldVersion < 17) {
      await addColIfMissing('accounts', 'account_nickname', 'TEXT');
      await addColIfMissing('finance_transactions', 'transaction_time', 'TEXT');
      await addColIfMissing('finance_transactions', 'timezone_offset', 'TEXT');
      await addColIfMissing('lending_entries', 'account_id', 'TEXT');
      await addColIfMissing('lending_repayments', 'account_id', 'TEXT');
      await addColIfMissing('safekeeping_entries', 'account_id', 'TEXT');
    }

    if (oldVersion < 18) {
      await addColIfMissing(
        'finance_transactions',
        'transaction_nickname',
        'TEXT',
      );
    }

    if (oldVersion < 19) {
      await addColIfMissing('lending_entries', 'linked_member_name', 'TEXT');
      await addColIfMissing(
        'lending_entries',
        'linked_member_identifier',
        'TEXT',
      );
      await addColIfMissing(
        'lending_entries',
        'linked_member_status',
        "TEXT NOT NULL DEFAULT 'none'",
      );
      await addColIfMissing(
        'safekeeping_entries',
        'linked_member_name',
        'TEXT',
      );
      await addColIfMissing(
        'safekeeping_entries',
        'linked_member_identifier',
        'TEXT',
      );
      await addColIfMissing(
        'safekeeping_entries',
        'linked_member_status',
        "TEXT NOT NULL DEFAULT 'none'",
      );
    }

    if (oldVersion < 20) {
      await addColIfMissing(
        'investment_transactions',
        'show_on_home',
        'INTEGER NOT NULL DEFAULT 0 CHECK (show_on_home IN (0, 1))',
      );
    }
  }

  // CLOSE DATABASE
  Future<void> close() async {
    // Wait for an in-flight open before closing, avoiding a close/open race.
    final opening = _databaseOpening;
    if (opening != null) {
      try {
        await opening;
      } catch (_) {
        /* Preserve the original open error. */
      }
    }
    final current = _database;
    if (current != null && current.isOpen) await current.close();
    _database = null;
  }
}
