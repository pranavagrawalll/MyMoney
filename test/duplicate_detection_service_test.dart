import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/services/duplicate_detection_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';

void main() {
  group('UTR Extraction', () {
    test('extracts 12-digit UPI Ref / UTR / RRN accurately', () {
      expect(
        NotificationTransactionParser.extractUtrRef(
          'Rs 250.00 debited from HDFC A/c XX1234 to Swiggy. UPI Ref No 412345678901.',
        ),
        '412345678901',
      );
      expect(
        NotificationTransactionParser.extractUtrRef(
          'Paid ₹250 to Swiggy on PhonePe. UTR: 412345678901',
        ),
        '412345678901',
      );
      expect(
        NotificationTransactionParser.extractUtrRef(
          'Debited INR 60.00 RRN 998877665544 at Delhi Metro',
        ),
        '998877665544',
      );
      expect(
        NotificationTransactionParser.extractUtrRef('Paid ₹120 to Chai Point'),
        isNull,
      );
    });
  });

  group('PhonePe + Bank SMS Auto-Merge', () {
    test('same 12-digit UTR auto-merges into 1 transaction', () {
      final t0 = DateTime(2026, 12, 22, 10, 0, 0);
      final phonePe = NotificationTransactionParser.parse(
        rawText: 'Paid Rs. 350 to Swiggy via PhonePe UPI Ref 412345678901',
        sourcePackage: 'com.phonepe.app',
        timestamp: t0,
      )!;
      final bankSms = NotificationTransactionParser.parse(
        rawText:
            'INR 350.00 debited from HDFC Debit Card XX9876 on 22-Dec. UTR 412345678901',
        sourcePackage: 'sms',
        timestamp: t0.add(const Duration(minutes: 4)),
      )!;

      final match = DuplicateDetectionService.evaluateIncomingCandidate(
        incoming: bankSms,
        recentCandidates: [phonePe],
      );

      expect(match.kind, AlertMatchKind.autoMergeSamePayment);
      expect(match.mergedCandidate, isNotNull);
      expect(match.mergedCandidate!.merchant.toLowerCase(), contains('swiggy'));
      expect(match.mergedCandidate!.paymentMethod, 'Debit Card');
      expect(match.mergedCandidate!.utrRef, '412345678901');
    });

    test('cross-source alerts within 2 min without UTR auto-merge silently', () {
      final t0 = DateTime(2026, 12, 22, 12, 15, 0);
      final gpay = NotificationTransactionParser.parse(
        rawText: 'Paid ₹499 to Zomato via GPay',
        sourcePackage: 'com.google.android.apps.nbu.paisa.user',
        timestamp: t0,
      )!;
      final sms = NotificationTransactionParser.parse(
        rawText: 'Rs 499.00 debited from A/c XX4321 at POS',
        sourcePackage: 'sms',
        timestamp: t0.add(const Duration(seconds: 75)),
      )!;

      final match = DuplicateDetectionService.evaluateIncomingCandidate(
        incoming: sms,
        recentCandidates: [gpay],
      );

      expect(match.kind, AlertMatchKind.autoMergeSamePayment);
      expect(match.mergedCandidate!.merchant.toLowerCase(), contains('zomato'));
    });
  });

  group('Real Double / Triple Deduction Detection', () {
    test('different UTRs for same amount within 15 min flags probable duplicate', () {
      final t0 = DateTime(2026, 12, 22, 9, 0, 0);
      final first = NotificationTransactionParser.parse(
        rawText: 'Rs 60.00 debited to Delhi Metro UPI Ref 111122223333',
        sourcePackage: 'sms',
        timestamp: t0,
      )!;
      final second = NotificationTransactionParser.parse(
        rawText: 'Rs 60.00 debited to Delhi Metro UPI Ref 444455556666',
        sourcePackage: 'sms',
        timestamp: t0.add(const Duration(seconds: 40)),
      )!;

      final match = DuplicateDetectionService.evaluateIncomingCandidate(
        incoming: second,
        recentCandidates: [first],
      );

      expect(match.kind, AlertMatchKind.probableDuplicate);
      expect(match.reason, contains('different UTR'));
    });

    test('same source alerts within 15 min flags probable duplicate', () {
      final t0 = DateTime(2026, 12, 22, 9, 30, 0);
      final first = NotificationTransactionParser.parse(
        rawText: 'Paid ₹60 to Metro Station',
        sourcePackage: 'com.phonepe.app',
        timestamp: t0,
      )!;
      final second = NotificationTransactionParser.parse(
        rawText: 'Paid ₹60 to Metro Station',
        sourcePackage: 'com.phonepe.app',
        timestamp: t0.add(const Duration(minutes: 3)),
      )!;

      final match = DuplicateDetectionService.evaluateIncomingCandidate(
        incoming: second,
        recentCandidates: [first],
      );

      expect(match.kind, AlertMatchKind.probableDuplicate);
    });

    test('cross-source alerts 2-15 min apart without UTR is ambiguous', () {
      final t0 = DateTime(2026, 12, 22, 14, 0, 0);
      final upi = NotificationTransactionParser.parse(
        rawText: 'Paid ₹200 to Cafe Coffee',
        sourcePackage: 'com.phonepe.app',
        timestamp: t0,
      )!;
      final sms = NotificationTransactionParser.parse(
        rawText: 'Rs 200.00 debited from A/c XX1122',
        sourcePackage: 'sms',
        timestamp: t0.add(const Duration(minutes: 6)),
      )!;

      final match = DuplicateDetectionService.evaluateIncomingCandidate(
        incoming: sms,
        recentCandidates: [upi],
      );

      expect(match.kind, AlertMatchKind.ambiguousDuplicate);
    });

    test('detects triple deduction in ledger transactions', () {
      final t0 = DateTime(2026, 12, 22, 8, 10);
      final txs = [
        Transaction(
          id: 'tx1',
          accountId: 'acc_upi',
          title: 'Delhi Metro',
          category: 'Travel',
          method: 'UPI',
          amount: 60,
          isIncome: false,
          date: t0,
        ),
        Transaction(
          id: 'tx2',
          accountId: 'acc_upi',
          title: 'Delhi Metro',
          category: 'Travel',
          method: 'UPI',
          amount: 60,
          isIncome: false,
          date: t0.add(const Duration(minutes: 1)),
        ),
        Transaction(
          id: 'tx3',
          accountId: 'acc_upi',
          title: 'Delhi Metro',
          category: 'Travel',
          method: 'UPI',
          amount: 60,
          isIncome: false,
          date: t0.add(const Duration(minutes: 2)),
        ),
      ];

      final alerts = DuplicateDetectionService.detectLedgerDuplicates(txs);
      expect(alerts, hasLength(1));
      expect(alerts.first.occurrenceCount, 3);
      expect(alerts.first.totalExtraAmount, 120);
      expect(alerts.first.extraTransactions, hasLength(2));
    });
  });

  group('7-day Tracker, Overdue Badge & Incoming Refund Auto-Match', () {
    test('flags pending duplicate refund as Overdue after 7 days', () {
      final blocked = DateTime(2026, 12, 1);
      final record = RefundRecord(
        id: 'dup1',
        source: 'Delhi Metro',
        reason: 'Double deduction',
        expectedAmount: 60,
        blockedDate: blocked,
        refundType: RefundRecord.typeDuplicateCharge,
        expectedEtaDate: blocked.add(const Duration(days: 7)),
        utrRef: '123456789012',
        duplicateGroupId: 'grp1',
        notes: 'Failed gate retry',
      );

      expect(record.isOverdue(asOf: DateTime(2026, 12, 8)), isFalse);
      expect(record.isOverdue(asOf: DateTime(2026, 12, 10)), isTrue);
      expect(record.daysOverdue(asOf: DateTime(2026, 12, 10)), 2);

      // Verify Supabase-safe metadata round-trip via `notes` alone.
      final map = record.toMap();
      final remoteOnlyMap = Map<String, dynamic>.from(map)
        ..remove('refund_type')
        ..remove('source_transaction_id')
        ..remove('expected_eta_date')
        ..remove('utr_ref')
        ..remove('detection_source')
        ..remove('duplicate_group_id');
      final restored = RefundRecord.fromMap(remoteOnlyMap);
      expect(restored.isDuplicateCharge, isTrue);
      expect(restored.utrRef, '123456789012');
      expect(restored.duplicateGroupId, 'grp1');
      expect(restored.displayNotes, 'Failed gate retry');
    });

    test('computes monthly duplicate summary and auto-matches incoming credit', () {
      final now = DateTime(2026, 12, 20);
      final records = [
        RefundRecord(
          id: 'r1',
          source: 'Metro',
          reason: 'Duplicate',
          expectedAmount: 60,
          blockedDate: DateTime(2026, 12, 2),
          refundType: RefundRecord.typeDuplicateCharge,
          duplicateGroupId: 'g1',
        ),
        RefundRecord(
          id: 'r2',
          source: 'Swiggy',
          reason: 'Duplicate',
          expectedAmount: 250,
          blockedDate: DateTime(2026, 12, 15),
          status: 'received',
          receivedDate: DateTime(2026, 12, 18),
          actualReceivedAmount: 250,
          refundType: RefundRecord.typeDuplicateCharge,
          duplicateGroupId: 'g2',
        ),
      ];

      final summary = DuplicateRefundMonthlySummary.fromRecords(
        records,
        asOf: now,
      );
      expect(summary.duplicateEventCount, 2);
      expect(summary.totalExtraDeducted, 310);
      expect(summary.refundReceivedAmount, 250);
      expect(summary.refundReceivedCount, 1);
      expect(summary.pendingRefundAmount, 60);
      expect(summary.pendingRefundCount, 1);
      expect(summary.overdueCount, 1);

      final matches = DuplicateDetectionService.detectRefundCreditMatches(
        transactions: [
          Transaction(
            id: 'cr1',
            accountId: 'acc_upi',
            title: 'Metro Refund',
            category: 'Other',
            method: 'UPI',
            amount: 60,
            isIncome: true,
            date: DateTime(2026, 12, 19),
          ),
        ],
        refunds: records,
      );
      expect(matches, hasLength(1));
      expect(matches.first.pendingRefund.id, 'r1');
    });
  });
}
