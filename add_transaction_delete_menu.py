
from pathlib import Path

root = Path.cwd()
main_path = root / "lib" / "main.dart"
repo_path = root / "lib" / "repositories" / "transaction_repository.dart"
main = main_path.read_text(encoding="utf-8")
repo = repo_path.read_text(encoding="utf-8")

def replace_once(source, old, new, label):
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one match, found {count}. No files written.")
    return source.replace(old, new, 1)

main = replace_once(main,
'''class Transaction {
  final String title;
  final String category;''',
'''class Transaction {
  final String id;
  final String? accountId;
  final String title;
  final String category;''',
"Add UI transaction IDs")

main = replace_once(main,
'''  Transaction({
    required this.title,
    required this.category,''',
'''  Transaction({
    required this.id,
    required this.accountId,
    required this.title,
    required this.category,''',
"Update UI transaction constructor")

main = replace_once(main,
'''          ..addAll(loadedTransactions.map((item) => Transaction(
                title: item.title,''',
'''          ..addAll(loadedTransactions.map((item) => Transaction(
                id: item.id,
                accountId: item.accountId,
                title: item.title,''',
"Map transaction IDs")

delete_method = '''  Future<void> _deleteTransaction(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move transaction to Trash?'),
        content: Text(
          '"${transaction.title}" will be moved to Trash. '
          'You can restore it within your selected retention period.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _transactionRepository.deleteTransaction(transaction.id);
      await _loadFinanceData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction moved to Trash.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete transaction: $error')),
      );
    }
  }

'''
anchor = "  Widget transactionTile(Transaction transaction) {"
if main.count(anchor) != 1:
    raise SystemExit("Could not locate transactionTile method. No files written.")
main = main.replace(anchor, delete_method + anchor, 1)

main = replace_once(main,
'''          Text(
            '${transaction.isIncome ? '+' : '-'}$currency${transaction.amount.toStringAsFixed(0)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget buildTransactions()''',
'''          Text(
            '${transaction.isIncome ? '+' : '-'}$currency${transaction.amount.toStringAsFixed(0)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            tooltip: 'Transaction options',
            onSelected: (value) {
              if (value == 'delete') _deleteTransaction(transaction);
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline),
                    SizedBox(width: 10),
                    Text('Move to Trash'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildTransactions()''',
"Add transaction options menu")

delete_old = '''  // SOFT DELETE: MOVE TO TRASH
  Future<void> deleteTransaction(String id) async {
    final db = await _appDatabase.database;

    final now = DateTime.now().toIso8601String();

    await db.update(
      'finance_transactions',
      {
        'deleted_at': now,
        'updated_at': now,
        'sync_status': 'pending',
      },
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }'''

delete_new = '''  // SOFT DELETE: MOVE TO TRASH AND REVERSE THE LINKED ACCOUNT BALANCE.
  Future<void> deleteTransaction(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final row = rows.first;
      final accountId = row['account_id'] as String?;
      final amount = (row['amount'] as num).toDouble();
      final isIncome = (row['is_income'] as num).toInt() == 1;

      if (accountId != null) {
        final delta = isIncome ? -amount : amount;
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? '
          'WHERE id = ? AND deleted_at IS NULL',
          [delta, now, accountId],
        );
      }

      await txn.update(
        'finance_transactions',
        {
          'deleted_at': now,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
    });
  }'''
repo = replace_once(repo, delete_old, delete_new, "Balance-safe soft delete")

restore_old = '''  // RESTORE TRANSACTION FROM TRASH
  Future<void> restoreTransaction(String id) async {
    final db = await _appDatabase.database;

    await db.update(
      'finance_transactions',
      {
        'deleted_at': null,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
  }'''

restore_new = '''  // RESTORE TRANSACTION FROM TRASH AND REAPPLY THE ACCOUNT BALANCE.
  Future<void> restoreTransaction(String id) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'finance_transactions',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final row = rows.first;
      final accountId = row['account_id'] as String?;
      final amount = (row['amount'] as num).toDouble();
      final isIncome = (row['is_income'] as num).toInt() == 1;

      if (accountId != null) {
        final delta = isIncome ? amount : -amount;
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? '
          'WHERE id = ? AND deleted_at IS NULL',
          [delta, now, accountId],
        );
      }

      await txn.update(
        'finance_transactions',
        {
          'deleted_at': null,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
    });
  }'''
repo = replace_once(repo, restore_old, restore_new, "Balance-safe restore")

# Persist only after every source block has matched exactly once.
main_path.write_text(main, encoding="utf-8")
repo_path.write_text(repo, encoding="utf-8")
print("Updated lib/main.dart: transaction IDs, 3-dot menu, delete confirmation.")
print("Updated transaction_repository.dart: atomic balance-safe delete and restore.")
print("Run flutter analyze and flutter test --concurrency=1 --reporter expanded.")
