import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/services/market_proxy_client.dart';

/// A published recycler buying quote. This is a SELL reference for the user.
/// When the publisher gives a range, [pricePerKg] is its midpoint and the
/// original low/high values are retained for display (not presented as a
/// separate BUY/SELL pair).
class PublicScrapQuote {
  final String area;
  final String material;
  final double pricePerKg;
  final double? rangeLow;
  final double? rangeHigh;
  final DateTime publishedAt;
  final String source;
  final bool isStale;

  const PublicScrapQuote({
    required this.area,
    required this.material,
    required this.pricePerKg,
    this.rangeLow,
    this.rangeHigh,
    required this.publishedAt,
    required this.source,
    required this.isStale,
  });

  String get sourceWithRange {
    if (rangeLow == null || rangeHigh == null) return source;
    return '$source [RANGE:${rangeLow!.toStringAsFixed(2)}-${rangeHigh!.toStringAsFixed(2)}]';
  }
}

class CopperScrapMarketService {
  static final Uri _ratesUri = Uri.parse(
    'https://www.nationalrecycling.in/scrap-rates/',
  );
  static final Uri _industrialUri = Uri.parse(
    'https://www.nationalrecycling.in/scrap-rates/industrial/',
  );
  static final Uri _stainlessBenchmarkUri = Uri.parse(
    'https://scrapxtrade.com/today-ss-stainless-steel-price',
  );
  static const String _source =
      'National Recycling (published recycler buying rate)';

  final http.Client _client;

  CopperScrapMarketService({http.Client? client})
    : _client = client ?? http.Client();

  Future<List<PublicScrapQuote>> fetchNationalRecyclingRates() async {
    final parsed = <String, _ParsedRate>{};
    Future<String?> fetchOptionalPage(Uri uri) async {
      try {
        return await _getPage(uri);
      } catch (_) {
        return null;
      }
    }

    final mainPageFuture = fetchOptionalPage(_ratesUri);
    final industrialPageFuture = fetchOptionalPage(_industrialUri);
    final stainlessBenchmarkFuture = fetchOptionalPage(_stainlessBenchmarkUri);

    // The publisher currently renders the rate cards/table as page-builder
    // blocks, not HTML <tr> elements. Parse the visible text around each
    // material instead of depending on table markup.
    const mainMaterials = <String, String>{
      'Copper': 'Copper Scrap',
      'Brass': 'Brass Scrap',
      'Aluminium': 'Aluminium Scrap',
      'Zinc': 'Zinc Scrap',
      'Lead': 'Lead Scrap',
      'Nickel': 'Nickel Scrap',
    };
    String? mainHtml;
    DateTime? mainDate;
    mainHtml = await mainPageFuture;
    if (mainHtml != null) {
      final mainText = _plainText(mainHtml);
      mainDate = _extractDate(mainText);
      if (mainDate != null) {
        for (final entry in mainMaterials.entries) {
          final rate = _findMaterialRate(mainText, entry.key, date: mainDate);
          if (rate != null) parsed[entry.value] = rate;
        }
      }
    }

    // Industrial page publishes explicit iron and steel ranges for the
    // Mumbai / Thane / Navi Mumbai service region. Combine both published
    // bands into one neutral category range, then display its midpoint.
    final industrialHtml = await industrialPageFuture;
    if (industrialHtml != null) {
      final html = industrialHtml;
      final text = _plainText(html);
      final date = _extractDate(text) ?? mainDate;
      if (date != null) {
        final iron = _findMaterialRate(
          text,
          'Iron',
          date: date,
          requireScrapWord: true,
        );
        final steel = _findMaterialRate(
          text,
          'Steel',
          date: date,
          requireScrapWord: true,
        );
        if (iron != null) {
          parsed['Iron Scrap'] = iron;
        }
        if (steel != null) {
          parsed['Steel Scrap'] = steel;
        }
        if (iron != null && steel != null) {
          final low = [
            iron.rangeLow ?? iron.value,
            steel.rangeLow ?? steel.value,
          ].reduce((a, b) => a < b ? a : b);
          final high = [
            iron.rangeHigh ?? iron.value,
            steel.rangeHigh ?? steel.value,
          ].reduce((a, b) => a > b ? a : b);
          parsed['Iron / Steel Scrap'] = _ParsedRate(
            value: (low + high) / 2,
            rangeLow: low,
            rangeHigh: high,
            date: date,
          );
        } else if (iron != null || steel != null) {
          final available = iron ?? steel!;
          parsed['Iron / Steel Scrap'] = available;
        }
      }
    }

    // The publisher exposes stainless rates in its embedded data rather than
    // the visible page text used by the other material cards.
    _ParsedRate? stainless;
    if (mainHtml != null && mainDate != null) {
      stainless =
          _findEmbeddedStainlessRate(mainHtml, fallbackDate: mainDate) ??
          _findMaterialRate(
            _plainText(mainHtml),
            'Stainless steel',
            date: mainDate,
          );
    }
    if (stainless == null) {
      final benchmarkHtml = await stainlessBenchmarkFuture;
      if (benchmarkHtml != null) {
        stainless = _findScrapXTradeStainlessRate(benchmarkHtml);
      }
    }
    if (stainless != null) parsed['Stainless Steel Scrap'] = stainless;

    if (parsed.isEmpty) {
      throw Exception(
        'The publisher page loaded, but no supported material rates could be parsed. Existing saved rates were kept.',
      );
    }

    // The publisher identifies its coverage as Mumbai, Thane and Navi Mumbai
    // and lists these service localities. No All-India or Nashik rate is made.
    const coveredAreas = <String>[
      'Mumbai',
      'Dahisar',
      'Borivali',
      'Kandivali',
      'Malad',
      'Goregaon',
      'Jogeshwari',
      'Andheri East',
      'Andheri West',
      'Bandra',
      'Mira-Bhayandar',
      'Vile Parle',
      'Santacruz',
      'BKC',
      'Dadar',
      'Wadala',
      'Sion',
      'Kurla',
      'Ghatkopar',
      'Vikhroli',
      'Powai',
      'Bhandup',
      'Mulund',
      'Chembur',
      'Thane',
      'Bhiwandi',
      'Kalyan-Dombivli',
      'Navi Mumbai',
      'Taloja MIDC',
      'Vashi',
      'Airoli',
      'Mahape',
      'Vasai-Virar',
      'Nariman Point & Fort',
      'Lower Parel',
      'Worli',
    ];

    final quotes = <PublicScrapQuote>[];
    for (final entry in parsed.entries) {
      final rate = entry.value;
      if (!rate.value.isFinite || rate.value <= 0) continue;
      for (final area in coveredAreas) {
        quotes.add(
          PublicScrapQuote(
            area: area,
            material: entry.key,
            pricePerKg: rate.value,
            rangeLow: rate.rangeLow,
            rangeHigh: rate.rangeHigh,
            publishedAt: rate.date,
            source: rate.source ?? _source,
            isStale:
                rate.isStale || DateTime.now().difference(rate.date).inDays > 2,
          ),
        );
      }
    }
    return quotes;
  }

  _ParsedRate? _findMaterialRate(
    String text,
    String material, {
    required DateTime date,
    bool requireScrapWord = false,
  }) {
    final escaped = RegExp.escape(material);
    final suffix = requireScrapWord ? r'\s+scrap' : r'(?:\s+scrap)?';
    // Match only the material's own nearby rate (never bleed into another metal's row).
    final heading = RegExp('\\b$escaped$suffix\\b', caseSensitive: false);
    for (final match in heading.allMatches(text)) {
      final tailEnd = match.end + 90 < text.length
          ? match.end + 90
          : text.length;
      final tail = text.substring(match.end, tailEnd);
      // Skip prose mentions like "Rates for iron, steel... quoted on request".
      if (tail.trimLeft().startsWith(',') ||
          tail.toLowerCase().contains('quoted on request')) {
        continue;
      }
      final rateMatch = RegExp(
        r'^[^₹]{0,28}?₹\s*([\d,]+(?:\.\d+)?)\s*(?:/\s*kg)?\s*(?:[-–—]\s*₹?\s*([\d,]+(?:\.\d+)?))?',
        caseSensitive: false,
      ).firstMatch(tail);
      if (rateMatch == null) continue;

      final first = _number(rateMatch.group(1)!);
      final second = rateMatch.group(2) == null
          ? null
          : _number(rateMatch.group(2)!);
      if (!first.isFinite ||
          first <= 0 ||
          (second != null && (!second.isFinite || second < first))) {
        continue;
      }
      return _ParsedRate(
        value: second == null ? first : (first + second) / 2,
        rangeLow: second == null ? null : first,
        rangeHigh: second,
        date: date,
      );
    }
    return null;
  }

  _ParsedRate? _findEmbeddedStainlessRate(
    String html, {
    required DateTime fallbackDate,
  }) {
    final dataMatch = RegExp(
      r'window\.NRC_RATES\s*=\s*(\{.*?\})\s*;',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (dataMatch == null) return null;

    try {
      final decoded = jsonDecode(dataMatch.group(1)!);
      if (decoded is! Map) return null;
      final rates = decoded['rates'];
      if (rates is! Map) return null;
      final stainless = rates['ss'];
      if (stainless is! Map ||
          !(stainless['label']?.toString().toLowerCase().contains(
                'stainless',
              ) ??
              false)) {
        return null;
      }

      double? readNumber(dynamic raw) {
        if (raw is num && raw.isFinite) return raw.toDouble();
        return double.tryParse(raw?.toString().replaceAll(',', '') ?? '');
      }

      final value = readNumber(stainless['rate']);
      if (value == null || !value.isFinite || value <= 0) return null;
      final low = readNumber(stainless['low']);
      final high = readNumber(stainless['high']);
      if ((low != null && (!low.isFinite || low <= 0)) ||
          (high != null && (!high.isFinite || high <= 0)) ||
          (low != null && high != null && high < low)) {
        return null;
      }

      final rawUpdated = readNumber(stainless['updated']);
      final date = rawUpdated == null || rawUpdated <= 0
          ? _extractDate('updated ${decoded['asOf'] ?? ''}') ?? fallbackDate
          : DateTime.fromMillisecondsSinceEpoch(
              rawUpdated > 1000000000000
                  ? rawUpdated.round()
                  : (rawUpdated * 1000).round(),
              isUtc: true,
            ).toLocal();

      return _ParsedRate(
        value: value,
        rangeLow: low,
        rangeHigh: high,
        date: date,
        isStale: stainless['stale'] == true,
      );
    } on FormatException {
      return null;
    }
  }

  _ParsedRate? _findScrapXTradeStainlessRate(String html) {
    dynamic findProduct(dynamic value) {
      if (value is List) {
        for (final item in value) {
          final found = findProduct(item);
          if (found != null) return found;
        }
      } else if (value is Map) {
        final rawType = value['@type'];
        final isProduct = rawType is List
            ? rawType.any((item) => item.toString().toLowerCase() == 'product')
            : rawType?.toString().toLowerCase() == 'product';
        final name = value['name']?.toString().toLowerCase() ?? '';
        if (isProduct && name.contains('stainless')) return value;
        for (final nested in value.values) {
          final found = findProduct(nested);
          if (found != null) return found;
        }
      }
      return null;
    }

    final scripts = RegExp(
      r'<script\b[^>]*application/ld\+json[^>]*>([\s\S]*?)</script>',
      caseSensitive: false,
    ).allMatches(html);
    Map? offer;
    for (final script in scripts) {
      try {
        final product = findProduct(jsonDecode(script.group(1)!));
        final offers = product is Map ? product['offers'] : null;
        if (offers is Map) {
          offer = offers;
          break;
        } else if (offers is List) {
          offer = offers.whereType<Map>().firstOrNull;
          if (offer != null) break;
        }
      } on FormatException {
        continue;
      }
    }
    if (offer == null || offer['priceCurrency']?.toString() != 'INR') {
      return null;
    }
    final value = double.tryParse(offer['price']?.toString() ?? '');
    if (value == null || !value.isFinite || value <= 0) return null;

    final publishedMatch = RegExp(
      r'recorded on\s+(\d{1,2})\s+([A-Za-z]{3,12}),?\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(html);
    DateTime? publishedAt;
    if (publishedMatch != null) {
      const months = <String, int>{
        'jan': 1,
        'feb': 2,
        'mar': 3,
        'apr': 4,
        'may': 5,
        'jun': 6,
        'jul': 7,
        'aug': 8,
        'sep': 9,
        'oct': 10,
        'nov': 11,
        'dec': 12,
      };
      final day = int.tryParse(publishedMatch.group(1)!);
      final month =
          months[publishedMatch.group(2)!.substring(0, 3).toLowerCase()];
      final year = int.tryParse(publishedMatch.group(3)!);
      if (day != null && month != null && year != null) {
        publishedAt = DateTime(year, month, day);
      }
    }
    publishedAt ??= DateTime.tryParse(offer['validFrom']?.toString() ?? '');
    if (publishedAt == null || publishedAt.isAfter(DateTime.now())) return null;

    return _ParsedRate(
      value: value,
      date: publishedAt,
      isStale: DateTime.now().difference(publishedAt).inDays > 2,
      source: 'ScrapXtrade India-wide stainless benchmark (indicative)',
    );
  }

  Future<String> _getPage(Uri uri) async {
    final response = await MarketProxyClient.get(
      _client,
      uri,
      headers: const {
        'Accept': 'text/html,application/xhtml+xml',
        'User-Agent': 'Mozilla/5.0 (compatible; MyMoneyMarketWatch/1.0)',
      },
    ).timeout(const Duration(seconds: 25));
    if (response.statusCode == 429) {
      throw Exception(
        'National Recycling rate-limited the request (HTTP 429).',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Market source returned HTTP ${response.statusCode}.');
    }
    return response.body;
  }

  double _number(String value) =>
      double.parse(value.replaceAll(',', '').trim());

  DateTime? _extractDate(String text) {
    final match = RegExp(
      r'(?:Rates\s+as\s+on|Live\s+base\s+rates|updated)\s*[:：]?\s*(\d{1,2}\s+[A-Za-z]+\s+\d{4})',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final parts = match.group(1)!.trim().split(RegExp(r'\s+'));
    if (parts.length != 3) return null;
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final day = int.tryParse(parts[0]);
    final month = months[parts[1].substring(0, 3).toLowerCase()];
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  String _plainText(String html) => html
      .replaceAll(
        RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('\u00a0', ' ')
      .replaceAll('&#8377;', '₹')
      .replaceAll('&#x20b9;', '₹')
      .replaceAll('&#X20B9;', '₹')
      .replaceAll('&ndash;', '–')
      .replaceAll('&#8211;', '–')
      .replaceAll('&mdash;', '—')
      .replaceAll('&#8212;', '—')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ');

  void close() => _client.close();
}

class _ParsedRate {
  final double value;
  final double? rangeLow;
  final double? rangeHigh;
  final DateTime date;
  final bool isStale;
  final String? source;

  const _ParsedRate({
    required this.value,
    this.rangeLow,
    this.rangeHigh,
    required this.date,
    this.isStale = false,
    this.source,
  });
}
