import 'package:material_ui/material_ui.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/transaction_sheets.dart';

enum DetectedTransactionAction { autoFeed, edit, doNothing }

/// Displays the 3-option confirmation dialog for an SMS/Notification detected
/// transaction and executes the user's chosen workflow cleanly:
/// 1) Auto-feed the transaction
/// 2) Edit
/// 3) Do nothing
Future<DetectedTransactionAction?> handleDetectedTransactionPrompt({
  required BuildContext context,
  required DetectedTransactionCandidate candidate,
  required List<FinanceAccount> accounts,
  required Color cardColor,
  required Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
  })
  onSaveTransaction,
  DetectedNotificationRepository? repository,
  String currency = '₹',
}) async {
  final repo = repository ?? DetectedNotificationRepository();
  final action = await showDialog<DetectedTransactionAction>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final isIncome = candidate.isIncome;
      final accent = isIncome
          ? const Color(0xFF159B70)
          : const Color(0xFFE16D55);

      return AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: accent.withValues(alpha: 0.14),
              child: Icon(
                Icons.notifications_active_outlined,
                color: accent,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Transaction Detected',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CurrencyFormatter.formatSigned(
                          candidate.amount,
                          isIncome: isIncome,
                          currency: currency,
                          decimals: 2,
                        ),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        candidate.merchant,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${candidate.sourceApp} • ${candidate.paymentMethod} • ${candidate.category}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  candidate.rawText,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text('Auto-feed the transaction'),
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(DetectedTransactionAction.autoFeed),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(DetectedTransactionAction.edit),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(DetectedTransactionAction.doNothing),
                child: const Text('Do nothing'),
              ),
            ],
          ),
        ],
      );
    },
  );

  if (action == null || action == DetectedTransactionAction.doNothing) {
    await repo.markStatus(candidate.id, 'ignored');
    return DetectedTransactionAction.doNothing;
  }

  if (action == DetectedTransactionAction.autoFeed) {
    await onSaveTransaction(
      title: candidate.merchant,
      category: candidate.category,
      method: candidate.paymentMethod,
      amount: candidate.amount,
      isIncome: candidate.isIncome,
    );
    await repo.markStatus(candidate.id, 'auto_fed');
    return DetectedTransactionAction.autoFeed;
  }

  // Edit option: opens pre-filled AddTransactionSheet so user can refine fields.
  if (!context.mounted) return null;
  var savedEdited = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: LiquidGlassScope.of(context) ? null : cardColor,
    builder: (_) => AddTransactionSheet(
      accounts: accounts,
      initialMode: candidate.isIncome
          ? AddEntryMode.income
          : AddEntryMode.expense,
      initialTitle: candidate.merchant,
      initialAmount: candidate.amount,
      initialCategory: candidate.category,
      initialMethod: candidate.paymentMethod,
      onSaveTransfer: null,
      onSave: ({
        required String title,
        required String category,
        required String method,
        required double amount,
        required bool isIncome,
        String? accountId,
      }) async {
        savedEdited = true;
        await onSaveTransaction(
          title: title,
          category: category,
          method: method,
          amount: amount,
          isIncome: isIncome,
          accountId: accountId,
        );
      },
    ),
  );

  await repo.markStatus(
    candidate.id,
    savedEdited ? 'edited_saved' : 'ignored',
  );
  return savedEdited
      ? DetectedTransactionAction.edit
      : DetectedTransactionAction.doNothing;
}
