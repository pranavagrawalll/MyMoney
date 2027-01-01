import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/features/suggestions/models/smart_allocation_plan.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:mymoney/models/refund_record.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/repositories/refund_repository.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/utils/currency_formatter.dart';

class AssistantStreamEvent {
  final String textDelta;
  final bool isDone;
  final bool isLiveAi;
  final String? provider;
  final String? model;
  final String? fallbackReason;

  const AssistantStreamEvent({
    this.textDelta = '',
    this.isDone = false,
    this.isLiveAi = false,
    this.provider,
    this.model,
    this.fallbackReason,
  });
}

class FinanceAssistantService {
  FinanceAssistantService({
    http.Client? client,
    SecureSessionStorage? sessionStorage,
    RefundRepository? refundRepository,
  }) : _client = client ?? http.Client(),
       _sessionStorage = sessionStorage ?? SecureSessionStorage(),
       _refundRepository = refundRepository ?? RefundRepository();

  final http.Client _client;
  final SecureSessionStorage _sessionStorage;
  final RefundRepository _refundRepository;
  bool _lastReplyWasLiveAi = false;
  String? _lastProvider;
  String? _lastModel;
  String? _lastFallbackReason;

  bool get lastReplyWasLiveAi => _lastReplyWasLiveAi;
  String? get lastProvider => _lastProvider;
  String? get lastModel => _lastModel;
  String? get lastFallbackReason => _lastFallbackReason;

  static String _supportedResponseLanguage(String languageCode) =>
      const {'en', 'hi', 'mr'}.contains(languageCode) ? languageCode : 'en';

  void close() => _client.close();

  Future<Map<String, double>> _loadSavedMarketPrices(String question) async {
    final query = question.toLowerCase();
    if (!query.contains('price') &&
        !query.contains('rate') &&
        !query.contains('gold') &&
        !query.contains('silver') &&
        !query.contains('copper')) {
      return const {};
    }
    final history = InvestmentHistoricalPriceService();
    try {
      final series = await Future.wait([
        history.readStoredSeries(assetType: 'Gold', purity: '24K'),
        history.readStoredSeries(assetType: 'Silver', purity: '999'),
        history.readStoredCopperSeries(),
      ]);
      return {
        if (series[0].isNotEmpty) 'goldPerGram': series[0].last.price,
        if (series[1].isNotEmpty) 'silverPerGram': series[1].last.price,
        if (series[2].isNotEmpty) 'copperPerKg': series[2].last.price,
      };
    } catch (_) {
      return const {};
    } finally {
      history.close();
    }
  }

  /// Parses a single SSE `data:` line emitted by `ai-finance-assistant`.
  /// Returns `null` for comments, empty lines, keep-alives, or malformed JSON.
  static AssistantStreamEvent? parseSseDataLine(String rawLine) {
    final line = rawLine.trim();
    if (!line.startsWith('data:')) return null;
    final payload = line.substring(5).trim();
    if (payload.isEmpty || payload == '[DONE]') {
      return const AssistantStreamEvent(isDone: true);
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return null;
      final type = (decoded['type'] as String?) ?? '';
      final provider = (decoded['provider'] ?? decoded['source']) as String?;
      final model = decoded['model'] as String?;
      final isLive = const {'gemini', 'openai', 'anthropic'}.contains(provider);
      if (type == 'meta') {
        return AssistantStreamEvent(
          isLiveAi: isLive,
          provider: provider,
          model: model,
        );
      }
      if (type == 'delta') {
        final text = (decoded['text'] as String?) ?? '';
        if (text.isEmpty) return null;
        return AssistantStreamEvent(
          textDelta: text,
          isLiveAi: isLive,
          provider: provider,
          model: model,
        );
      }
      if (type == 'done') {
        return AssistantStreamEvent(
          isDone: true,
          isLiveAi: isLive,
          provider: provider,
          model: model,
        );
      }
      if (type == 'error') {
        return AssistantStreamEvent(
          isDone: true,
          isLiveAi: false,
          fallbackReason: decoded['fallbackReason'] as String?,
        );
      }
      // Fallback for plain non-SSE JSON reply emitted in fallback path
      final replyText = (decoded['reply'] as String?)?.trim();
      if (replyText != null && replyText.isNotEmpty) {
        return AssistantStreamEvent(
          textDelta: replyText,
          isDone: true,
          isLiveAi: isLive,
          provider: provider,
          model: model,
          fallbackReason: decoded['fallbackReason'] as String?,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Streams assistant reply chunks in real time using SSE.
  /// If Live AI streaming is unavailable or falls back to the local analyzer,
  /// emits a smooth word-by-word reveal so the UI remains responsive.
  Stream<AssistantStreamEvent> replyStream({
    required String question,
    required FinanceSuggestionSnapshot snapshot,
    required List<Transaction> transactions,
    required UserAccount account,
    List<Map<String, String>> conversationHistory = const [],
    String responseLanguage = 'en',
    Duration localChunkDelay = const Duration(milliseconds: 14),
  }) async* {
    _lastReplyWasLiveAi = false;
    _lastProvider = 'local';
    _lastModel = null;
    _lastFallbackReason = null;

    List<RefundRecord> refunds = const [];
    try {
      refunds = await _refundRepository.getRefunds();
    } catch (_) {}
    final marketPrices = await _loadSavedMarketPrices(question);
    final localReply = answerLocally(
      question,
      snapshot,
      refunds: refunds,
      marketPrices: marketPrices,
    );

    Stream<AssistantStreamEvent> revealLocally(String reason) async* {
      _lastReplyWasLiveAi = false;
      _lastProvider = 'local';
      _lastModel = null;
      _lastFallbackReason = reason;
      final tokens = localReply.split(RegExp(r'(?<=\s)'));
      for (final token in tokens) {
        if (token.isEmpty) continue;
        yield AssistantStreamEvent(
          textDelta: token,
          provider: 'local',
          fallbackReason: reason,
        );
        if (localChunkDelay > Duration.zero) {
          await Future<void>.delayed(localChunkDelay);
        }
      }
      yield AssistantStreamEvent(
        isDone: true,
        provider: 'local',
        fallbackReason: reason,
      );
    }

    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase) {
        yield* revealLocally('supabase_not_configured');
        return;
      }
      var session = await _sessionStorage.readCloudSession(account.id);
      if (session == null) {
        yield* revealLocally('no_cloud_session');
        return;
      }
      if (session.accessToken.isEmpty && session.refreshToken.isNotEmpty) {
        session = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (session == null) {
          yield* revealLocally('session_refresh_failed');
          return;
        }
        await _sessionStorage.writeCloudSession(account.id, session);
      }
      if (session.accessToken.isEmpty) {
        yield* revealLocally('missing_access_token');
        return;
      }

      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/functions/v1/ai-finance-assistant',
      );
      final encodedBody = jsonEncode({
        'question': question.trim(),
        'responseLanguage': _supportedResponseLanguage(responseLanguage),
        'stream': true,
        'context': _contextFor(
          snapshot,
          transactions,
          account: account,
          refunds: refunds,
          marketPrices: marketPrices,
        ),
        'history': conversationHistory
            .where(
              (turn) =>
                  (turn['role'] == 'user' || turn['role'] == 'assistant') &&
                  (turn['text']?.trim().isNotEmpty ?? false),
            )
            .toList()
            .reversed
            .take(40)
            .toList()
            .reversed
            .map(
              (turn) => {
                'role': turn['role'],
                'text': turn['text']!.trim().substring(
                  0,
                  turn['text']!.trim().length > 5000
                      ? 5000
                      : turn['text']!.trim().length,
                ),
              },
            )
            .toList(),
      });

      Future<http.StreamedResponse> openStream(String token) {
        final req = http.Request('POST', uri)
          ..headers.addAll({
            'Content-Type': 'application/json',
            'Accept': 'text/event-stream',
            'apikey': config.supabaseAnonKey.trim(),
            'Authorization': 'Bearer $token',
          })
          ..body = encodedBody;
        return _client.send(req).timeout(const Duration(seconds: 30));
      }

      var streamed = await openStream(session.accessToken);
      if (streamed.statusCode == 401 && session.refreshToken.isNotEmpty) {
        final refreshed = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (refreshed != null) {
          session = refreshed;
          await _sessionStorage.writeCloudSession(account.id, refreshed);
          streamed = await openStream(session.accessToken);
        }
      }

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final errBody = await streamed.stream.bytesToString();
        String reason = 'http_${streamed.statusCode}';
        try {
          final decoded = jsonDecode(errBody);
          if (decoded is Map<String, dynamic> &&
              decoded['fallbackReason'] is String) {
            reason = (decoded['fallbackReason'] as String).trim();
          }
        } catch (_) {}
        yield* revealLocally(reason);
        return;
      }

      final contentType = (streamed.headers['content-type'] ?? '')
          .toLowerCase();
      if (!contentType.contains('text/event-stream')) {
        // Handle non-streaming JSON fallback cleanly with smooth reveal
        final raw = await streamed.stream.bytesToString();
        final body = jsonDecode(raw) as Map<String, dynamic>;
        final remoteReply = (body['reply'] as String?)?.trim();
        final source = (body['source'] ?? body['provider']) as String?;
        final isLive =
            remoteReply != null &&
            remoteReply.isNotEmpty &&
            const {'gemini', 'openai', 'anthropic'}.contains(source);
        if (isLive) {
          _lastReplyWasLiveAi = true;
          _lastProvider = source;
          _lastModel = body['model'] as String?;
          _lastFallbackReason = null;
          yield AssistantStreamEvent(
            textDelta: remoteReply,
            isDone: true,
            isLiveAi: true,
            provider: source,
            model: _lastModel,
          );
          return;
        }
        yield* revealLocally(
          (body['fallbackReason'] as String?) ?? 'empty_or_invalid_ai_response',
        );
        return;
      }

      var receivedAnyText = false;
      var activeProvider = 'gemini';
      String? activeModel;
      final lineStream = streamed.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lineStream) {
        final event = parseSseDataLine(line);
        if (event == null) continue;
        if (event.provider != null) activeProvider = event.provider!;
        if (event.model != null) activeModel = event.model;
        if (event.isLiveAi) {
          _lastReplyWasLiveAi = true;
          _lastProvider = activeProvider;
          _lastModel = activeModel;
          _lastFallbackReason = null;
        }
        if (event.textDelta.isNotEmpty) {
          receivedAnyText = true;
          yield AssistantStreamEvent(
            textDelta: event.textDelta,
            isLiveAi: true,
            provider: activeProvider,
            model: activeModel,
          );
        }
        if (event.fallbackReason != null && !receivedAnyText) {
          yield* revealLocally(event.fallbackReason!);
          return;
        }
        if (event.isDone) break;
      }

      if (!receivedAnyText) {
        yield* revealLocally('empty_stream_reply');
        return;
      }
      yield AssistantStreamEvent(
        isDone: true,
        isLiveAi: _lastReplyWasLiveAi,
        provider: _lastProvider,
        model: _lastModel,
      );
    } catch (error) {
      debugPrint('[FinanceAssistantService] Stream fallback: $error');
      yield* revealLocally('stream_client_error:${error.runtimeType}');
    }
  }

  Future<String> reply({
    required String question,
    required FinanceSuggestionSnapshot snapshot,
    required List<Transaction> transactions,
    required UserAccount account,
    List<Map<String, String>> conversationHistory = const [],
    String responseLanguage = 'en',
  }) async {
    _lastReplyWasLiveAi = false;
    _lastProvider = 'local';
    _lastModel = null;
    _lastFallbackReason = null;
    List<RefundRecord> refunds = const [];
    try {
      refunds = await _refundRepository.getRefunds();
    } catch (_) {
      // Refund tracking is optional; the assistant still works without it.
    }
    final marketPrices = await _loadSavedMarketPrices(question);
    final localReply = answerLocally(
      question,
      snapshot,
      refunds: refunds,
      marketPrices: marketPrices,
    );
    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase) {
        _lastFallbackReason = 'supabase_not_configured';
        return localReply;
      }
      var session = await _sessionStorage.readCloudSession(account.id);
      if (session == null) {
        _lastFallbackReason = 'no_cloud_session';
        return localReply;
      }
      if (session.accessToken.isEmpty && session.refreshToken.isNotEmpty) {
        session = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (session == null) {
          _lastFallbackReason = 'session_refresh_failed';
          return localReply;
        }
        await _sessionStorage.writeCloudSession(account.id, session);
      }
      if (session.accessToken.isEmpty) {
        _lastFallbackReason = 'missing_access_token';
        return localReply;
      }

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
              'responseLanguage': _supportedResponseLanguage(responseLanguage),
              'context': _contextFor(
                snapshot,
                transactions,
                account: account,
                refunds: refunds,
                marketPrices: marketPrices,
              ),
              'history': conversationHistory
                  .where(
                    (turn) =>
                        (turn['role'] == 'user' ||
                            turn['role'] == 'assistant') &&
                        (turn['text']?.trim().isNotEmpty ?? false),
                  )
                  .toList()
                  .reversed
                  .take(40)
                  .toList()
                  .reversed
                  .map(
                    (turn) => {
                      'role': turn['role'],
                      'text': turn['text']!.trim().substring(
                        0,
                        turn['text']!.trim().length > 5000
                            ? 5000
                            : turn['text']!.trim().length,
                      ),
                    },
                  )
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 30));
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
        _lastFallbackReason = _extractFallbackReason(response);
        debugPrint(
          '[FinanceAssistantService] Fallback (${response.statusCode}): $_lastFallbackReason',
        );
        return localReply;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final remoteReply = (body['reply'] as String?)?.trim();
      final source = (body['source'] ?? body['provider']) as String?;
      final isLive =
          remoteReply != null &&
          remoteReply.isNotEmpty &&
          const {'gemini', 'openai', 'anthropic'}.contains(source);
      if (isLive) {
        _lastReplyWasLiveAi = true;
        _lastProvider = source;
        _lastModel = body['model'] as String?;
        _lastFallbackReason = null;
        return remoteReply;
      }
      _lastFallbackReason =
          (body['fallbackReason'] as String?) ?? 'empty_or_invalid_ai_response';
      debugPrint(
        '[FinanceAssistantService] Fallback (non-live body): $_lastFallbackReason',
      );
      return localReply;
    } catch (error) {
      _lastFallbackReason = 'client_error:${error.runtimeType}';
      debugPrint('[FinanceAssistantService] Fallback exception: $error');
      return localReply;
    }
  }

  static String _extractFallbackReason(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final reason = decoded['fallbackReason'] as String?;
        if (reason != null && reason.trim().isNotEmpty) {
          return reason.trim();
        }
        final err = decoded['error'] as String?;
        if (err != null && err.trim().isNotEmpty) {
          return 'http_${response.statusCode}:${err.trim()}';
        }
      }
    } catch (_) {}
    return 'http_${response.statusCode}';
  }

  static Map<String, dynamic> _contextFor(
    FinanceSuggestionSnapshot snapshot,
    List<Transaction> transactions, {
    required UserAccount account,
    required List<RefundRecord> refunds,
    required Map<String, double> marketPrices,
  }) {
    final recent = transactions.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final pendingRefunds = refunds.where((refund) => !refund.isReceived);
    final receivedRefunds = refunds.where((refund) => refund.isReceived);
    final byAssetType = <String, double>{};
    for (final holding in snapshot.holdings) {
      byAssetType.update(
        holding.assetType,
        (total) => total + holding.investedAmount,
        ifAbsent: () => holding.investedAmount,
      );
    }
    return {
      'month': DateTime.now().toIso8601String().substring(0, 7),
      'ageYears': account.age,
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
      'activeAutopays': {
        'count': snapshot.activeMandates.length,
        'recordedAmountTotal': snapshot.activeMandates.fold<double>(
          0,
          (sum, mandate) => sum + mandate.amount,
        ),
        'nextDebits': snapshot.activeMandates
            .take(5)
            .map(
              (mandate) => {
                'amount': mandate.amount,
                'cycle': mandate.billingCycle,
                'nextDate': mandate.nextDebitDate.toIso8601String().substring(
                  0,
                  10,
                ),
              },
            )
            .toList(),
      },
      'refunds': {
        'recordCount': refunds.length,
        'pendingCount': pendingRefunds.length,
        'pendingExpectedAmount': pendingRefunds.fold<double>(
          0,
          (sum, refund) => sum + refund.expectedAmount,
        ),
        'receivedCount': receivedRefunds.length,
        'receivedAmount': receivedRefunds.fold<double>(
          0,
          (sum, refund) => sum + (refund.actualReceivedAmount ?? 0),
        ),
      },
      'savedMetalPrices': marketPrices,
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
      'portfolio': {
        'holdingCount': snapshot.holdings.length,
        'investmentActivityCount': snapshot.investmentActivityCount,
        'recordedCostBasis': snapshot.holdings.fold<double>(
          0,
          (total, holding) => total + holding.investedAmount,
        ),
        'costBasisByAssetType': byAssetType,
      },
    };
  }

  static String answerLocally(
    String question,
    FinanceSuggestionSnapshot snapshot, {
    List<RefundRecord> refunds = const [],
    Map<String, double> marketPrices = const {},
  }) {
    final query = question.trim().toLowerCase();
    final month = DateTime.now();
    final monthName = _monthName(month.month);
    String money(double value) => '₹${value.toStringAsFixed(2)}';
    String formattedMoney(double value) =>
        CurrencyFormatter.format(value, currency: '₹', decimals: 2);
    final asksSpend = query.contains('spend') || query.contains('spent');
    if (asksSpend && !query.contains('where') && !query.contains('going')) {
      for (final entry in snapshot.categorySpending.entries) {
        final category = entry.key.toLowerCase();
        final words = category.split(RegExp(r'[^a-z0-9]+'));
        if (query.contains(category) ||
            words.any((word) => word.length > 2 && query.contains(word))) {
          return '**${entry.key} spending**\n'
              '- Recorded this month: ${money(entry.value)}.\n'
              '- This is based only on categorized transactions saved in MyMoney.';
        }
      }
    }
    final requestedAmount = _requestedAmount(query);
    if (query.contains('plan') && requestedAmount != null) {
      final durationDays = _requestedDurationDays(query);
      final plan = SmartAllocationPlan.calculate(
        amount: requestedAmount,
        monthlyExpenses: snapshot.monthlyExpense,
        riskProfile: AllocationRiskProfile.balanced,
        durationDays: durationDays,
        prioritizeEmergencyBuffer: false,
        goldPricePerGram: marketPrices['goldPerGram'],
        silverPricePerGram: marketPrices['silverPerGram'],
      );
      final goldGrams = plan.approximateGoldGrams;
      final silverGrams = plan.approximateSilverGrams;
      final horizonNote = durationDays == null
          ? ''
          : ' for ${durationDays.round()} day(s)';
      return '**Illustrative allocation for ${formattedMoney(plan.totalAmount)}$horizonNote**\n'
          '- Emergency fund / liquid: ${formattedMoney(plan.emergencyFund)} (${plan.percentageOf(plan.emergencyFund).toStringAsFixed(1)}%).\n'
          '- Index funds: ${formattedMoney(plan.indexFunds)} (${plan.percentageOf(plan.indexFunds).toStringAsFixed(1)}%).\n'
          '- Diversified large-cap stocks: ${formattedMoney(plan.largeCapStocks)} (${plan.percentageOf(plan.largeCapStocks).toStringAsFixed(1)}%).\n'
          '- Gold: ${formattedMoney(plan.gold)} (${plan.percentageOf(plan.gold).toStringAsFixed(1)}%)${goldGrams == null ? '' : ' (about ${goldGrams.toStringAsFixed(goldGrams < 0.01 ? 4 : 2)} g at ${formattedMoney(marketPrices['goldPerGram']!)}/g)'}.\n'
          '- Silver: ${formattedMoney(plan.silver)} (${plan.percentageOf(plan.silver).toStringAsFixed(1)}%)${silverGrams == null ? '' : ' (about ${silverGrams.toStringAsFixed(silverGrams < 0.01 ? 4 : 2)} g at ${formattedMoney(marketPrices['silverPerGram']!)}/g)'}.\n'
          '- Informational proportional split using a balanced profile; verify live prices, bills, fees, and risk before acting.';
    }
    if ((query.contains('price') || query.contains('rate')) &&
        (query.contains('gold') ||
            query.contains('silver') ||
            query.contains('copper'))) {
      final requested = <(String label, String key, String unit)>[
        if (query.contains('gold')) ('Gold (24K)', 'goldPerGram', 'g'),
        if (query.contains('silver')) ('Silver (999)', 'silverPerGram', 'g'),
        if (query.contains('copper'))
          ('Physical Copper LME', 'copperPerKg', 'kg'),
      ];
      final quotes = requested
          .map((item) {
            final price = marketPrices[item.$2];
            return price == null || !price.isFinite || price <= 0
                ? '- ${item.$1}: no saved local benchmark is available.'
                : '- ${item.$1}: ${formattedMoney(price)} per ${item.$3} (last saved locally; not a live quote).';
          })
          .join('\n');
      return '**Saved metal prices**\n$quotes\n'
          '- Refresh market data in MyMoney for a newer quote; local prices can be delayed.';
    }
    if (query.contains('budget')) {
      final budget = snapshot.budget;
      if (budget == null) {
        return '**Budget status**\n'
            '- No active budget is recorded.\n'
            '- Add a budget to compare spending with a limit.';
      }
      final over = budget.spent > budget.amount;
      return '**${budget.name} budget**\n'
          '- Limit: ${money(budget.amount)}; spent: ${money(budget.spent)}.\n'
          '- ${over ? 'Over by ${money(budget.spent - budget.amount)}' : 'Remaining: ${money(budget.remaining)}'} (${(budget.progress * 100).toStringAsFixed(0)}% used).\n'
          '- Check the budget period and review recent category entries before adjusting the limit.';
    }
    if (query.contains('emergency') || query.contains('buffer')) {
      if (snapshot.monthlyExpense <= 0) {
        return '**Emergency buffer**\n'
            '- There is no positive monthly expense figure to estimate coverage.\n'
            '- Record normal monthly expenses to calculate a 3–6 month buffer.';
      }
      final months = snapshot.remainingBalance / snapshot.monthlyExpense;
      final target = snapshot.monthlyExpense * 3;
      final sixMonthTarget = snapshot.monthlyExpense * 6;
      final shortfall = (target - snapshot.remainingBalance).clamp(0.0, target);
      return '**Emergency buffer estimate**\n'
          '- Ledger balance: ${money(snapshot.remainingBalance)}; monthly expenses: ${money(snapshot.monthlyExpense)}.\n'
          '- Approximate coverage: ${months.clamp(0.0, 1000000).toStringAsFixed(1)} months; a 3–6 month reference range is ${money(target)}–${money(sixMonthTarget)}.\n'
          '- ${shortfall > 0 ? 'About ${money(shortfall)} remains to reach three months of expenses.' : 'The ledger balance meets the three-month reference.'} Pending bills may reduce the usable amount.';
    }
    if (query.contains('refund')) {
      final pending = refunds.where((refund) => !refund.isReceived);
      final received = refunds.where((refund) => refund.isReceived);
      final pendingAmount = pending.fold<double>(
        0,
        (sum, refund) => sum + refund.expectedAmount,
      );
      final receivedAmount = received.fold<double>(
        0,
        (sum, refund) => sum + (refund.actualReceivedAmount ?? 0),
      );
      return '**Refund tracker snapshot**\n'
          '- ${pending.length} pending refund(s): ${money(pendingAmount)} expected.\n'
          '- ${received.length} received refund(s): ${money(receivedAmount)} recorded.\n'
          '- Check due dates and update records when funds arrive; estimates are not guaranteed.';
    }
    if (query.contains('autopay') || query.contains('recurring')) {
      final mandates = snapshot.activeMandates;
      final total = mandates.fold<double>(
        0,
        (sum, mandate) => sum + mandate.amount,
      );
      final upcoming = mandates
          .where((mandate) => mandate.daysUntilDebit(from: month) >= 0)
          .take(3)
          .map(
            (mandate) =>
                '${mandate.name}: ${money(mandate.amount)} on ${mandate.nextDebitDate.toLocal().toString().substring(0, 10)}',
          )
          .join('\n');
      return '**Active autopays**\n'
          '- ${mandates.length} active mandate(s); recorded amounts total ${money(total)} (billing cycles differ).\n'
          '${upcoming.isEmpty ? '- No upcoming debit dates are recorded.\n' : '$upcoming\n'}'
          '- Confirm the next dates and keep expected debits in your available balance.';
    }
    if (query.contains('saving rate') || query.contains('savings rate')) {
      final rate = snapshot.savingsRatePercent;
      final deficit = snapshot.netSavings < 0;
      return '**Savings rate for $monthName**\n'
          '- Income: ${money(snapshot.monthlyIncome)}; spending: ${money(snapshot.monthlyExpense)}.\n'
          '- Net recorded savings: ${money(snapshot.netSavings)}${rate == null ? ' (rate unavailable because no income is recorded)' : ' (${rate.toStringAsFixed(1)}%)'}.\n'
          '- ${deficit ? 'Spending currently exceeds income by ${money(snapshot.netSavings.abs())}; check recurring debits, essential costs, and recent uncategorized transactions first.' : 'This month-to-date ratio may change as transactions are added.'}';
    }
    if (query.contains('investment') ||
        query.contains('portfolio') ||
        query.contains('holding')) {
      if (snapshot.holdings.isEmpty) {
        return '**Recorded portfolio**\n'
            '- No active investment holdings are recorded in this MyMoney account.';
      }
      final invested = snapshot.holdings.fold<double>(
        0,
        (total, holding) => total + holding.investedAmount,
      );
      final byType = <String, double>{};
      for (final holding in snapshot.holdings) {
        byType.update(
          holding.assetType,
          (total) => total + holding.investedAmount,
          ifAbsent: () => holding.investedAmount,
        );
      }
      final mix = byType.entries
          .map((entry) => '${entry.key}: ${money(entry.value)}')
          .join('\n');
      return '**Recorded portfolio**\n'
          '- ${snapshot.holdings.length} active holding(s); recorded purchase cost: ${money(invested)}.\n'
          '${mix.isEmpty ? '- No asset categories recorded yet.\n' : '$mix\n'}'
          '- These are cost-basis figures, not current prices, returns, or performance. Review diversification and fees before making decisions.';
    }
    if (query.contains('where') ||
        query.contains('category') ||
        query.contains('going') ||
        asksSpend ||
        query.contains('analyz')) {
      final top = snapshot.topCategories;
      if (top.isEmpty) {
        return '**Spending snapshot for $monthName**\n'
            '- No categorized expenses are recorded yet.\n'
            '- Add or import transactions to see a breakdown.';
      }
      final categoryTotal = snapshot.categorySpending.values.fold<double>(
        0,
        (sum, value) => sum + value,
      );
      final breakdown = top
          .map(
            (entry) =>
                '- **${entry.key}:** ${money(entry.value)} (${snapshot.monthlyExpense <= 0 ? '0.0' : (entry.value / snapshot.monthlyExpense * 100).toStringAsFixed(1)}% of recorded expenses)',
          )
          .join('\n');
      final biggest = top.first;
      final rate = snapshot.savingsRatePercent;
      return '**Spending snapshot for $monthName**\n'
          '$breakdown\n'
          '- Tracked monthly spending: ${money(snapshot.monthlyExpense)}; categorized total: ${money(categoryTotal)}.\n'
          '- Net savings: ${money(snapshot.netSavings)}${rate == null ? '' : ' (${rate.toStringAsFixed(1)}% of recorded income)'}.\n'
          '- Review ${biggest.key} first for recurring or flexible costs; category totals only include records saved in MyMoney.';
    }
    if (query.contains('balance') || query.contains('remaining')) {
      if (query.contains('save')) {
        return '**Balance and savings plan**\n'
            '- Current recorded ledger balance: ${money(snapshot.remainingBalance)} (pending obligations may not be reflected).\n'
            '- ${_savingPlan(query, snapshot, month)}';
      }
      return '**Recorded balance**\n'
          '- Current ledger balance: ${money(snapshot.remainingBalance)}.\n'
          '- It may not include pending transactions or upcoming obligations.';
    }
    if (query.contains('save')) {
      final rate = snapshot.savingsRatePercent;
      final topCategory = snapshot.topCategories.isEmpty
          ? null
          : snapshot.topCategories.first;
      return '**Ways to save more**\n'
          '- Recorded net savings: ${money(snapshot.netSavings)}${rate == null ? '' : ' (${rate.toStringAsFixed(1)}% of income)'}.\n'
          '${topCategory == null ? '- Add categorized spending to identify the largest flexible cost.\n' : '- Largest category is ${topCategory.key} at ${money(topCategory.value)}; review recurring or optional purchases there.\n'}'
          '- ${_savingPlan(query, snapshot, month)}';
    }
    return '**Finance snapshot for $monthName**\n'
        '- Income: ${money(snapshot.monthlyIncome)}; expenses: ${money(snapshot.monthlyExpense)}; net: ${money(snapshot.netSavings)}.\n'
        '- Current ledger balance: ${money(snapshot.remainingBalance)}.\n'
        '- Ask about spending, savings rate, budget, emergency buffer, autopays, refunds, or your portfolio. This local analyzer uses saved MyMoney records only.';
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
    final match = RegExp(
      r'(?:₹|rs\.?\s*)([0-9][0-9,]*(?:\.[0-9]+)?)\s*(lakh|lac|l|crore|cr)?',
    ).firstMatch(query);
    final raw = match?.group(1)?.replaceAll(',', '');
    final value = raw == null ? null : double.tryParse(raw);
    if (value == null) return null;
    final multiplier = switch (match!.group(2)?.toLowerCase()) {
      'lakh' || 'lac' || 'l' => 100000.0,
      'crore' || 'cr' => 10000000.0,
      _ => 1.0,
    };
    return value * multiplier;
  }

  static double? _requestedDurationDays(String query) {
    final match = RegExp(
      r'\b(\d+(?:\.\d+)?)\s*(day|days|week|weeks|month|months|year|years|yr|yrs)\b',
    ).firstMatch(query);
    if (match == null) return null;
    final value = double.tryParse(match.group(1)!);
    if (value == null || !value.isFinite || value <= 0) return null;
    final unit = match.group(2)!.toLowerCase();
    return switch (unit) {
      'day' || 'days' => value,
      'week' || 'weeks' => value * 7.0,
      'month' || 'months' => value * 30.4375,
      _ => value * 365.25,
    };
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
