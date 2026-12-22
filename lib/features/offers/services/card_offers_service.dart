import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedCardEntry {
  final String name;
  final int pointsBalance;

  const SavedCardEntry({required this.name, this.pointsBalance = 0});

  Map<String, dynamic> toJson() => {
    'name': name,
    'pointsBalance': pointsBalance,
  };

  factory SavedCardEntry.fromJson(Map<String, dynamic> json) => SavedCardEntry(
    name: (json['name'] as String?)?.trim() ?? '',
    pointsBalance: (json['pointsBalance'] as num?)?.round() ?? 0,
  );
}

class CardOfferSource {
  final String title;
  final String url;

  const CardOfferSource({required this.title, required this.url});
}

class CardOffersResult {
  final String cardName;
  final int pointsBalance;
  final String markdown;
  final List<CardOfferSource> sources;
  final bool isLiveGrounded;
  final bool isLiveAi;
  final String? model;
  final DateTime checkedAt;

  const CardOffersResult({
    required this.cardName,
    required this.pointsBalance,
    required this.markdown,
    this.sources = const [],
    this.isLiveGrounded = false,
    this.isLiveAi = false,
    this.model,
    required this.checkedAt,
  });
}

class CardOffersService {
  CardOffersService({
    http.Client? client,
    SecureSessionStorage? sessionStorage,
  }) : _client = client ?? http.Client(),
       _sessionStorage = sessionStorage ?? SecureSessionStorage();

  final http.Client _client;
  final SecureSessionStorage _sessionStorage;

  static const String _storageKeyPrefix = 'mymoney_saved_cards_v1_';

  static const List<String> popularIndianCards = [
    'HDFC Regalia Gold',
    'HDFC Infinia Metal',
    'HDFC Millennia',
    'HDFC Diners Club Black',
    'SBI Cashback Card',
    'SBI Card ELITE',
    'ICICI Amazon Pay',
    'ICICI Sapphiro',
    'Axis Atlas',
    'Axis Magnus',
    'Axis Ace',
    'Amex Platinum Travel',
    'Amex Membership Rewards',
    'IDFC FIRST Wealth',
    'Kotak Zen Signature',
    'OneCard Metal',
  ];

  void close() => _client.close();

  static String? validateCardName(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'Please select or enter a card name.';
    if (trimmed.length < 3) return 'Enter at least 3 characters for the card.';
    if (trimmed.length > 120) return 'Card name is too long.';
    return null;
  }

  static int parsePoints(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }

  Future<List<SavedCardEntry>> loadSavedCards({String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_storageKeyPrefix${accountId ?? 'default'}');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SavedCardEntry.fromJson)
          .where((e) => e.name.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SavedCardEntry>> saveCard(
    SavedCardEntry entry, {
    String? accountId,
  }) async {
    final current = (await loadSavedCards(accountId: accountId)).toList();
    final normalized = entry.name.trim().toLowerCase();
    current.removeWhere((c) => c.name.trim().toLowerCase() == normalized);
    current.insert(0, entry);
    final trimmed = current.take(10).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_storageKeyPrefix${accountId ?? 'default'}',
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
    return trimmed;
  }

  Future<List<SavedCardEntry>> removeCard(
    String cardName, {
    String? accountId,
  }) async {
    final current = (await loadSavedCards(accountId: accountId)).toList();
    final normalized = cardName.trim().toLowerCase();
    current.removeWhere((c) => c.name.trim().toLowerCase() == normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_storageKeyPrefix${accountId ?? 'default'}',
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
    return current;
  }

  Future<CardOffersResult> lookupOffers({
    required String cardName,
    required int pointsBalance,
    UserAccount? account,
  }) async {
    final trimmedName = cardName.trim();
    final localFallback = _buildOfflineSummary(trimmedName, pointsBalance);
    if (account == null) return localFallback;

    try {
      final config = await CloudSyncConfig.load();
      if (!config.hasSupabase) return localFallback;
      var session = await _sessionStorage.readCloudSession(account.id);
      if (session == null) return localFallback;
      if (session.accessToken.isEmpty && session.refreshToken.isNotEmpty) {
        session = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (session == null) return localFallback;
        await _sessionStorage.writeCloudSession(account.id, session);
      }
      if (session.accessToken.isEmpty) return localFallback;

      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/functions/v1/card-offers-assistant',
      );
      Future<http.Response> send(String token) => _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'apikey': config.supabaseAnonKey.trim(),
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'cardName': trimmedName,
              'pointsBalance': pointsBalance,
            }),
          )
          .timeout(const Duration(seconds: 32));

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
        return localFallback;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final reply = (body['reply'] as String?)?.trim() ?? '';
      if (reply.isEmpty) return localFallback;

      final rawSources = body['sources'] as List<dynamic>? ?? const [];
      final sources = rawSources
          .whereType<Map<String, dynamic>>()
          .map(
            (s) => CardOfferSource(
              title: (s['title'] as String?)?.trim() ?? 'Source',
              url: (s['url'] as String?)?.trim() ?? '',
            ),
          )
          .where((s) => s.url.startsWith('http'))
          .toList();

      return CardOffersResult(
        cardName: trimmedName,
        pointsBalance: pointsBalance,
        markdown: reply,
        sources: sources,
        isLiveGrounded: body['grounded'] == true,
        isLiveAi: true,
        model: body['model'] as String?,
        checkedAt:
            DateTime.tryParse(body['checkedAt'] as String? ?? '') ??
            DateTime.now(),
      );
    } catch (_) {
      return localFallback;
    }
  }

  static CardOffersResult _buildOfflineSummary(
    String cardName,
    int pointsBalance,
  ) {
    final ptsNote = pointsBalance > 0
        ? '**Reward Points Optimizer ($pointsBalance pts)**\n'
              '- Estimated illustrative range: ₹${(pointsBalance * 0.25).round()} (cash/statement credit at ~₹0.25/pt) to ₹${(pointsBalance * 0.50).round()}–₹${pointsBalance.round()} (travel portals, flights, or airline/hotel transfer partners where supported).\n'
              '- Generally, travel/airline transfers or issuer portals deliver higher value per point than statement credit or physical catalogues.\n'
        : '**Reward Points**\n'
              '- Enter your reward points balance above to compare estimated redemption values across travel, vouchers, and statement credit.\n';

    return CardOffersResult(
      cardName: cardName,
      pointsBalance: pointsBalance,
      isLiveAi: false,
      isLiveGrounded: false,
      checkedAt: DateTime.now(),
      markdown:
          '**Offline checklist for $cardName**\n'
          '- Sign in with cloud sync connected to run a live web-grounded benefit lookup for this exact card.\n\n'
          '**What to verify with your issuing bank**\n'
          '- **Discounts & Dining:** Check merchant-partner apps (Swiggy Dineout, EazyDiner, SmartBuy/Travel Edge, or bank offer portals).\n'
          '- **Airport Lounge Access:** Confirm domestic/international lounge count AND any minimum quarterly/monthly spend criteria before visiting.\n'
          '- **Annual Fee Waiver & Milestones:** Check annual spend waiver thresholds and milestone vouchers/bonus points.\n\n'
          '$ptsNote\n'
          '*Offers and redemption policies can change — verify with your issuing bank before transacting.*',
    );
  }
}
