import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:mymoney/models/ui_transaction.dart';

class FinanceAssistantService {
  FinanceAssistantService({
    http.Client? client,
    SecureSessionStorage? sessionStorage,
  }) : _client = client ?? http.Client(),
       _sessionStorage = sessionStorage ?? SecureSessionStorage();

  final http.Client _client;
  final SecureSessionStorage _sessionStorage;

  void close() => _client.close();

  Future<String> reply({
    required String question,
    required FinanceSuggestionSnapshot snapshot,
    required List<Transaction> transactions,
    required UserAccount account,
  }) async {
    final localReply = answerLocally(question, snapshot);
    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase) return localReply;
      var session = await _sessionStorage.readCloudSession(account.id);
      if (session == null) return localReply;
      if (session.accessToken.isEmpty && session.refreshToken.isNotEmpty) {
        session = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (session == null) return localReply;
        await _sessionStorage.writeCloudSession(account.id, session);
      }
      if (session.accessToken.isEmpty) return localReply;

      Future<http.Response> send(String token) => _client
          .post(
            Uri.parse(
              '${config.normalizedSupabaseUrl}/functions/v1/ai-finance-assistant',
            ),
            headers: {
              'Content-Type': 'application/json',
              'apikey': config.supabaseAnonKey.trim(),
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'question': question.trim(),
              'context': _contextFor(snapshot, transactions),
            }),
          )
          .timeout(const Duration(seconds: 15));
      var response = await send(session.accessToken);
      if (response.statusCode == 401 && session.refreshToken.isNotEmpty) {
        final refreshed = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (refreshed != null) {
          session = refreshed;
          await _sessionStorage.writeCloudSession(account.id, refreshed);
          response = await send(session.accessToken);
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return localReply;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final remoteReply = (body['reply'] as String?)?.trim();
      return remoteReply == null || remoteReply.isEmpty
          ? localReply
          : remoteReply;
    } catch (_) {
      return localReply;
    }
  }

  static Map<String, dynamic> _contextFor(
    FinanceSuggestionSnapshot snapshot,
    List<Transaction> transactions,
  ) {
    final recent = transactions.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return {
      'month': DateTime.now().toIso8601String().substring(0, 7),
      'monthlyIncome': snapshot.monthlyIncome,
      'monthlyExpense': snapshot.monthlyExpense,
      'remainingBalance': snapshot.remainingBalance,
      'categoryTotals': snapshot.categorySpending,
      'activeBudget': snapshot.budget == null
          ? null
          : {
              'name': snapshot.budget!.name,
              'limit': snapshot.budget!.amount,
              'spent': snapshot.budget!.spent,
              'remaining': snapshot.budget!.remaining,
            },
      'recentActivity': recent
          .where((item) => !item.isTransfer)
          .take(8)
          .map(
            (item) => {
              'date': item.date.toIso8601String().substring(0, 10),
              'category': item.category,
              'amount': item.amount,
              'type': item.isIncome ? 'income' : 'expense',
              'investment': item.isInvestment,
            },
          )
          .toList(),
      'portfolio': snapshot.holdings
          .map(
            (holding) => {
              'assetType': holding.assetType,
              'name': holding.assetName,
              'quantity': holding.quantity,
              'costBasis': holding.investedAmount,
            },
          )
          .toList(),
    };
  }

  static String answerLocally(
    String question,
    FinanceSuggestionSnapshot snapshot,
  ) {
    final query = question.trim().toLowerCase();
    final month = DateTime.now();
    final monthName = _monthName(month.month);
    final asksSpend = query.contains('spend') || query.contains('spent');
    if (asksSpend) {
      for (final entry in snapshot.categorySpending.entries) {
        final category = entry.key.toLowerCase();
        final words = category.split(RegExp(r'[^a-z0-9]+'));
        if (query.contains(category) ||
            words.any((word) => word.length > 2 && query.contains(word))) {
          return 'Your recorded ${entry.key} spending for $monthName is ₹${entry.value.toStringAsFixed(2)}. This includes only transactions saved in this MyMoney account.';
        }
      }
    }
    if (query.contains('where') ||
        query.contains('category') ||
        query.contains('going')) {
      final top = snapshot.topCategories;
      if (top.isEmpty) {
        return 'There are no categorized expenses recorded for $monthName yet. Add or import transactions to see where spending is going.';
      }
      final breakdown = top
          .map((entry) => '${entry.key}: ₹${entry.value.toStringAsFixed(0)}')
          .join(' · ');
      return 'Your largest recorded expense categories for $monthName are $breakdown. Total tracked monthly spending is ₹${snapshot.monthlyExpense.toStringAsFixed(0)}.';
    }
    if (query.contains('balance') || query.contains('remaining')) {
      final balance =
          'Your current recorded account balance is ₹${snapshot.remainingBalance.toStringAsFixed(2)}. This is a ledger figure and may not include pending transactions or obligations.';
      if (query.contains('save')) {
        return '$balance ${_savingPlan(query, snapshot, month)}';
      }
      return balance;
    }
    if (query.contains('investment') ||
        query.contains('portfolio') ||
        query.contains('holding')) {
      if (snapshot.holdings.isEmpty) {
        return 'There are no active investment holdings recorded in this MyMoney account.';
      }
      final invested = snapshot.holdings.fold<double>(
        0,
        (total, holding) => total + holding.investedAmount,
      );
      final holdings = snapshot.holdings
          .take(5)
          .map((holding) => '${holding.assetName} (${holding.assetType})')
          .join(', ');
      return 'You have ${snapshot.holdings.length} active holding(s), including $holdings. Their recorded purchase cost is ₹${invested.toStringAsFixed(2)}; this is not a live valuation or return estimate.';
    }
    if (query.contains('save')) {
      return _savingPlan(query, snapshot, month);
    }
    return 'For $monthName, you have recorded ₹${snapshot.monthlyIncome.toStringAsFixed(0)} income and ₹${snapshot.monthlyExpense.toStringAsFixed(0)} spending, with a current ledger balance of ₹${snapshot.remainingBalance.toStringAsFixed(0)}. Ask about a category, remaining balance, saving plan, or portfolio. This local assistant uses only your saved finance summary.';
  }

  static String _savingPlan(
    String query,
    FinanceSuggestionSnapshot snapshot,
    DateTime month,
  ) {
    final amount = _requestedAmount(query);
    final net = snapshot.netSavings;
    if (amount != null && amount > 0) {
      final daysRemaining =
          DateTime(month.year, month.month + 1, 0).day - month.day + 1;
      final daily = amount / daysRemaining;
      return 'To set aside ₹${amount.toStringAsFixed(0)} by month end would require about ₹${daily.toStringAsFixed(0)} per day for the remaining $daysRemaining days. Your recorded monthly net so far is ₹${net.toStringAsFixed(0)}; this is a planning calculation, not a guarantee. Review upcoming bills and your budget first.';
    }
    return 'Your recorded income less spending this month is ₹${net.toStringAsFixed(0)}. Consider reviewing your largest categories and upcoming autopay debits; only set a target that leaves enough for essential bills and your buffer.';
  }

  static double? _requestedAmount(String query) {
    final match = RegExp(r'(?:₹|rs\.?\s*)([0-9][0-9,]*(?:\.[0-9]+)?)')
        .firstMatch(query);
    final raw = match?.group(1)?.replaceAll(',', '');
    return raw == null ? null : double.tryParse(raw);
  }

  static String _monthName(int month) => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][month - 1];
}
