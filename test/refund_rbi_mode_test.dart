import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/services/refund_mode_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('RbiTransactionType deadline mapping', () {
    test('T+1 types have 1 calendar day deadline', () {
      expect(RbiTransactionType.upiP2p.deadlineDays, 1);
      expect(RbiTransactionType.imps.deadlineDays, 1);
      expect(RbiTransactionType.cardToCard.deadlineDays, 1);
    });

    test('T+5 types have 5 calendar days deadline', () {
      expect(RbiTransactionType.upiMerchant.deadlineDays, 5);
      expect(RbiTransactionType.atmCash.deadlineDays, 5);
      expect(RbiTransactionType.cardPosEcom.deadlineDays, 5);
    });

    test('fromStorageKey round-trips and ignores unknown values', () {
      for (final type in RbiTransactionType.values) {
        expect(RbiTransactionType.fromStorageKey(type.storageKey), type);
      }
      expect(RbiTransactionType.fromStorageKey(null), isNull);
      expect(RbiTransactionType.fromStorageKey(''), isNull);
      expect(RbiTransactionType.fromStorageKey('invalid_type'), isNull);
    });
  });

  group('RefundRecord RBI due date & compensation math', () {
    test('T+1 pending: within deadline, due today, and overdue', () {
      final record = RefundRecord(
        id: 'r1',
        source: 'GPay P2P',
        reason: 'Failed transfer',
        expectedAmount: 2500,
        blockedDate: DateTime(2026, 12, 24, 23, 55),
        rbiTransactionType: RbiTransactionType.upiP2p,
      );

      expect(record.rbiDueDate, DateTime(2026, 12, 25));

      // Same day as transaction (1 day remaining -> due tomorrow)
      expect(
        record.rbiDaysRemaining(asOf: DateTime(2026, 12, 24, 23, 59)),
        1,
      );
      expect(
        record.rbiStatus(asOf: DateTime(2026, 12, 24, 23, 59)),
        RbiRefundStatus.withinDeadline,
      );
      expect(
        record.rbiEstimatedCompensation(asOf: DateTime(2026, 12, 24, 23, 59)),
        0,
      );

      // Due date (even late evening is still within deadline, ₹0)
      expect(
        record.rbiDaysRemaining(asOf: DateTime(2026, 12, 25, 22, 0)),
        0,
      );
      expect(
        record.rbiStatus(asOf: DateTime(2026, 12, 25, 22, 0)),
        RbiRefundStatus.withinDeadline,
      );
      expect(
        record.rbiEstimatedCompensation(asOf: DateTime(2026, 12, 25, 22, 0)),
        0,
      );

      // 1 day past due (early morning counts as 1 calendar day overdue)
      expect(
        record.rbiOverdueDays(asOf: DateTime(2026, 12, 26, 0, 5)),
        1,
      );
      expect(
        record.rbiStatus(asOf: DateTime(2026, 12, 26, 0, 5)),
        RbiRefundStatus.overdue,
      );
      expect(
        record.rbiEstimatedCompensation(asOf: DateTime(2026, 12, 26, 0, 5)),
        100,
      );

      // 4 days past due -> ₹400
      expect(
        record.rbiOverdueDays(asOf: DateTime(2026, 12, 29)),
        4,
      );
      expect(
        record.rbiEstimatedCompensation(asOf: DateTime(2026, 12, 29)),
        400,
      );
    });

    test('T+5 pending and settled on-time vs late', () {
      final base = RefundRecord(
        id: 'r2',
        source: 'Swiggy UPI',
        reason: 'Debited but order failed',
        expectedAmount: 850,
        blockedDate: DateTime(2026, 12, 20),
        rbiTransactionType: RbiTransactionType.upiMerchant,
      );

      expect(base.rbiDueDate, DateTime(2026, 12, 25));
      expect(base.rbiDaysRemaining(asOf: DateTime(2026, 12, 23)), 2);
      expect(base.rbiStatus(asOf: DateTime(2026, 12, 23)), RbiRefundStatus.withinDeadline);

      // Refunded exactly on due date -> on time, ₹0
      final onTime = base.copyWith(
        status: 'received',
        receivedDate: DateTime(2026, 12, 25, 19, 30),
        actualReceivedAmount: 850,
      );
      expect(onTime.rbiStatus(), RbiRefundStatus.refundedOnTime);
      expect(onTime.rbiOverdueDays(), 0);
      expect(onTime.rbiEstimatedCompensation(), 0);

      // Refunded 3 calendar days late -> ₹300
      final late = base.copyWith(
        status: 'received',
        receivedDate: DateTime(2026, 12, 28, 9, 0),
        actualReceivedAmount: 850,
      );
      expect(late.rbiStatus(), RbiRefundStatus.refundedLate);
      expect(late.rbiOverdueDays(), 3);
      expect(late.rbiEstimatedCompensation(), 300);
    });

    test('legacy records without RBI transaction type remain compatible', () {
      final legacy = RefundRecord.fromMap({
        'id': 'legacy_1',
        'source': 'Amazon',
        'reason': 'Returned item',
        'expected_amount': 1200.0,
        'blocked_date': DateTime(2026, 12, 10).toIso8601String(),
        'status': 'pending',
        'notes': 'Order #12345',
      });

      expect(legacy.rbiTransactionType, isNull);
      expect(legacy.rbiDueDate, isNull);
      expect(legacy.rbiDaysRemaining(), isNull);
      expect(legacy.rbiOverdueDays(), 0);
      expect(legacy.rbiEstimatedCompensation(), 0);
      expect(legacy.rbiStatus(), isNull);
      expect(legacy.displayNotes, 'Order #12345');
    });

    test('RBI transaction type round-trips cleanly via notes marker', () {
      final original = RefundRecord(
        id: 'r3',
        source: 'HDFC ATM',
        reason: 'Cash not dispensed',
        expectedAmount: 5000,
        blockedDate: DateTime(2026, 12, 24),
        notes: 'ATM ID 9821',
        refundType: RefundRecord.typeDuplicateCharge,
        utrRef: 'UTR123456',
        rbiTransactionType: RbiTransactionType.atmCash,
      );

      final map = original.toMap();
      // Simulate a legacy DB / remote row without a dedicated rbi column
      map.remove('rbi_transaction_type');
      final restored = RefundRecord.fromMap(map);

      expect(restored.rbiTransactionType, RbiTransactionType.atmCash);
      expect(restored.refundType, RefundRecord.typeDuplicateCharge);
      expect(restored.utrRef, 'UTR123456');
      expect(restored.displayNotes, 'ATM ID 9821');
    });

    test('RbiRefundSummary aggregates counts and compensation accurately', () {
      final asOf = DateTime(2026, 12, 27);
      final records = [
        // Untagged legacy
        RefundRecord(
          id: 'u1',
          source: 'Legacy',
          reason: 'General',
          expectedAmount: 500,
          blockedDate: DateTime(2026, 12, 20),
        ),
        // T+1 overdue by 2 days (due 25 Dec, asOf 27 Dec) -> ₹200
        RefundRecord(
          id: 'o1',
          source: 'IMPS',
          reason: 'Failed',
          expectedAmount: 1000,
          blockedDate: DateTime(2026, 12, 24),
          rbiTransactionType: RbiTransactionType.imps,
        ),
        // T+5 within deadline (due 29 Dec) -> ₹0
        RefundRecord(
          id: 'w1',
          source: 'Card PoS',
          reason: 'Double swipe',
          expectedAmount: 2000,
          blockedDate: DateTime(2026, 12, 24),
          rbiTransactionType: RbiTransactionType.cardPosEcom,
        ),
        // T+1 refunded late by 3 days (due 21 Dec, rec 24 Dec) -> ₹300
        RefundRecord(
          id: 'l1',
          source: 'Card-to-Card',
          reason: 'Delayed',
          expectedAmount: 1500,
          blockedDate: DateTime(2026, 12, 20),
          receivedDate: DateTime(2026, 12, 24),
          actualReceivedAmount: 1500,
          status: 'received',
          rbiTransactionType: RbiTransactionType.cardToCard,
        ),
        // T+1 refunded on time (due 21 Dec, rec 21 Dec) -> ₹0
        RefundRecord(
          id: 't1',
          source: 'UPI P2P',
          reason: 'Reversed',
          expectedAmount: 300,
          blockedDate: DateTime(2026, 12, 20),
          receivedDate: DateTime(2026, 12, 21),
          actualReceivedAmount: 300,
          status: 'received',
          rbiTransactionType: RbiTransactionType.upiP2p,
        ),
      ];

      final summary = RbiRefundSummary.fromRecords(records, asOf: asOf);
      expect(summary.untaggedCount, 1);
      expect(summary.trackedCount, 4);
      expect(summary.overdueCount, 1);
      expect(summary.withinDeadlineCount, 1);
      expect(summary.refundedLateCount, 1);
      expect(summary.refundedOnTimeCount, 1);
      expect(summary.activeOverdueCompensation, 200);
      expect(summary.totalEstimatedCompensation, 500);
    });
  });

  group('RefundModePreferences persistence & sync', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to standard mode and persists switching', () async {
      final prefs = RefundModePreferences.instance;
      await prefs.load(accountId: 'acc_test_1');
      expect(prefs.mode, RefundTrackingMode.standard);
      expect(prefs.isRbiProtectionMode, isFalse);

      await prefs.setMode(
        RefundTrackingMode.rbiProtection,
        accountId: 'acc_test_1',
      );
      expect(prefs.mode, RefundTrackingMode.rbiProtection);
      expect(prefs.isRbiProtectionMode, isTrue);

      final syncMap = await prefs.profileSettingsForSync('acc_test_1');
      expect(syncMap, {'refund_tracking_mode': 'rbi_protection'});

      await prefs.applyProfileSettings(
        {'refund_tracking_mode': 'standard'},
        accountId: 'acc_test_1',
      );
      expect(prefs.mode, RefundTrackingMode.standard);
    });
  });

  group('RBI Expected Refund & Compound Interest math', () {
    test('Expected Refund = originalAmount + compensation (no interest added)', () {
      // Blocked Dec 1, T+5 -> due Dec 6. As of Dec 31 -> 30 days blocked, 25 days overdue -> ₹2,500 comp.
      final blocked = DateTime(2026, 12, 1);
      final asOf = DateTime(2026, 12, 31);
      final record = RefundRecord(
        id: 'xyz_2',
        source: 'xyz 2',
        reason: 'Failed merchant payment',
        expectedAmount: 100.0,
        blockedDate: blocked,
        annualInterestRate: 6.0,
        rbiTransactionType: RbiTransactionType.upiMerchant,
      );

      expect(record.isRbiTracked, isTrue);
      expect(record.daysBlocked(asOf: asOf), 30);
      expect(record.rbiOverdueDays(asOf: asOf), 25);
      expect(record.rbiEstimatedCompensation(asOf: asOf), 2500.0);

      // Expected Refund includes compensation but NO interest
      expect(record.effectiveExpectedRefund(asOf: asOf), 2600.0);
      expect(record.finalExpectedAmount(asOf: asOf), 2600.0);

      // Est. Interest stays on the original blocked amount (₹100.00)
      final expectedSimpleInterest = 100.0 * 0.06 * (30 / 365.0);
      expect(
        record.estimatedInterest(asOf: asOf),
        closeTo(expectedSimpleInterest, 0.0001),
      );
      // Verify it is NOT computed on ₹2,600.00
      expect(record.estimatedInterest(asOf: asOf), lessThan(1.0));

      // Received difference for RBI record compares against ₹2,600.00 (no interest)
      final settled = record.copyWith(
        status: 'received',
        receivedDate: asOf,
        actualReceivedAmount: 2600.0,
      );
      expect(settled.differenceVsExpectedWithInterest(), 0.0);
    });

    test('Standard Mode record keeps Expected Refund and Final Expected unchanged', () {
      final blocked = DateTime(2026, 12, 1);
      final asOf = DateTime(2026, 12, 31);
      final standard = RefundRecord(
        id: 'xyz',
        source: 'xyz',
        reason: 'General refund',
        expectedAmount: 100.0,
        blockedDate: blocked,
        annualInterestRate: 6.0,
      );

      final expectedSimpleInterest = 100.0 * 0.06 * (30 / 365.0);
      expect(standard.isRbiTracked, isFalse);
      expect(standard.effectiveExpectedRefund(asOf: asOf), 100.0);
      expect(
        standard.estimatedInterest(asOf: asOf),
        closeTo(expectedSimpleInterest, 0.0001),
      );
      expect(
        standard.finalExpectedAmount(asOf: asOf),
        closeTo(100.0 + expectedSimpleInterest, 0.0001),
      );
    });

    test('Compound interest on increasing daily amount matches daily recurrence', () {
      final blocked = DateTime(2026, 12, 1);
      final asOf = DateTime(2026, 12, 31); // 30 days blocked, T+5 => 25 overdue days
      final record = RefundRecord(
        id: 'xyz_2_compound',
        source: 'xyz 2',
        reason: 'Failed UPI merchant',
        expectedAmount: 100.0,
        blockedDate: blocked,
        annualInterestRate: 6.0,
        rbiTransactionType: RbiTransactionType.upiMerchant,
      );

      // Manual daily recurrence
      final dailyRate = 0.06 / 365.0;
      var balance = 100.0;
      var principalPlusComp = 100.0;
      for (var day = 1; day <= 30; day++) {
        if (day > 5) {
          balance += 100.0;
          principalPlusComp += 100.0;
        }
        balance *= (1.0 + dailyRate);
      }
      final expectedCompound = balance - principalPlusComp;

      final actualCompound =
          record.compoundInterestOnIncreasingDailyAmount(asOf: asOf);
      expect(actualCompound, closeTo(expectedCompound, 0.00001));
      // Strictly greater than simple interest on original ₹100.00
      expect(actualCompound, greaterThan(record.estimatedInterest(asOf: asOf)));
      expect(principalPlusComp, 2600.0);
    });

    test('Compound interest safely handles zero/negative/non-finite inputs', () {
      final baseDate = DateTime(2026, 12, 20);

      // Same day (0 days blocked)
      final zeroDays = RefundRecord(
        id: 'e1',
        source: 'Test',
        reason: 'Same day',
        expectedAmount: 100.0,
        blockedDate: baseDate,
        annualInterestRate: 6.0,
        rbiTransactionType: RbiTransactionType.upiP2p,
      );
      expect(
        zeroDays.compoundInterestOnIncreasingDailyAmount(asOf: baseDate),
        0.0,
      );
      // Negative day span (asOf before blockedDate)
      expect(
        zeroDays.compoundInterestOnIncreasingDailyAmount(
          asOf: baseDate.subtract(const Duration(days: 5)),
        ),
        0.0,
      );

      // Zero rate
      final zeroRate = zeroDays.copyWith(annualInterestRate: 0.0);
      expect(
        zeroRate.compoundInterestOnIncreasingDailyAmount(
          asOf: baseDate.add(const Duration(days: 10)),
        ),
        0.0,
      );

      // NaN rate / amount
      final nanRate = zeroDays.copyWith(annualInterestRate: double.nan);
      expect(
        nanRate.compoundInterestOnIncreasingDailyAmount(
          asOf: baseDate.add(const Duration(days: 10)),
        ),
        0.0,
      );
      final infAmount = zeroDays.copyWith(expectedAmount: double.infinity);
      expect(
        infAmount.compoundInterestOnIncreasingDailyAmount(
          asOf: baseDate.add(const Duration(days: 10)),
        ),
        0.0,
      );
      final negAmount = zeroDays.copyWith(expectedAmount: -50.0);
      expect(
        negAmount.compoundInterestOnIncreasingDailyAmount(
          asOf: baseDate.add(const Duration(days: 10)),
        ),
        0.0,
      );
    });

    test('RefundPortfolioSummary uses effectiveExpectedRefund without adding interest', () {
      final blocked = DateTime(2026, 12, 1);
      final asOf = DateTime(2026, 12, 31);
      final records = [
        RefundRecord(
          id: 'std',
          source: 'xyz',
          reason: 'Standard',
          expectedAmount: 100.0,
          blockedDate: blocked,
          annualInterestRate: 6.0,
        ),
        RefundRecord(
          id: 'rbi',
          source: 'xyz 2',
          reason: 'RBI',
          expectedAmount: 100.0,
          blockedDate: blocked,
          annualInterestRate: 6.0,
          rbiTransactionType: RbiTransactionType.upiMerchant,
        ),
      ];

      final summary = RefundPortfolioSummary.fromRecords(records, asOf: asOf);
      // 100 (std) + (100 + 2500) (rbi) = 2700 (no interest added)
      expect(summary.totalExpected, 2700.0);
      // Est. interest is simple interest on both original ₹100 principals
      final expectedTotalInterest = 2 * (100.0 * 0.06 * (30 / 365.0));
      expect(
        summary.totalEstimatedInterest,
        closeTo(expectedTotalInterest, 0.0001),
      );
    });
  });
}
