import 'package:shared_preferences/shared_preferences.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/repositories/transfer_repository.dart';
import 'package:mymoney/repositories/investment_repository.dart';

class TrashCleanupResult {
  final int deletedTransactions;
  final int deletedTransfers;
  final int deletedAccounts;
  final int deletedInvestmentTransactions;
  final int accountsProtected;

  const TrashCleanupResult({
    required this.deletedTransactions,
    this.deletedTransfers = 0,
    required this.deletedAccounts,
    this.deletedInvestmentTransactions = 0,
    required this.accountsProtected,
  });
}

class TrashService {
  TrashService._();

  static final TrashService instance = TrashService._();

  static const List<int> availableRetentionDays = [3, 7, 21, 30];

  static const String _retentionKey = 'trash_retention_days';

  static const int defaultRetentionDays = 7;

  final AppDatabase _database = AppDatabase.instance;

  final TransactionRepository _transactions = TransactionRepository();

  final TransferRepository _transfers = TransferRepository();

  final AccountRepository _accounts = AccountRepository();

  final InvestmentRepository _investments = InvestmentRepository();

  // GET CURRENT RETENTION PERIOD
  Future<int> getRetentionDays() async {
    final prefs = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_retentionKey);

    final days = prefs.getInt(key) ?? defaultRetentionDays;

    return availableRetentionDays.contains(days) ? days : defaultRetentionDays;
  }

  // SAVE RETENTION PERIOD
  Future<void> setRetentionDays(int days) async {
    if (!availableRetentionDays.contains(days)) {
      throw ArgumentError('Retention must be 3, 7, 21 or 30 days.');
    }

    final prefs = await SharedPreferences.getInstance();
    final key = AccountStorageService.instance.scopedPrefKey(_retentionKey);
    await prefs.setInt(key, days);
  }

  // CALCULATE EXPIRY DATE
  Future<DateTime> getExpiryDate(String deletedAt) async {
    final retentionDays = await getRetentionDays();

    return DateTime.parse(deletedAt).add(Duration(days: retentionDays));
  }

  // GET REMAINING TIME
  Future<Duration> getRemainingTime(String deletedAt) async {
    final expiryDate = await getExpiryDate(deletedAt);
    final remaining = expiryDate.difference(DateTime.now());

    return remaining.isNegative ? Duration.zero : remaining;
  }

  // CHECK WHETHER AN ITEM HAS EXPIRED
  Future<bool> hasExpired(String deletedAt) async {
    final expiryDate = await getExpiryDate(deletedAt);

    return !expiryDate.isAfter(DateTime.now());
  }

  // PERMANENTLY CLEAN UP EXPIRED ITEMS
  Future<TrashCleanupResult> cleanupExpiredItems() async {
    final db = await _database.database;
    final now = DateTime.now();

    final retentionDays = await getRetentionDays();
    final expiryLimit = now.subtract(Duration(days: retentionDays));

    int deletedTransactions = 0;
    int deletedTransfers = 0;
    int deletedAccounts = 0;
    int deletedInvestmentTransactions = 0;
    int accountsProtected = 0;

    // First remove expired deleted transactions.
    final expiredTransactions = await db.query(
      'finance_transactions',
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at <= ?',
      whereArgs: [expiryLimit.toIso8601String()],
    );

    for (final row in expiredTransactions) {
      final id = row['id'] as String;

      await _transactions.permanentlyDeleteTransaction(id);
      deletedTransactions++;
    }

    // Remove expired deleted transfers without touching account balances.
    final expiredTransfers = await db.query(
      'transfers',
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at <= ?',
      whereArgs: [expiryLimit.toIso8601String()],
    );

    for (final row in expiredTransfers) {
      final id = row['id'] as String;

      await _transfers.permanentlyDeleteTransfer(id);
      deletedTransfers++;
    }

    // Investment records use the same retention setting. They are ledger
    // records only: cleanup must never modify money-account balances.
    final expiredInvestmentTransactions = await db.query(
      'investment_transactions',
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at <= ?',
      whereArgs: [expiryLimit.toIso8601String()],
    );

    for (final row in expiredInvestmentTransactions) {
      final id = row['id'] as String;
      try {
        await _investments.permanentlyDeleteActivity(id);
        deletedInvestmentTransactions++;
      } on StateError {
        // Keep a ledger record if removing it would compromise holdings.
      }
    }

    // Then process expired deleted accounts.
    final expiredAccounts = await db.query(
      'accounts',
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at <= ?',
      whereArgs: [expiryLimit.toIso8601String()],
    );

    for (final row in expiredAccounts) {
      final id = row['id'] as String;

      try {
        await _accounts.permanentlyDeleteAccount(id);
        deletedAccounts++;
      } on StateError {
        // Preserve accounts with remaining transaction
        // or transfer history.
        accountsProtected++;
      }
    }

    return TrashCleanupResult(
      deletedTransactions: deletedTransactions,
      deletedTransfers: deletedTransfers,
      deletedAccounts: deletedAccounts,
      deletedInvestmentTransactions: deletedInvestmentTransactions,
      accountsProtected: accountsProtected,
    );
  }
}
