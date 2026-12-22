import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/services/bank_statement_parser_service.dart';

class DetectedTransactionCandidate {
  final String id;
  final String dedupHash;
  final String sourceApp;
  final String sourcePackage;
  final String rawText;
  final double amount;
  final bool isIncome;
  final String merchant;
  final String category;
  final String paymentMethod;
  final DateTime detectedAt;
  final String status; // 'pending' | 'auto_fed' | 'edited_saved' | 'ignored' | 'merged'
  final String? utrRef;

  const DetectedTransactionCandidate({
    required this.id,
    required this.dedupHash,
    required this.sourceApp,
    required this.sourcePackage,
    required this.rawText,
    required this.amount,
    required this.isIncome,
    required this.merchant,
    required this.category,
    required this.paymentMethod,
    required this.detectedAt,
    this.status = 'pending',
    this.utrRef,
  });

  bool get isBankSms =>
      NotificationTransactionParser.isBankSmsSource(sourcePackage, sourceApp);

  bool get isUpiApp =>
      NotificationTransactionParser.isUpiAppSource(sourcePackage, sourceApp);

  DetectedTransactionCandidate copyWith({
    String? sourceApp,
    String? sourcePackage,
    String? rawText,
    double? amount,
    bool? isIncome,
    String? merchant,
    String? category,
    String? paymentMethod,
    DateTime? detectedAt,
    String? status,
    String? utrRef,
  }) {
    return DetectedTransactionCandidate(
      id: id,
      dedupHash: dedupHash,
      sourceApp: sourceApp ?? this.sourceApp,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      rawText: rawText ?? this.rawText,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      merchant: merchant ?? this.merchant,
      category: category ?? this.category,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      detectedAt: detectedAt ?? this.detectedAt,
      status: status ?? this.status,
      utrRef: utrRef ?? this.utrRef,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dedup_hash': dedupHash,
      'source_package': sourcePackage,
      'raw_text': rawText,
      'parsed_amount': amount,
      'is_income': isIncome ? 1 : 0,
      'merchant': merchant,
      'payment_mode': paymentMethod,
      'detected_at': detectedAt.toIso8601String(),
      'status': status,
      'utr_ref': utrRef,
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  factory DetectedTransactionCandidate.fromMap(Map<String, dynamic> map) {
    final pkg = map['source_package'] as String? ?? 'unknown';
    final raw = map['raw_text'] as String? ?? '';
    final isInc = (map['is_income'] as num?)?.toInt() == 1;
    final merch = map['merchant'] as String? ?? 'Transaction';
    return DetectedTransactionCandidate(
      id: map['id'] as String,
      dedupHash: map['dedup_hash'] as String,
      sourceApp: NotificationTransactionParser.friendlyAppName(pkg, raw),
      sourcePackage: pkg,
      rawText: raw,
      amount: (map['parsed_amount'] as num).toDouble(),
      isIncome: isInc,
      merchant: merch,
      category: BankStatementParserService.inferCategory(
        '$merch $raw',
        isIncome: isInc,
      ),
      paymentMethod: map['payment_mode'] as String? ?? 'UPI',
      detectedAt:
          DateTime.tryParse(map['detected_at'] as String? ?? '') ??
          DateTime.now(),
      status: map['status'] as String? ?? 'pending',
      utrRef:
          (map['utr_ref'] as String?) ??
          NotificationTransactionParser.extractUtrRef(raw),
    );
  }
}

/// Parses Android SMS messages and payment-app notifications into structured
/// transaction candidates, rejecting OTPs/promos and generating deterministic
/// deduplication hashes so the same alert is never prompted or saved twice.
class NotificationTransactionParser {
  const NotificationTransactionParser._();

  static const Map<String, String> knownPackages = {
    'com.google.android.apps.nbu.paisa.user': 'GPay',
    'com.phonepe.app': 'PhonePe',
    'net.one97.paytm': 'Paytm',
    'in.org.npci.upiapp': 'BHIM',
    'com.whatsapp': 'WhatsApp Pay',
    'sms': 'Bank SMS',
  };

  static String friendlyAppName(String packageOrChannel, String rawText) {
    final lower = packageOrChannel.toLowerCase();
    for (final entry in knownPackages.entries) {
      if (lower == entry.key || lower == entry.value.toLowerCase()) {
        return entry.value;
      }
    }
    final t = rawText.toLowerCase();
    if (t.contains('gpay') || t.contains('google pay')) return 'GPay';
    if (t.contains('phonepe')) return 'PhonePe';
    if (t.contains('paytm')) return 'Paytm';
    if (t.contains('bhim')) return 'BHIM';
    if (lower.contains('sms')) return 'Bank SMS';
    return 'Payment Alert';
  }

  static bool isBankSmsSource(String sourcePackage, String sourceApp) {
    final pkg = sourcePackage.toLowerCase();
    final app = sourceApp.toLowerCase();
    return pkg == 'sms' ||
        pkg.contains('sms') ||
        app == 'bank sms' ||
        app.contains('sms');
  }

  static bool isUpiAppSource(String sourcePackage, String sourceApp) {
    final pkg = sourcePackage.toLowerCase();
    final app = sourceApp.toLowerCase();
    return pkg == 'com.phonepe.app' ||
        pkg == 'com.google.android.apps.nbu.paisa.user' ||
        pkg == 'net.one97.paytm' ||
        pkg == 'in.org.npci.upiapp' ||
        pkg == 'com.whatsapp' ||
        app == 'phonepe' ||
        app == 'gpay' ||
        app == 'paytm' ||
        app == 'bhim' ||
        app == 'whatsapp pay';
  }

  static final List<RegExp> _utrPatterns = [
    RegExp(
      r'(?:upi\s*ref(?:\s*no\.?)?|utr(?:\s*no\.?)?|rrn(?:\s*no\.?)?|ref(?:\s*no\.?)?|txn\s*id|transaction\s*id)\s*[:#\-]?\s*([0-9]{10,16})\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\b([0-9]{12})\b(?=.*?(?:upi|ref|utr|rrn|avl|bal))',
      caseSensitive: false,
    ),
  ];

  /// Extracts a 12-digit UPI Ref / UTR / RRN number from SMS or app alerts.
  static String? extractUtrRef(String rawText) {
    final clean = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    for (final pattern in _utrPatterns) {
      final match = pattern.firstMatch(clean);
      if (match != null) {
        final ref = match.group(1)?.trim();
        if (ref != null && ref.length >= 10) return ref;
      }
    }
    return null;
  }

  static final RegExp _ignoreNoiseRegex = RegExp(
    r'\b(otp|one time password|verification code|cvv|pin|declined|failed|unsuccessful|offer|cashback voucher|win up to|apply now|kyc update|due soon|reminder)\b',
    caseSensitive: false,
  );

  static final RegExp _debitTrigger = RegExp(
    r'\b(debited|spent|paid|sent|deducted|withdrawn|purchase|charged|dr\.?|transferred)\b',
    caseSensitive: false,
  );

  static final RegExp _creditTrigger = RegExp(
    r'\b(credited|received|deposited|refunded|reversed|cr\.?|cashback received)\b',
    caseSensitive: false,
  );

  static final RegExp _amountRegex = RegExp(
    r'(?:rs\.?|inr|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static DetectedTransactionCandidate? parse({
    required String rawText,
    String sourcePackage = 'sms',
    DateTime? timestamp,
    String? nativeEventId,
  }) {
    final clean = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length < 8) return null;
    if (_ignoreNoiseRegex.hasMatch(clean)) return null;

    final hasDebit = _debitTrigger.hasMatch(clean);
    final hasCredit = _creditTrigger.hasMatch(clean);
    if (!hasDebit && !hasCredit) return null;

    final amtMatch = _amountRegex.firstMatch(clean);
    if (amtMatch == null) return null;
    final parsedAmt = double.tryParse(amtMatch.group(1)!.replaceAll(',', ''));
    if (parsedAmt == null || !parsedAmt.isFinite || parsedAmt <= 0) {
      return null;
    }

    // Ignore suspiciously tiny verification text like Re.1 unless explicitly paid/debited
    final isIncome = hasCredit && !hasDebit
        ? true
        : (clean.toLowerCase().contains('credited to your') ||
              clean.toLowerCase().startsWith('received '));

    final dt = timestamp ?? DateTime.now();
    final appName = friendlyAppName(sourcePackage, clean);
    final paymentMethod = _inferPaymentMethod(clean, appName);
    final merchant = _extractMerchant(clean, appName, isIncome: isIncome);
    final category = BankStatementParserService.inferCategory(
      '$merchant $clean',
      isIncome: isIncome,
    );

    final utrRef = extractUtrRef(clean);
    final hash = buildDedupHash(
      sourcePackage: sourcePackage,
      amount: parsedAmt,
      isIncome: isIncome,
      merchant: merchant,
      timestamp: dt,
      rawText: clean,
    );

    return DetectedTransactionCandidate(
      id: nativeEventId ?? 'det_${dt.microsecondsSinceEpoch}',
      dedupHash: hash,
      sourceApp: appName,
      sourcePackage: sourcePackage,
      rawText: clean,
      amount: parsedAmt,
      isIncome: isIncome,
      merchant: merchant,
      category: category,
      paymentMethod: paymentMethod,
      detectedAt: dt,
      utrRef: utrRef,
    );
  }

  static String _inferPaymentMethod(String text, String appName) {
    final t = text.toLowerCase();
    if (t.contains('credit card')) return 'Credit Card';
    if (t.contains('debit card') ||
        t.contains('pos ') ||
        t.contains('visa') ||
        t.contains('mastercard') ||
        t.contains('rupay')) {
      return 'Debit Card';
    }
    if (t.contains('atm') || t.contains('cash withdrawn')) return 'Cash';
    if (appName == 'GPay' ||
        appName == 'PhonePe' ||
        appName == 'Paytm' ||
        appName == 'BHIM' ||
        t.contains('upi') ||
        t.contains('vpa')) {
      return 'UPI';
    }
    if (t.contains('card')) return 'Debit Card';
    return 'UPI';
  }

  static String _extractMerchant(
    String text,
    String appName, {
    required bool isIncome,
  }) {
    final patterns = [
      RegExp(
        r'(?:\bto\b|\bat\b|\bvia\b|\btowards\b|\bfrom\b|\bmerchant\b)\s+([A-Za-z0-9][A-Za-z0-9 &._@-]{1,36}?)(?=\s+(?:on|via|using|ref|utr|avl|bal|is|for|from)\b|[.,;]|$)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:paid|sent|received)\s+(?:rs\.?|inr|₹)?\s*[0-9,.]+\s+(?:to|from)\s+([A-Za-z0-9][A-Za-z0-9 &._-]{1,32})',
        caseSensitive: false,
      ),
    ];

    for (final re in patterns) {
      final m = re.firstMatch(text);
      if (m != null) {
        var candidate = (m.group(1) ?? '')
            .replaceAll(
              RegExp(
                r'\b(upi|a/c|acct|account|xx+\d+)\b',
                caseSensitive: false,
              ),
              '',
            )
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (candidate.length >= 2 && !RegExp(r'^\d+$').hasMatch(candidate)) {
          if (candidate.length > 36) {
            candidate = candidate.substring(0, 36).trim();
          }
          return candidate;
        }
      }
    }

    return isIncome ? '$appName Credit' : '$appName Payment';
  }

  /// Minute-bucket deterministic hash so duplicate SMS/notification deliveries
  /// or replays of the same alert produce the exact same dedup key.
  static String buildDedupHash({
    required String sourcePackage,
    required double amount,
    required bool isIncome,
    required String merchant,
    required DateTime timestamp,
    required String rawText,
  }) {
    final normalizedDayMinute =
        '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')} '
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    final normalizedText = rawText
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final base =
        '${sourcePackage.toLowerCase()}|${isIncome ? 'CR' : 'DR'}|${amount.toStringAsFixed(2)}|'
        '${merchant.toLowerCase()}|$normalizedDayMinute|${normalizedText.hashCode}';
    // FNV-1a 32-bit: every literal and intermediate stays JavaScript-safe.
    // Keep the uint32 mask so native and web produce the same dedup key.
    const offset = 0x811c9dc5;
    const prime = 0x01000193;
    const mask = 0xffffffff;
    var hash = offset;
    for (final code in base.codeUnits) {
      hash ^= code;
      hash = _multiplyUint32(hash, prime) & mask;
    }
    return 'txd_${hash.toRadixString(16)}';
  }

  /// Computes `(left * right) mod 2^32` without a precision-losing 64-bit
  /// product when compiled to JavaScript.
  static int _multiplyUint32(int left, int right) {
    final low = (left & 0xffff) * (right & 0xffff);
    final cross =
        (((left >>> 16) * (right & 0xffff)) +
            ((left & 0xffff) * (right >>> 16))) &
        0xffff;
    return (low + (cross << 16)) & 0xffffffff;
  }
}

class DetectedNotificationRepository {
  final AppDatabase _appDatabase;

  DetectedNotificationRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<bool> hasBeenSeen(String dedupHash) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'detected_notifications',
      columns: ['id'],
      where: 'dedup_hash = ?',
      whereArgs: [dedupHash],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Checks whether an existing ledger transaction already matches within +/- 1 day
  /// with exact same amount and direction so manual/imported duplicates aren't re-prompted.
  Future<bool> matchesExistingLedgerTransaction(
    DetectedTransactionCandidate candidate,
  ) async {
    final db = await _appDatabase.database;
    final minDate = candidate.detectedAt.subtract(const Duration(days: 1));
    final maxDate = candidate.detectedAt.add(const Duration(days: 1));
    final rows = await db.query(
      'finance_transactions',
      columns: ['id', 'amount', 'is_income', 'transaction_date', 'title'],
      where: 'deleted_at IS NULL AND is_income = ? AND ABS(amount - ?) < 0.01 AND transaction_date BETWEEN ? AND ?',
      whereArgs: [
        candidate.isIncome ? 1 : 0,
        candidate.amount,
        DateTime(minDate.year, minDate.month, minDate.day).toIso8601String(),
        DateTime(
          maxDate.year,
          maxDate.month,
          maxDate.day,
          23,
          59,
          59,
        ).toIso8601String(),
      ],
    );
    if (rows.isEmpty) return false;
    final candTitle = candidate.merchant.toLowerCase();
    for (final row in rows) {
      final existingTitle = (row['title'] as String? ?? '').toLowerCase();
      if (existingTitle == candTitle ||
          existingTitle.contains(candTitle) ||
          candTitle.contains(existingTitle)) {
        return true;
      }
    }
    return false;
  }

  Future<bool> recordIfNew(
    DetectedTransactionCandidate candidate, {
    bool skipLedgerMatch = false,
  }) async {
    if (await hasBeenSeen(candidate.dedupHash)) return false;
    if (!skipLedgerMatch && await matchesExistingLedgerTransaction(candidate)) {
      return false;
    }
    final db = await _appDatabase.database;
    await db.insert('detected_notifications', candidate.toMap());
    return true;
  }

  Future<void> markStatus(String id, String status) async {
    final db = await _appDatabase.database;
    await db.update(
      'detected_notifications',
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DetectedTransactionCandidate>> getPending() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'detected_notifications',
      where: "status = 'pending'",
      orderBy: 'detected_at DESC',
    );
    return rows.map(DetectedTransactionCandidate.fromMap).toList();
  }

  Future<List<DetectedTransactionCandidate>> getHistory({
    int limit = 40,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'detected_notifications',
      orderBy: 'detected_at DESC',
      limit: limit,
    );
    return rows.map(DetectedTransactionCandidate.fromMap).toList();
  }
}
