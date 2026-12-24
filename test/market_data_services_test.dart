import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/services/copper_benchmark_service.dart';
import 'package:mymoney/services/copper_scrap_market_service.dart';
import 'package:mymoney/services/investment_historical_price_service.dart';
import 'package:mymoney/services/investment_price_refresh_manager.dart';
import 'package:mymoney/services/market_price_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDir = await Directory.systemTemp.createTemp('mymoney_market_tests_');
    AppDatabase.setDatabasePathForTesting(p.join(testDir.path, 'mymoney.db'));
  });

  tearDownAll(() async {
    await AppDatabase.instance.close();
    AppDatabase.setDatabasePathForTesting(null);
    if (await testDir.exists()) {
      await testDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await AppDatabase.instance.close();
    final dbFile = File(p.join(testDir.path, 'mymoney.db'));
    if (await dbFile.exists()) {
      await dbFile.delete();
    }
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  test('MarketPriceService parses the current OroPocket response', () async {
    final service = MarketPriceService(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'statusCode': 200,
            'message': 'Asset prices retrieved successfully',
            'data': {
              'gold': {'buy': 12934.67, 'sell': 12485.1},
              'silver': {'buy': 153.66, 'sell': 145.23},
              'timestamp': '2026-12-21T18:50:00.324Z',
            },
          }),
          200,
        );
      }),
    );

    final snapshot = await service.fetchIndianGoldSilver();

    expect(snapshot.goldBuy, 12934.67);
    expect(snapshot.goldSell, 12485.1);
    expect(snapshot.silverBuy, 153.66);
    expect(snapshot.silverSell, 145.23);
    expect(snapshot.asOf, DateTime.parse('2026-12-21T18:50:00.324Z').toLocal());
    service.close();
  });

  test('failed manual metal refresh does not impose a cooldown', () async {
    SharedPreferences.setMockInitialValues({});
    final manager = InvestmentPriceRefreshManager(
      database: AppDatabase.instance,
      service: MarketPriceService(
        client: MockClient((_) async => http.Response('{}', 502)),
      ),
    );
    addTearDown(manager.dispose);

    expect(await manager.refresh(), isFalse);

    expect(manager.cooldownUntil, isNull);
    expect(
      (await SharedPreferences.getInstance()).getString(
        'investment_market_cooldown_until',
      ),
      isNull,
    );
  });

  test(
    'existing failed metal refresh cooldown is cleared when no quote is saved',
    () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        'investment_market_cooldown_until': now
            .add(const Duration(minutes: 13))
            .toIso8601String(),
        'investment_market_last_attempt': now.toIso8601String(),
      });
      final manager = InvestmentPriceRefreshManager(
        database: AppDatabase.instance,
        service: MarketPriceService(
          client: MockClient((_) async => http.Response('{}', 502)),
        ),
      );
      addTearDown(manager.dispose);

      await manager.start();

      expect(manager.cooldownUntil, isNull);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'investment_market_cooldown_until',
        ),
        isNull,
      );
    },
  );

  test(
    'CopperBenchmarkService parses Westmetall + Frankfurter into INR/kg',
    () async {
      final mockClient = MockClient((request) async {
        if (request.url.host.contains('westmetall.com')) {
          return http.Response('''
          <table>
            <tr><th>date</th><th>LME Copper Cash-Settlement</th><th>LME Copper 3-month</th></tr>
            <tr><td>14. December 2026</td><td>11,696.00</td><td>11,758.00</td></tr>
            <tr><td>11. December 2026</td><td>12,007.00</td><td>12,055.50</td></tr>
          </table>
        ''', 200);
        }
        if (request.url.host.contains('frankfurter.app')) {
          return http.Response(
            jsonEncode({
              'amount': 1.0,
              'base': 'USD',
              'rates': {
                '2026-12-11': {'INR': 92.42},
                '2026-12-14': {'INR': 92.19},
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = CopperBenchmarkService(client: mockClient);
      final series = await service.fetchWithHistory();
      expect(series.dailyQuotes.length, 2);
      expect(series.latest.lmeDate, DateTime(2026, 12, 14));
      expect(series.latest.cashUsdPerTonne, 11696.0);
      expect(series.latest.usdInr, 92.19);
      expect(series.latest.inrPerKg, closeTo(11696.0 * 92.19 / 1000, 0.001));
    },
  );

  test('Copper HG=F fallback converts with backup USD/INR rates', () async {
    final firstDate = DateTime.utc(2026, 12, 21);
    final latestDate = DateTime.utc(2026, 12, 22);
    final service = CopperBenchmarkService(
      client: MockClient((request) async {
        if (request.url.host == 'www.westmetall.com') {
          return http.Response('blocked', 403);
        }
        if (request.url.host == 'query1.finance.yahoo.com') {
          return http.Response(
            jsonEncode({
              'chart': {
                'result': [
                  {
                    'timestamp': [
                      firstDate.millisecondsSinceEpoch ~/ 1000,
                      latestDate.millisecondsSinceEpoch ~/ 1000,
                    ],
                    'indicators': {
                      'quote': [
                        {
                          'close': [4.5, 4.6],
                        },
                      ],
                    },
                  },
                ],
                'error': null,
              },
            }),
            200,
          );
        }
        if (request.url.host == 'api.frankfurter.app') {
          return http.Response('Frankfurter unavailable', 503);
        }
        if (request.url.host == 'open.er-api.com') {
          return http.Response(
            jsonEncode({
              'result': 'success',
              'time_last_update_utc': '2026-12-22T00:00:00+00:00',
              'rates': {'INR': 91.25},
            }),
            200,
          );
        }
        return http.Response('Unexpected source ${request.url}', 404);
      }),
    );
    addTearDown(service.close);

    final series = await service.fetchWithHistory();
    expect(series.dailyQuotes, hasLength(2));
    expect(series.latest.lmeDate, latestDate);
    expect(series.latest.sourceName, contains('Yahoo Finance HG=F'));
    expect(series.latest.sourceName, contains('open.er-api.com'));
    expect(
      series.latest.inrPerKg,
      closeTo(4.6 * 2204.62262 * 91.25 / 1000, 0.000001),
    );
  });

  test('Copper web payload parser accepts normalized benchmark history', () {
    final series = CopperBenchmarkService.parseMarketProxyPayload({
      'ok': true,
      'source': 'Yahoo Finance HG=F + open.er-api.com USD/INR',
      'priceInrPerKg': 928.51,
      'asOfDate': '2026-12-22',
      'usdPerPound': 4.6,
      'usdInr': 91.25,
      'history': [
        {
          'asOfDate': '2026-12-21',
          'priceInrPerKg': 908.33,
          'usdPerPound': 4.5,
          'usdInr': 91.25,
        },
        {
          'asOfDate': '2026-12-22',
          'priceInrPerKg': 928.51,
          'usdPerPound': 4.6,
          'usdInr': 91.25,
        },
      ],
    });
    expect(series.latest.inrPerKg, 928.51);
    expect(series.latest.sourceName, contains('open.er-api.com'));
    expect(series.dailyQuotes, hasLength(2));
  });

  test('CopperScrapMarketService parses Copper, Iron Scrap & Steel Scrap without prose false matches', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path == '/scrap-rates/') {
        return http.Response.bytes(
          utf8.encode('''
          <html><body>
            <p>Rates as on 15 December 2026. Rates for iron, steel, e-waste are quoted on request.</p>
            <div>Copper ₹935.71 /kg ₹889–₹982 15 Dec 2026</div>
            <div>Brass ₹645.32 /kg ₹613–₹678 15 Dec 2026</div>
            <div>Aluminium ₹158.80 /kg ₹151–₹167 15 Dec 2026</div>
          </body></html>
        '''),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      }
      if (request.url.path == '/scrap-rates/industrial/') {
        return http.Response.bytes(
          utf8.encode('''
          <html><body>
            <p>Rates as on 15 December 2026. Rates for iron, steel, e-waste are quoted on request.</p>
            <div>Iron scrap ₹26–₹28/kg Steel scrap ₹29–₹33/kg Copper (bare) ₹889–₹982/kg</div>
          </body></html>
        '''),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      }
      return http.Response('Not found', 404);
    });

    final service = CopperScrapMarketService(client: mockClient);
    final quotes = await service.fetchNationalRecyclingRates();

    final mumbaiCopper = quotes.firstWhere(
      (q) => q.area == 'Mumbai' && q.material == 'Copper Scrap',
    );
    final mumbaiIron = quotes.firstWhere(
      (q) => q.area == 'Mumbai' && q.material == 'Iron Scrap',
    );
    final mumbaiSteel = quotes.firstWhere(
      (q) => q.area == 'Mumbai' && q.material == 'Steel Scrap',
    );
    final mumbaiCombined = quotes.firstWhere(
      (q) => q.area == 'Mumbai' && q.material == 'Iron / Steel Scrap',
    );

    expect(mumbaiCopper.pricePerKg, 935.71);
    expect(mumbaiIron.pricePerKg, 27.0);
    expect(mumbaiSteel.pricePerKg, 31.0);
    expect(mumbaiCombined.pricePerKg, 29.5);
    expect(mumbaiCombined.rangeLow, 26.0);
    expect(mumbaiCombined.rangeHigh, 33.0);
  });

  test(
    'CopperScrapMarketService parses the embedded Stainless Steel rate and age',
    () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/scrap-rates/') {
          return http.Response.bytes(
            utf8.encode('''
          <html><body>
            <p>Rates as on 21 December 2026.</p>
            <div>Copper ₹935.71 /kg</div>
            <script type="bv_inline_delayed_js">
              window.NRC_RATES={"rates":{"ss":{"label":"Stainless steel","rate":90,"low":85.5,"high":94.5,"source":"manual","updated":1795151547,"stale":true}},"asOf":"21 Dec 2026"};
            </script>
          </body></html>
        '''),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = CopperScrapMarketService(client: mockClient);
      final quotes = await service.fetchNationalRecyclingRates();
      final stainless = quotes.firstWhere(
        (quote) =>
            quote.area == 'Mumbai' && quote.material == 'Stainless Steel Scrap',
      );

      expect(stainless.pricePerKg, 90);
      expect(stainless.rangeLow, 85.5);
      expect(stainless.rangeHigh, 94.5);
      expect(stainless.isStale, isTrue);
      expect(
        stainless.publishedAt,
        DateTime.fromMillisecondsSinceEpoch(
          1795151547 * 1000,
          isUtc: true,
        ).toLocal(),
      );
    },
  );

  test('CopperScrapMarketService falls back to dated India-wide stainless benchmark', () async {
    final benchmarkDate = DateTime.now().subtract(const Duration(days: 1));
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final benchmarkDateText =
        '${benchmarkDate.day} ${monthNames[benchmarkDate.month - 1]}, ${benchmarkDate.year}';
    final validFrom =
        '${benchmarkDate.year}-${benchmarkDate.month.toString().padLeft(2, '0')}-${benchmarkDate.day.toString().padLeft(2, '0')}';
    final mockClient = MockClient((request) async {
      if (request.url.host == 'www.nationalrecycling.in' &&
          request.url.path == '/scrap-rates/') {
        return http.Response.bytes(
          utf8.encode('''
            <p>Rates as on 21 December 2026.</p>
            <div>Copper ₹935.71 /kg</div>
          '''),
          200,
        );
      }
      if (request.url.host == 'www.nationalrecycling.in' &&
          request.url.path == '/scrap-rates/industrial/') {
        return http.Response('Unavailable', 503);
      }
      if (request.url.host == 'scrapxtrade.com') {
        return http.Response.bytes(
          utf8.encode('''
            <script type="application/ld+json">
              {"@type":"Product","name":"SS Stainless Steel Scrap India",
               "offers":{"priceCurrency":"INR","price":"148.20",
                 "validFrom":"$validFrom"}}
            </script>
            <div>Today's live spot benchmark rate was recorded on $benchmarkDateText.</div>
          '''),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = CopperScrapMarketService(client: mockClient);
    final quotes = await service.fetchNationalRecyclingRates();
    final stainless = quotes.firstWhere(
      (quote) => quote.material == 'Stainless Steel Scrap',
    );

    expect(stainless.pricePerKg, 148.20);
    expect(
      stainless.publishedAt,
      DateTime(benchmarkDate.year, benchmarkDate.month, benchmarkDate.day),
    );
    expect(stainless.isStale, isFalse);
    expect(stainless.source, contains('India-wide stainless benchmark'));
    service.close();
  });

  test(
    'stainless benchmark remains available when National Recycling is down',
    () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'scrapxtrade.com') {
          return http.Response('''
          <script type="application/ld+json">
            {"@type":"Product","name":"Stainless steel scrap",
             "offers":{"priceCurrency":"INR","price":"148.20",
               "validFrom":"2026-12-18"}}
          </script>
          <p>Benchmark recorded on 21 Dec, 2026.</p>
        ''', 200);
        }
        return http.Response('Unavailable', 503);
      });

      final service = CopperScrapMarketService(client: mockClient);
      final quotes = await service.fetchNationalRecyclingRates();

      expect(quotes, isNotEmpty);
      expect(
        quotes.every((quote) => quote.material == 'Stainless Steel Scrap'),
        isTrue,
      );
      expect(quotes.first.pricePerKg, 148.20);
      expect(quotes.first.source, contains('India-wide stainless benchmark'));
      service.close();
    },
  );

  test('InvestmentHistoricalPriceService parses Dharun + TrackLivePrice and auto-fetches date rates', () async {
    final mockClient = MockClient((request) async {
      if (request.url.host == 'trackliveprice.com') {
        return http.Response(
          jsonEncode({
            'metal': 'gold',
            'purity': '999',
            'rows': [
              {
                'date': '2026-12-10',
                'close': 12800.0,
                'am': 12750.0,
                'pm': 12800.0,
              },
            ],
          }),
          200,
        );
      }
      if (request.url.host == 'api.dharun.dev') {
        return http.Response(
          jsonEncode({
            'data': {
              'metal': 'gold',
              'purity': '999',
              'rates': [
                {'date': '2026-12-11', 'session': 'AM', 'perGram': 12850.0},
                {'date': '2026-12-11', 'session': 'PM', 'perGram': 12910.0},
              ],
            },
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = InvestmentHistoricalPriceService(client: mockClient);
    final lookup = await service.getRateForDateResult(
      assetType: 'Gold',
      purity: '24K',
      date: DateTime(2026, 12, 11),
      fetchIfMissing: true,
    );

    expect(lookup, isNotNull);
    expect(lookup!.carriedForward, false);
    expect(lookup.point.price, 12910.0);
    expect(lookup.point.open, 12850.0);
    expect(lookup.point.high, 12910.0);
    expect(lookup.point.low, 12850.0);

    // Weekend lookup (Dec 12) carries forward Dec 11's stored rate cleanly.
    final weekendLookup = await service.getRateForDateResult(
      assetType: 'Gold',
      purity: '24K',
      date: DateTime(2026, 12, 12),
      fetchIfMissing: false,
    );
    expect(weekendLookup, isNotNull);
    expect(weekendLookup!.carriedForward, true);
    expect(weekendLookup.point.price, 12910.0);
  });

  test('InvestmentHistoricalPriceService resolves Groww stocks and fetches 1D & daily OHLCV', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.contains('/search/v3/query/')) {
        return http.Response(
          jsonEncode({
            'data': {
              'content': [
                {
                  'entity_type': 'Stocks',
                  'title': 'Tata Motors Ltd',
                  'nse_scrip_code': 'TATAMOTORS',
                  'bse_scrip_code': '500570',
                },
              ],
            },
          }),
          200,
        );
      }
      if (request.url.path.contains('/TATAMOTORS/daily')) {
        return http.Response(
          jsonEncode({
            'candles': [
              [1797306300, 910.0, 915.0, 908.0, 914.5, 10000],
              [1797306600, 914.5, 918.0, 913.0, 917.25, 15000],
            ],
          }),
          200,
        );
      }
      if (request.url.path.contains('/TATAMOTORS/1y')) {
        return http.Response(
          jsonEncode({
            'candles': [
              [1796947200, 900.0, 912.0, 898.0, 909.5, 50000],
              [1797033600, 909.5, 920.0, 907.0, 916.0, 62000],
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = InvestmentHistoricalPriceService(client: mockClient);
    final ticker = await service.resolveStockSymbol('Tata Motors');
    expect(ticker, 'TATAMOTORS.NS');

    final intraday = await service.loadStockSeries(
      symbol: ticker,
      range: '1D',
      forceRefresh: true,
    );
    expect(intraday.length, 2);
    expect(intraday.last.isIntraday, true);
    expect(intraday.last.hasOhlc, true);
    expect(intraday.last.price, 917.25);

    final daily = await service.loadStockSeries(
      symbol: ticker,
      range: '1Y',
      forceRefresh: true,
    );
    expect(daily.length, 2);
    expect(daily.first.isIntraday, false);
    expect(daily.first.open, 900.0);
    expect(daily.last.price, 916.0);

    // Verify stored series restores OHLC metadata from SQLite cleanly.
    final stored = await service.readStoredStockSeries(symbol: ticker);
    expect(stored.length, greaterThanOrEqualTo(2));
    expect(stored.any((p) => p.hasOhlc && p.price == 916.0), true);
  });

  test('InvestmentHistoricalPriceService fetches multi-year old stock dates via Groww all-history and Mutual Fund NAVs via MFAPI', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.contains('/RELIANCE/all')) {
        // 2023-06-15 00:00:00 UTC = 1686787200
        return http.Response(
          jsonEncode({
            'candles': [
              [1686787200, 1250.0, 1265.0, 1245.0, 1260.5, 4200000],
              [1797206400, 1280.0, 1290.0, 1275.0, 1285.0, 3100000],
            ],
          }),
          200,
        );
      }
      if (request.url.host == 'api.mfapi.in' &&
          request.url.path == '/mf/search') {
        return http.Response(
          jsonEncode([
            {
              'schemeCode': 122639,
              'schemeName':
                  'Parag Parikh Flexi Cap Fund - Direct Plan - Growth',
            },
          ]),
          200,
        );
      }
      if (request.url.host == 'api.mfapi.in' &&
          request.url.path == '/mf/122639') {
        return http.Response(
          jsonEncode({
            'meta': {
              'scheme_code': 122639,
              'scheme_name':
                  'Parag Parikh Flexi Cap Fund - Direct Plan - Growth',
            },
            'data': [
              {'date': '14-12-2026', 'nav': '97.01230'},
              {'date': '15-06-2023', 'nav': '58.42100'},
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = InvestmentHistoricalPriceService(client: mockClient);

    final oldStock = await service.getStockRateForDateResult(
      symbol: 'RELIANCE',
      date: DateTime(2023, 6, 15),
    );
    expect(oldStock, isNotNull);
    expect(oldStock!.point.price, 1260.5);

    final mfSearch = await service.searchMutualFunds('Parag Parikh');
    expect(mfSearch.length, 1);
    expect(mfSearch.first.schemeCode, '122639');

    final mfLookup = await service.getMutualFundNavForDateResult(
      schemeOrQuery: '122639',
      date: DateTime(2023, 6, 15),
    );
    expect(mfLookup, isNotNull);
    expect(mfLookup!.point.price, closeTo(58.421, 0.0001));
  });
}
