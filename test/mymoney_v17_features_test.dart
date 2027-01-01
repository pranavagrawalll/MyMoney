import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';
import 'package:mymoney/services/custom_category_service.dart';
import 'package:mymoney/services/group_splitting_service.dart';
import 'package:mymoney/services/import_file_security_guard.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:mymoney/services/transaction_template_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Security: InputSanitizer (#23)', () {
    test('blocks script tags, HTML, SQLi, and control chars', () {
      expect(
        InputSanitizer.validateUsername('<script>alert(1)</script>'),
        isNotNull,
      );
      expect(
        InputSanitizer.validateUsername("admin' OR 1=1--"),
        isNotNull,
      );
      expect(
        InputSanitizer.validateEmail('user@example.com<script>'),
        isNotNull,
      );
      expect(
        InputSanitizer.validatePassword('<script>x</script>', isSignUp: true),
        isNotNull,
      );
      expect(
        InputSanitizer.validatePassword('abc\x00def'),
        isNotNull,
      );
    });

    test('permits valid usernames, emails, and complex passwords', () {
      expect(InputSanitizer.validateUsername('pranav_2026'), isNull);
      expect(
        InputSanitizer.validateUsername('user@example.com', allowEmail: true),
        isNull,
      );
      expect(InputSanitizer.validateEmail('pranav.test@gmail.com'), isNull);
      expect(
        InputSanitizer.validatePassword('My#Str0ng!Pass@2026', isSignUp: true),
        isNull,
      );
    });
  });

  group('Security: ImportFileSecurityGuard (#22)', () {
    test('allows authentic PDF, CSV, and CAS headers', () {
      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj'));
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'hdfc_statement.pdf',
          bytes: pdfBytes,
        ).isValid,
        isTrue,
      );

      final csvBytes = Uint8List.fromList(
        utf8.encode('Date,Narration,Debit,Credit\n01/12/2026,Swiggy,250,0'),
      );
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'bank.csv',
          bytes: csvBytes,
        ).isValid,
        isTrue,
      );
    });

    test('blocks disallowed extensions, double extensions, and spoofed executables', () {
      final safeBytes = Uint8List.fromList(utf8.encode('%PDF-1.4'));
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'payload.exe',
          bytes: safeBytes,
        ).isValid,
        isFalse,
      );
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'statement.exe.pdf',
          bytes: safeBytes,
        ).isValid,
        isFalse,
      );

      final exeBytes = Uint8List.fromList([0x4D, 0x5A, 0x90, 0x00]);
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'fake_statement.pdf',
          bytes: exeBytes,
        ).isValid,
        isFalse,
      );

      final scriptCsv = Uint8List.fromList(
        utf8.encode('Date,Desc\n01/01/2026,<script>alert(1)</script>'),
      );
      expect(
        ImportFileSecurityGuard.validate(
          fileName: 'evil.csv',
          bytes: scriptCsv,
        ).isValid,
        isFalse,
      );
    });
  });

  group('Global Hide Amount Toggle (#2)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AmountVisibilityService.instance.resetForTesting();
    });

    test('masks and unmasks CurrencyFormatter.formatVisible globally', () async {
      expect(CurrencyFormatter.formatVisible(12500), '₹12,500');
      await AmountVisibilityService.instance.toggle();
      expect(AmountVisibilityService.instance.isHidden, isTrue);
      final masked = CurrencyFormatter.formatVisible(12500);
      expect(masked, '₹•••••');
      final signedMasked = CurrencyFormatter.formatSignedVisible(
        500,
        isIncome: true,
      );
      expect(signedMasked, '+₹•••••');
      await AmountVisibilityService.instance.toggle();
      expect(CurrencyFormatter.formatVisible(12500), '₹12,500');
    });
  });

  group('Custom Categories (#1) & Transaction Templates (#10)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      CustomCategoryService.instance.resetForTesting();
      TransactionTemplateService.instance.resetForTesting();
    });

    test('adds custom multicolour category, hides default, and deletes custom', () async {
      final created = await CustomCategoryService.instance.addCategory(
        name: 'Coffee',
        color: const Color(0xFF8B5CF6),
        icon: Icons.local_cafe_rounded,
        type: 'expense',
      );
      expect(
        CustomCategoryService.instance
            .visibleCategories(forType: 'expense')
            .any((c) => c.name == 'Coffee'),
        isTrue,
      );

      await CustomCategoryService.instance.setHidden('Food', true);
      expect(
        CustomCategoryService.instance
            .visibleCategories(forType: 'expense')
            .any((c) => c.name == 'Food'),
        isFalse,
      );

      await CustomCategoryService.instance.deleteCustomCategory(created.id);
      expect(
        CustomCategoryService.instance
            .visibleCategories(forType: 'expense')
            .any((c) => c.name == 'Coffee'),
        isFalse,
      );
    });

    test('saves, loads, and removes one-tap transaction templates', () async {
      final tpl = await TransactionTemplateService.instance.addTemplate(
        title: 'Morning Coffee',
        amount: 50,
        category: 'Food',
        method: 'UPI',
      );
      await TransactionTemplateService.instance.load();
      expect(TransactionTemplateService.instance.templates, hasLength(1));
      expect(TransactionTemplateService.instance.templates.first.amount, 50);

      await TransactionTemplateService.instance.deleteTemplate(tpl.id);
      expect(TransactionTemplateService.instance.templates, isEmpty);
    });
  });

  group('Lending, Borrowing & Safekeeping Liquid Balance Sync (#4, #5)', () {
    late Directory tempDir;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mymoney_v17_bal_');
      AppDatabase.setDatabasePathForTesting('${tempDir.path}/mymoney.db');
      await AccountRepository().addAccount(
        const FinanceAccount(
          id: 'acct_upi',
          name: 'UPI',
          type: 'UPI',
          balance: 10000,
        ),
      );
    });

    tearDown(() async {
      await AppDatabase.instance.close();
      AppDatabase.setDatabasePathForTesting(null);
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('updates liquid balance for Safekeeping, Lending, Borrowing & Settlement', () async {
      final acctRepo = AccountRepository();
      final lendRepo = LendingRepository();
      final skRepo = SafekeepingRepository();

      // Lend 2000 -> balance 8000
      await lendRepo.addEntry(
        LendingEntry(
          id: 'l1',
          counterparty: 'Asha',
          direction: LendingDirection.lent,
          principalAmount: 2000,
          startDate: DateTime(2026, 12, 1),
          accountId: 'acct_upi',
        ),
      );
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 8000);

      // Borrow 3000 -> balance 11000
      await lendRepo.addEntry(
        LendingEntry(
          id: 'b1',
          counterparty: 'Ravi',
          direction: LendingDirection.borrowed,
          principalAmount: 3000,
          startDate: DateTime(2026, 12, 2),
          accountId: 'acct_upi',
        ),
      );
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 11000);

      // Safekeeping given 1000 -> balance 10000
      await skRepo.addEntry(
        SafekeepingEntry(
          id: 'sk1',
          counterparty: 'Home Locker',
          direction: SafekeepingDirection.given,
          amount: 1000,
          date: DateTime(2026, 12, 3),
          accountId: 'acct_upi',
        ),
      );
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 10000);

      // Settle lent (mil gaya) +2000 -> balance 12000
      await lendRepo.settleEntry('l1');
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 12000);

      // Settle borrowed (lautaa diya) -3000 -> balance 9000
      await lendRepo.settleEntry('b1');
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 9000);

      // Return safekeeping +1000 -> balance 10000
      await skRepo.markReturned('sk1', returned: true);
      expect((await acctRepo.getAccountById('acct_upi'))!.balance, 10000);
    });
  });

  group('Group Splitting QR, Fuzzy Search (2 typos) & Requests (#14, #15)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('round-trips unique account QR payload', () {
      final account = UserAccount(
        id: 'u_123',
        username: 'pranav',
        fullName: 'Pranav Agrawal',
        occupation: 'Engineer',
        email: 'p@example.com',
        passwordHash: 'h',
        passwordSalt: 's',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final payload = GroupSplittingService.buildAccountQrPayload(account);
      final parsed = GroupSplittingService.parseAccountQrPayload(payload);
      expect(parsed?.id, 'u_123');
      expect(parsed?.username, 'pranav');
      expect(parsed?.name, 'Pranav Agrawal');
    });

    test('fuzzy searches contacts tolerating up to 2 typos', () {
      const contacts = [
        SplitContactCandidate(
          name: 'Abhishek Sharma',
          username: 'abhishek',
          isRegistered: true,
        ),
        SplitContactCandidate(
          name: 'Neha Verma',
          phone: '9876543210',
          isRegistered: false,
        ),
      ];
      final hits = GroupSplittingService.instance.fuzzySearchContacts(
        'abishk', // 2 edits
        contacts,
      );
      expect(hits, hasLength(1));
      expect(hits.first.name, 'Abhishek Sharma');
    });
  });

  group('Smart Auto-Categorization (#6) & Mandatory App Lock (#21)', () {
    test('categorizes Indian merchants accurately', () {
      expect(
        BankStatementParserService.inferCategory(
          'UPI/BLUE TOKAI COFFEE',
          isIncome: false,
        ),
        'Food',
      );
      expect(
        BankStatementParserService.inferCategory(
          'BLUSMART CAB RIDE',
          isIncome: false,
        ),
        'Travel',
      );
      expect(
        BankStatementParserService.inferCategory(
          'OPENAI CHATGPT SUBSCRIPTION',
          isIncome: false,
        ),
        'Subscriptions',
      );
    });

    test('enforces separate App Lock PIN setup and unlock verification', () async {
      SharedPreferences.setMockInitialValues({});
      final lock = AppLockService(isWebOverride: false);
      lock.resetForTest(enabled: false, supported: true);
      lock.requireMandatoryLockSetupIfUnconfigured();
      expect(lock.needsMandatorySetup, isTrue);
      expect(lock.isLocked, isTrue);

      await lock.completeMandatoryPinSetup('4829', accountId: 'u_1');
      expect(lock.needsMandatorySetup, isFalse);
      expect(lock.isLocked, isFalse);
      expect(lock.hasFallbackPin, isTrue);

      lock.lockNow(force: true);
      expect(lock.isLocked, isTrue);
      expect(await lock.verifyFallbackPin('0000', accountId: 'u_1'), isFalse);
      expect(await lock.verifyFallbackPin('4829', accountId: 'u_1'), isTrue);
      expect(lock.isLocked, isFalse);
    });
  });
}
