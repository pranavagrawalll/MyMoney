import 'package:shared_preferences/shared_preferences.dart';

class MarketGraphPreferences {
  const MarketGraphPreferences._();

  static const String storageKey = 'mymoney_market_visible_graph_items_v1';

  static const Map<String, String> labels = {
    'investedRates': 'My Invested Assets Rates',
    'gold24k': 'Gold 24K',
    'silver': 'Silver',
    'copper': 'Copper LME',
    'copperScrap': 'Copper Scrap',
    'liveCandles': 'Live Candles',
    'intradayMovement': 'Intraday Movement',
    'monthlyAverage': 'Monthly Average',
    'weeklyAverage': 'Weekly Average',
    'histogram': 'Histogram',
    'comparison': 'Indexed Performance Comparison',
    'goldPurity': 'Gold Purity Comparison',
    'growwStocks': 'Groww Stocks',
    'growwEtfs': 'Groww ETFs',
  };

  /// Defaults keep only ONE primary comparison graph enabled (`comparison`);
  /// `goldPurity` remains toggleable via Graph Preferences or the single
  /// comparison card's segmented switcher.
  static Set<String> get defaults => labels.keys
      .where((k) => k != 'goldPurity')
      .toSet();

  static Future<Set<String>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList(storageKey);
    if (saved == null) return defaults;
    return saved.where(labels.containsKey).toSet();
  }

  static Future<void> save(Set<String> visibleItems) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      storageKey,
      labels.keys.where(visibleItems.contains).toList(),
    );
  }
}
