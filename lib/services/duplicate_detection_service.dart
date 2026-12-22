import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AlertMatchKind {
  none,
  autoMergeSamePayment,
  probableDuplicate,
  ambiguousDuplicate,
  refundCreditMatch,
}

class AlertMatchResult {
  final AlertMatchKind kind;
  final DetectedTransactionCandidate? existingCandidate;
  final DetectedTransactionCandidate? mergedCandidate;
  final RefundRecord? matchedPendingRefund;
  final String reason;

  const AlertMatchResult({
    required this.kind,
    this.existingCandidate,
    this.mergedCandidate,
    this.matchedPendingRefund,
    this.reason = '',
  });

  static const AlertMatchResult none = AlertMatchResult(
    kind: AlertMatchKind.none,
  );
}

class LedgerDuplicateAlert {
  final String groupId;
  final List<Transaction> transactions;
  final Transaction primaryTransaction;
  final List<Transaction> extraTransactions;
  final bool isAmbiguous;
  final String reason;

  const LedgerDuplicateAlert({
    required this.groupId,
    required this.transactions,
    required this.primaryTransaction,
    required this.extraTransactions,
    required this.isAmbiguous,
    required this.reason,
  });

  double get singleAmount => primaryTransaction.amount;
  double get totalExtraAmount =>
      extraTransactions.fold(0.0, (sum, tx) => sum + tx.amount);
  int get occurrenceCount => transactions.length;
  String get merchant => primaryTransaction.title;
}

class RefundCreditMatchAlert {
  final Transaction creditTransaction;
  final RefundRecord pendingRefund;

  const RefundCreditMatchAlert({
    required this.creditTransaction,
    required this.pendingRefund,
  });
}

/// Smart Duplicate Charge & Refund Tracker engine.
///
/// Core guarantees:
/// 1. Same 12-digit UPI Ref/UTR/RRN OR cross-source (UPI app + Bank SMS)
///    same amount within 2 minutes -> AUTO-MERGE into 1 single transaction
///    (merchant from UPI app, bank/account details from Bank SMS).
/// 2. Different UTR OR same source OR same amount + merchant within 1-15 min
///    -> flag as probable duplicate charge (never silently dropped).
/// 3. Missing UTR across different sources within 2-15 min -> ambiguous
///    1-tap choice: Same payment (Merge) vs Charged twice (Track Refund).
/// 4. Incoming credit matching a pending duplicate refund -> 1-tap auto-match.
class DuplicateDetectionService {
  DuplicateDetectionService._();

  static const Duration autoMergeWindow = Duration(minutes: 2);
  static const Duration duplicateWindow = Duration(minutes: 15);
  static const Duration sameUtrWindow = Duration(hours: 24);
  static const double _amountTolerance = 0.01;

  static const String _dismissedPairsKey = 'mymoney_dismissed_dup_groups_v1';
  static const String _dismissedCreditMatchesKey =
      'mymoney_dismissed_credit_matches_v1';

  /// Evaluates a newly received SMS/UPI notification candidate against recent
  /// alerts and pending duplicate refunds.
  static AlertMatchResult evaluateIncomingCandidate({
    required DetectedTransactionCandidate incoming,
    required List<DetectedTransactionCandidate> recentCandidates,
    List<RefundRecord> pendingRefunds = const [],
  }) {
    // Incoming credit: check if it matches a pending duplicate refund.
    if (incoming.isIncome && pendingRefunds.isNotEmpty) {
      final matched = matchRefundForCredit(
        amount: incoming.amount,
        creditDate: incoming.detectedAt,
        pendingRefunds: pendingRefunds,
      );
      if (matched != null) {
        return AlertMatchResult(
          kind: AlertMatchKind.refundCreditMatch,
          matchedPendingRefund: matched,
          reason:
              'Matches pending refund of ${matched.expectedAmount.toStringAsFixed(2)} for ${matched.source}',
        );
      }
    }

    AlertMatchResult? bestDuplicate;
    AlertMatchResult? bestAmbiguous;

    for (final existing in recentCandidates) {
      if (existing.id == incoming.id) continue;
      if (existing.status == 'ignored') continue;
      if (existing.isIncome != incoming.isIncome) continue;
      if ((existing.amount - incoming.amount).abs() >= _amountTolerance) {
        continue;
      }

      final gap = existing.detectedAt.difference(incoming.detectedAt).abs();
      final utrA = _normalizeUtr(existing.utrRef);
      final utrB = _normalizeUtr(incoming.utrRef);
      final hasBothUtr = utrA != null && utrB != null;
      final sameUtr = hasBothUtr && utrA == utrB;
      final diffUtr = hasBothUtr && utrA != utrB;

      final isCrossChannel =
          (existing.isBankSms && incoming.isUpiApp) ||
          (existing.isUpiApp && incoming.isBankSms);
      final isSameChannel = existing.isBankSms == incoming.isBankSms &&
          existing.sourceApp.toLowerCase() == incoming.sourceApp.toLowerCase();

      // Rule 1a: Exact same UTR/Ref/RRN -> ALWAYS auto-merge.
      if (sameUtr && gap <= sameUtrWindow) {
        return AlertMatchResult(
          kind: AlertMatchKind.autoMergeSamePayment,
          existingCandidate: existing,
          mergedCandidate: mergeCandidates(existing, incoming),
          reason: 'Same UPI Ref / UTR ($utrA) — auto-merged into 1 payment.',
        );
      }

      // Rule 1b: Different sources (UPI app + Bank SMS) within 2 min, no conflicting UTR
      // -> AUTO-MERGE silently into 1 transaction.
      if (isCrossChannel && !diffUtr && gap <= autoMergeWindow) {
        return AlertMatchResult(
          kind: AlertMatchKind.autoMergeSamePayment,
          existingCandidate: existing,
          mergedCandidate: mergeCandidates(existing, incoming),
          reason:
              '${existing.sourceApp} + ${incoming.sourceApp} matched within 2 minutes — auto-merged.',
        );
      }

      // Rule 2: Different UTR OR same source channel within 15 min -> Probable duplicate!
      if (!incoming.isIncome && gap <= duplicateWindow) {
        if (diffUtr) {
          bestDuplicate = AlertMatchResult(
            kind: AlertMatchKind.probableDuplicate,
            existingCandidate: existing,
            reason:
                'Two different UTR refs ($utrA vs $utrB) for the same amount.',
          );
          break;
        }
        if (isSameChannel) {
          bestDuplicate ??= AlertMatchResult(
            kind: AlertMatchKind.probableDuplicate,
            existingCandidate: existing,
            reason:
                'Multiple ${incoming.sourceApp} debits of the same amount within ${gap.inMinutes.clamp(1, 15)} min.',
          );
          continue;
        }
        // Cross-channel, missing UTR, between 2 and 15 min -> Ambiguous choice.
        if (isCrossChannel && gap > autoMergeWindow) {
          bestAmbiguous ??= AlertMatchResult(
            kind: AlertMatchKind.ambiguousDuplicate,
            existingCandidate: existing,
            reason:
                '${existing.sourceApp} & ${incoming.sourceApp} alerts are ${gap.inMinutes} min apart without matching UTR.',
          );
        }
      }
    }

    return bestDuplicate ?? bestAmbiguous ?? AlertMatchResult.none;
  }

  /// Merges two alerts for the same payment, keeping the cleaner merchant name
  /// from the UPI app and bank/account details from the Bank SMS.
  static DetectedTransactionCandidate mergeCandidates(
    DetectedTransactionCandidate first,
    DetectedTransactionCandidate second,
  ) {
    final upi = first.isUpiApp
        ? first
        : (second.isUpiApp ? second : first);
    final sms = first.isBankSms
        ? first
        : (second.isBankSms ? second : second);

    final mergedMerchant = _isGenericMerchant(upi.merchant)
        ? ( _isGenericMerchant(sms.merchant) ? upi.merchant : sms.merchant )
        : upi.merchant;
    final mergedPaymentMode = sms.paymentMethod.isNotEmpty
        ? sms.paymentMethod
        : upi.paymentMethod;
    final mergedUtr = _normalizeUtr(sms.utrRef) ?? _normalizeUtr(upi.utrRef);
    final mergedCategory = upi.category != 'Other'
        ? upi.category
        : sms.category;
    final earliestTime = first.detectedAt.isBefore(second.detectedAt)
        ? first.detectedAt
        : second.detectedAt;

    return first.copyWith(
      merchant: mergedMerchant,
      paymentMethod: mergedPaymentMode,
      category: mergedCategory,
      utrRef: mergedUtr,
      detectedAt: earliestTime,
      rawText: '${upi.rawText} | ${sms.rawText}',
    );
  }

  /// Scans ledger transactions for probable duplicate/triple charges within
  /// a 1–15 minute window (never flagging transfers or investments).
  static List<LedgerDuplicateAlert> detectLedgerDuplicates(
    List<Transaction> transactions, {
    Set<String> dismissedGroupIds = const {},
    Set<String> alreadyTrackedTxIds = const {},
  }) {
    final expenses = transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              !tx.isTransfer &&
              !tx.isInvestment &&
              tx.amount > 0,
        )
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final visited = <String>{};
    final alerts = <LedgerDuplicateAlert>[];

    for (var i = 0; i < expenses.length; i++) {
      final anchor = expenses[i];
      if (visited.contains(anchor.id)) continue;

      final group = <Transaction>[anchor];
      for (var j = i + 1; j < expenses.length; j++) {
        final other = expenses[j];
        if (visited.contains(other.id)) continue;
        final gap = other.date.difference(anchor.date).abs();
        if (gap > duplicateWindow) break;
        if ((other.amount - anchor.amount).abs() >= _amountTolerance) continue;

        final sameMerchant = _normalizedMerchant(anchor.title) ==
            _normalizedMerchant(other.title);
        final sameCategory = anchor.category.toLowerCase() ==
            other.category.toLowerCase();
        final sameMethod =
            anchor.method.toLowerCase() == other.method.toLowerCase();

        if (sameMerchant || (sameCategory && sameMethod)) {
          group.add(other);
        }
      }

      if (group.length < 2) continue;

      for (final tx in group) {
        visited.add(tx.id);
      }

      final sortedIds = group.map((t) => t.id).toList()..sort();
      final groupId = 'dup_${sortedIds.join('_')}';
      if (dismissedGroupIds.contains(groupId)) continue;

      final extra = group.skip(1).toList();
      final allExtrasTracked = extra.every(
        (tx) => alreadyTrackedTxIds.contains(tx.id),
      );
      if (allExtrasTracked) continue;

      final utrSet = group
          .map((tx) => NotificationTransactionParser.extractUtrRef(tx.title))
          .whereType<String>()
          .toSet();
      final sameSource =
          group.map((tx) => tx.method.toLowerCase()).toSet().length == 1;
      final isAmbiguous = !sameSource && utrSet.isEmpty;

      final countLabel = group.length == 2
          ? 'twice'
          : '${group.length} times';
      final reason = utrSet.length > 1
          ? 'Charged $countLabel with different UTR references.'
          : (sameSource
                ? 'Charged $countLabel via ${anchor.method} within 15 minutes.'
                : 'Same amount detected $countLabel within 15 minutes.');

      alerts.add(
        LedgerDuplicateAlert(
          groupId: groupId,
          transactions: group,
          primaryTransaction: anchor,
          extraTransactions: extra,
          isAmbiguous: isAmbiguous,
          reason: reason,
        ),
      );
    }

    return alerts;
  }

  /// Finds the best pending refund matching an incoming credit transaction.
  static RefundRecord? matchRefundForCredit({
    required double amount,
    required DateTime creditDate,
    required List<RefundRecord> pendingRefunds,
  }) {
    final candidates = pendingRefunds.where((r) {
      if (r.isReceived) return false;
      if ((r.expectedAmount - amount).abs() >= _amountTolerance) return false;
      final blockedDay = DateTime(
        r.blockedDate.year,
        r.blockedDate.month,
        r.blockedDate.day,
      );
      final creditDay = DateTime(
        creditDate.year,
        creditDate.month,
        creditDate.day,
      );
      return !creditDay.isBefore(blockedDay);
    }).toList();

    if (candidates.isEmpty) return null;
    // Prefer duplicate-charge refunds first, then oldest blocked date.
    candidates.sort((a, b) {
      if (a.isDuplicateCharge != b.isDuplicateCharge) {
        return a.isDuplicateCharge ? -1 : 1;
      }
      return a.blockedDate.compareTo(b.blockedDate);
    });
    return candidates.first;
  }

  /// Scans recent ledger credits against pending duplicate refunds.
  static List<RefundCreditMatchAlert> detectRefundCreditMatches({
    required List<Transaction> transactions,
    required List<RefundRecord> refunds,
    Set<String> dismissedMatchKeys = const {},
  }) {
    final pendingDuplicates = refunds
        .where((r) => !r.isReceived && r.isDuplicateCharge)
        .toList();
    if (pendingDuplicates.isEmpty) return const [];

    final credits = transactions
        .where((tx) => tx.isIncome && !tx.isTransfer && !tx.isInvestment)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final usedRefundIds = <String>{};
    final matches = <RefundCreditMatchAlert>[];

    for (final tx in credits) {
      final available = pendingDuplicates
          .where((r) => !usedRefundIds.contains(r.id))
          .toList();
      final match = matchRefundForCredit(
        amount: tx.amount,
        creditDate: tx.date,
        pendingRefunds: available,
      );
      if (match == null) continue;
      final key = '${match.id}:${tx.id}';
      if (dismissedMatchKeys.contains(key)) continue;
      usedRefundIds.add(match.id);
      matches.add(
        RefundCreditMatchAlert(creditTransaction: tx, pendingRefund: match),
      );
    }

    return matches;
  }

  static Future<Set<String>> loadDismissedGroups() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_dismissedPairsKey) ?? const []).toSet();
  }

  static Future<void> dismissGroup(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_dismissedPairsKey) ?? const []).toSet()
      ..add(groupId);
    await prefs.setStringList(_dismissedPairsKey, set.toList());
  }

  static Future<Set<String>> loadDismissedCreditMatches() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_dismissedCreditMatchesKey) ?? const [])
        .toSet();
  }

  static Future<void> dismissCreditMatch(String refundId, String txId) async {
    final prefs = await SharedPreferences.getInstance();
    final set =
        (prefs.getStringList(_dismissedCreditMatchesKey) ?? const []).toSet()
          ..add('$refundId:$txId');
    await prefs.setStringList(_dismissedCreditMatchesKey, set.toList());
  }

  static String? _normalizeUtr(String? utr) {
    final trimmed = utr?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _normalizedMerchant(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _isGenericMerchant(String name) {
    final lower = name.toLowerCase();
    return lower.isEmpty ||
        lower.endsWith('payment') ||
        lower.endsWith('credit') ||
        lower == 'transaction' ||
        lower == 'bank sms';
  }
}
