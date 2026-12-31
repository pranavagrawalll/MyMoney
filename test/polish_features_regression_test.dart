import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/feedback/services/feedback_submission_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/finance_transaction.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/coins_repository.dart';
import 'package:mymoney/repositories/transaction_repository.dart';
import 'package:mymoney/screens/feedback_screen.dart';
import 'package:mymoney/services/bill_scan_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestSessionStorage extends SecureSessionStorage {
  _TestSessionStorage() : super(isTestEnvironmentOverride: true);

  @override
  Future<CloudAuthSession?> readCloudSession(String accountId) async =>
      const CloudAuthSession(
        userId: '00000000-0000-4000-8000-0000000000aa',
        accessToken: 'test-token',
        refreshToken: '',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  final now = DateTime.utc(2026, 12, 22, 12, 0);
  final testAccount = UserAccount(
    id: 'acc_polish_test',
    username: 'pranav',
    fullName: 'Pranav Test',
    occupation: 'Engineer',
    email: 'user@example.com',
    passwordHash: 'hash',
    passwordSalt: 'salt',
    createdAt: now,
    updatedAt: now,
  );

  group('Help & Support', () {
    test('formats bullet points, safe metadata, and mailto URI for getmymoney.app@gmail.com', () async {
      SharedPreferences.setMockInitialValues({});
      final postedPaths = <String>[];
      Map<String, dynamic>? savedPayload;

      final client = MockClient((req) async {
        postedPaths.add(req.url.path);
        if (req.url.path == '/rest/v1/app_feedback') {
          savedPayload = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response('', 201);
        }
        if (req.url.path == '/functions/v1/notify-feedback') {
          return http.Response('{"ok":true}', 200);
        }
        return http.Response('not found', 404);
      });

      final service = FeedbackSubmissionService(
        client: client,
        sessionStorage: _TestSessionStorage(),
      );
      addTearDown(service.close);

      final result = await service.submitSupportRequest(
        account: testAccount,
        category: 'Sync',
        summary: 'Slow update on second device',
        bulletPoints: [
          'Added a transaction on Android',
          'Web tab took several seconds to update',
        ],
        platformLabel: 'Android',
        timestampUtc: now,
      );

      expect(result.referenceId, startsWith('MM-SUP-'));
      expect(result.savedToCloud, isTrue);
      expect(result.emailDelivered, isTrue);
      expect(result.mailtoUri.scheme, 'mailto');
      expect(result.mailtoUri.path, FeedbackSubmissionService.supportEmail);
      expect(
        result.formattedBody,
        contains('• Added a transaction on Android'),
      );
      expect(result.formattedBody, contains('App Version: v1.0.0'));
      expect(result.formattedBody, contains('Platform: Android'));
      expect(result.formattedBody, contains('Account Email: user@example.com'));
      expect(result.formattedBody, isNot(contains('passwordHash')));
      expect(savedPayload?['feedback_type'], 'Bug Report');
      expect(postedPaths, contains('/rest/v1/app_feedback'));
    });

    test('validates empty bullet points and short summary', () async {
      final service = FeedbackSubmissionService(
        sessionStorage: _TestSessionStorage(),
      );
      addTearDown(service.close);

      await expectLater(
        service.submitSupportRequest(
          account: testAccount,
          category: 'Bills',
          summary: 'Hi',
          bulletPoints: ['Valid detail point'],
        ),
        throwsArgumentError,
      );

      await expectLater(
        service.submitSupportRequest(
          account: testAccount,
          category: 'Bills',
          summary: 'Receipt missing',
          bulletPoints: ['   '],
        ),
        throwsArgumentError,
      );
    });

    testWidgets(
      'FeedbackScreen switches cleanly to Help & Support on mobile and desktop',
      (tester) async {
        final palette = ThemeController().paletteFor(0);
        for (final size in const [Size(360, 800), Size(1200, 820)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildAppTheme(palette, Brightness.light),
              home: FeedbackScreen(
                account: testAccount,
                palette: palette,
                submissionService: FeedbackSubmissionService(
                  sessionStorage: _TestSessionStorage(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Help & Support'), findsWidgets);
          await tester.tap(find.text('Help & Support').last);
          await tester.pumpAndSettle();

          expect(find.text('Add another point'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Send Help & Support Query'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Send Help & Support Query'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Anti-Cheat Bill Scan & MyMoney Coins', () {
    late Directory tempDir;
    late AccountRepository accountRepo;
    late TransactionRepository txRepo;
    late CoinsRepository coinsRepo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mymoney_coins_test_');
      AppDatabase.setDatabasePathForTesting(p.join(tempDir.path, 'test.db'));
      AppDatabase.setEnforceAccountScope(false);
      accountRepo = AccountRepository();
      txRepo = TransactionRepository();
      coinsRepo = CoinsRepository();
      await accountRepo.addAccount(
        const FinanceAccount(
          id: 'default_upi',
          name: 'UPI',
          type: 'UPI',
          balance: 0,
        ),
      );
    });

    tearDown(() async {
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(null);
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'heuristics extract merchant, amount, date, and category from bill bytes',
      () {
        final bytes = Uint8List.fromList(
          utf8.encode(
            'Swiggy Tax Invoice\nDate: 22/12/2026\nGrand Total: Rs. 459.50',
          ),
        );
        final parsed = BillScanService.parseBillHeuristics(
          fileName: 'swiggy_lunch.png',
          bytes: bytes,
        );
        expect(parsed.merchant, 'Swiggy');
        expect(parsed.amount, 459.50);
        expect(parsed.category, 'Food');
        expect(parsed.date.year, 2026);
        expect(parsed.date.month, 12);
        expect(parsed.date.day, 22);
      },
    );

    test('manual add awards 0 coins; bill scan awards +10 once; duplicate blocks; delete deducts; restore restores once', () async {
      // 1. Manual transaction gives 0 coins.
      await txRepo.addTransactionWithBalance(
        FinanceTransaction(
          id: 'manual_1',
          accountId: 'default_upi',
          title: 'Manual Coffee',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 120,
          isIncome: false,
          date: now,
          isBillScanned: false,
        ),
        -120,
      );
      expect(await coinsRepo.getBalance(), 0);

      // 2. First bill-scanned transaction awards +10 coins.
      final billBytes = Uint8List.fromList(utf8.encode('Zomato Total Rs 500'));
      final fp = CoinsRepository.computeBillFingerprint(
        bytes: billBytes,
        merchant: 'Zomato',
        amount: 500,
        date: now,
      );
      await txRepo.addTransactionWithBalance(
        FinanceTransaction(
          id: 'scan_1',
          accountId: 'default_upi',
          title: 'Zomato',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 500,
          isIncome: false,
          date: now,
          billAttachmentPath:
              'data:image/png;base64,${base64Encode(billBytes)}',
          billAttachmentName: 'zomato.png',
          billFingerprint: fp,
          isBillScanned: true,
        ),
        -620,
      );
      expect(await coinsRepo.getBalance(), 10);
      expect(await coinsRepo.isFingerprintUsed(fp), isTrue);

      // 3. Re-scanning the exact same bill blocks duplicate coins.
      await txRepo.addTransactionWithBalance(
        FinanceTransaction(
          id: 'scan_dup',
          accountId: 'default_upi',
          title: 'Zomato',
          category: 'Food',
          paymentMethod: 'UPI',
          amount: 500,
          isIncome: false,
          date: now,
          billFingerprint: fp,
          isBillScanned: true,
        ),
        -1120,
      );
      expect(await coinsRepo.getBalance(), 10);

      // 4. Soft-deleting scan_1 deducts its 10 coins fairly.
      await txRepo.deleteTransaction('scan_1');
      expect(await coinsRepo.getBalance(), 0);

      // 5. Restoring scan_1 restores its 10 coins ONCE.
      await txRepo.restoreTransaction('scan_1');
      expect(await coinsRepo.getBalance(), 10);
      await txRepo.restoreTransaction('scan_1');
      expect(await coinsRepo.getBalance(), 10);
    });
  });

  group('Fast Cloud Sync Optimization', () {
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('mymoney_fast_sync_');
      AppDatabase.setDatabasePathForTesting(p.join(tempDir.path, 'sync.db'));
      AppDatabase.setEnforceAccountScope(false);
    });

    tearDown(() async {
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(null);
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('supports single-table pull filter and strips local-only bill columns before push', () async {
      final getPaths = <String>[];
      Map<String, dynamic>? pushedTxRow;

      final client = MockClient((req) async {
        if (req.method == 'GET') {
          getPaths.add(req.url.path);
          return http.Response('[]', 200);
        }
        if (req.method == 'POST' &&
            req.url.path == '/rest/v1/finance_transactions') {
          final rows = jsonDecode(req.body) as List<dynamic>;
          if (rows.isNotEmpty) {
            pushedTxRow = rows.first as Map<String, dynamic>;
          }
          return http.Response('', 201);
        }
        return http.Response('', 201);
      });

      final db = await AppDatabase.instance.database;
      await db.insert('accounts', {
        'id': 'default_cash',
        'name': 'Cash',
        'type': 'Cash',
        'balance': -200,
        'currency': 'INR',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      await db.insert('finance_transactions', {
        'id': 'tx_bill_1',
        'account_id': 'default_cash',
        'title': 'Bill Tx',
        'category': 'Bills',
        'payment_method': 'Cash',
        'amount': 200,
        'is_income': 0,
        'transaction_date': now.toIso8601String(),
        'bill_attachment_path': 'data:image/png;base64,AAAA',
        'bill_attachment_name': 'bill.png',
        'bill_fingerprint': 'abc123',
        'bill_content_hash': 'hash456',
        'bill_gstin': '27AABCU9603R1ZM',
        'bill_invoice_number': 'INV-001',
        'is_bill_scanned': 1,
        'tags': '["office","tax"]',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'sync_status': 'pending',
      });

      final sync = CloudSyncService(
        database: AppDatabase.instance,
        client: client,
        sessionStorage: _TestSessionStorage(),
      );
      const config = CloudSyncConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'anon-key',
        autoSyncEnabled: true,
      );

      final result = await sync.syncNow(
        account: testAccount,
        configOverride: config,
        tablesFilter: {'finance_transactions'},
      );

      expect(result.success, isTrue);
      expect(getPaths, ['/rest/v1/finance_transactions']);
      expect(sync.lastPulledTableCount, 1);
      expect(pushedTxRow, isNotNull);
      expect(pushedTxRow!.containsKey('bill_attachment_path'), isFalse);
      expect(pushedTxRow!.containsKey('bill_attachment_name'), isFalse);
      expect(pushedTxRow!.containsKey('bill_fingerprint'), isFalse);
      expect(pushedTxRow!.containsKey('bill_content_hash'), isFalse);
      expect(pushedTxRow!.containsKey('bill_gstin'), isFalse);
      expect(pushedTxRow!.containsKey('bill_invoice_number'), isFalse);
      expect(pushedTxRow!.containsKey('is_bill_scanned'), isFalse);
      expect(pushedTxRow!.containsKey('tags'), isFalse);

      // Second sync with unchanged row skips re-uploading it!
      final second = await sync.syncNow(
        account: testAccount,
        configOverride: config,
        tablesFilter: {'finance_transactions'},
      );
      expect(second.success, isTrue);
      expect(second.pushedCount, 0);
      expect(sync.lastSkippedWriteCount, greaterThanOrEqualTo(1));
    });
  });
}
