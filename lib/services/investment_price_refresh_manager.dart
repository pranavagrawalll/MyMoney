import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/models/investment_market_price.dart';
import 'package:mymoney/services/market_price_service.dart';

enum MarketRefreshInterval {
  automatic,
  threeHours,
  sixHours,
  twelveHours,
  twentyFourHours,
}

extension MarketRefreshIntervalX on MarketRefreshInterval {
  String get storageValue => switch (this) {
    MarketRefreshInterval.automatic => 'automatic',
    MarketRefreshInterval.threeHours => '3h',
    MarketRefreshInterval.sixHours => '6h',
    MarketRefreshInterval.twelveHours => '12h',
    MarketRefreshInterval.twentyFourHours => '24h',
  };

  String get label => switch (this) {
    MarketRefreshInterval.automatic => 'Automatic (6 hours)',
    MarketRefreshInterval.threeHours => 'Every 3 hours',
    MarketRefreshInterval.sixHours => 'Every 6 hours',
    MarketRefreshInterval.twelveHours => 'Every 12 hours',
    MarketRefreshInterval.twentyFourHours => 'Every 24 hours',
  };

  Duration get duration => switch (this) {
    MarketRefreshInterval.automatic => const Duration(hours: 6),
    MarketRefreshInterval.threeHours => const Duration(hours: 3),
    MarketRefreshInterval.sixHours => const Duration(hours: 6),
    MarketRefreshInterval.twelveHours => const Duration(hours: 12),
    MarketRefreshInterval.twentyFourHours => const Duration(hours: 24),
  };

  static MarketRefreshInterval fromStorage(String? value) =>
      MarketRefreshInterval.values.firstWhere(
        (item) => item.storageValue == value,
        orElse: () => MarketRefreshInterval.automatic,
      );
}

class InvestmentPriceRefreshManager extends ChangeNotifier {
  static const _intervalKey = 'investment_market_refresh_interval';
  static const _lastSuccessKey = 'investment_market_last_success';
  static const _lastAttemptKey = 'investment_market_last_attempt';
  static const _cooldownKey = 'investment_market_cooldown_until';
  static const _manualCooldown = Duration(seconds: 60);

  final AppDatabase _database;
  final MarketPriceService _service;

  InvestmentPriceRefreshManager({
    AppDatabase? database,
    MarketPriceService? service,
  }) : _database = database ?? AppDatabase.instance,
       _service = service ?? MarketPriceService();

  Timer? _timer;
  Timer? _countdownTimer;
  bool _started = false;
  bool _disposed = false;
  bool isRefreshing = false;
  String? errorMessage;
  String? infoMessage;
  DateTime? lastUpdated;
  DateTime? nextRefreshAt;
  DateTime? cooldownUntil;
  DateTime? _lastAttemptAt;
  MarketRefreshInterval interval = MarketRefreshInterval.automatic;
  List<InvestmentMarketPrice> prices = [];

  bool get hasPrices => prices.isNotEmpty;

  String get refreshAvailability {
    final now = DateTime.now();
    if (cooldownUntil != null && cooldownUntil!.isAfter(now)) {
      final seconds = cooldownUntil!.difference(now).inSeconds;
      return 'Next manual refresh in ${seconds}s';
    }
    if (isRefreshing) return 'Checking latest prices…';
    return 'Manual refresh is available';
  }

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    final prefs = await SharedPreferences.getInstance();
    if (_disposed) return;
    interval = MarketRefreshIntervalX.fromStorage(
      prefs.getString(_intervalKey),
    );
    final last = prefs.getString(_lastSuccessKey);
    if (last != null) lastUpdated = DateTime.tryParse(last);
    final cooldown = prefs.getString(_cooldownKey);
    if (cooldown != null) cooldownUntil = DateTime.tryParse(cooldown);
    final attempt = prefs.getString(_lastAttemptKey);
    if (attempt != null) _lastAttemptAt = DateTime.tryParse(attempt);
    await loadCachedPrices();
    if (_disposed) return;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_started && !_disposed) notifyListeners();
    });
    _scheduleNext();
    if (_isDue && !_disposed) {
      await refresh(manual: false);
    }
  }

  DateTime? get _latestRefreshAttempt {
    final success = lastUpdated;
    final attempt = _lastAttemptAt;
    if (success == null) return attempt;
    if (attempt == null) return success;
    return success.isAfter(attempt) ? success : attempt;
  }

  bool get _isDue {
    final base = _latestRefreshAttempt;
    if (base == null) return true;
    return DateTime.now().isAfter(base.add(interval.duration)) ||
        DateTime.now().isAtSameMomentAs(base.add(interval.duration));
  }

  Future<void> setInterval(MarketRefreshInterval value) async {
    interval = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_intervalKey, value.storageValue);
    _scheduleNext();
    notifyListeners();
  }

  Future<void> loadCachedPrices() async {
    if (_disposed) return;
    final db = await _database.database;
    if (_disposed) return;
    final rows = await db.query(
      'investment_price_cache',
      where: 'market = ? AND asset_type IN (?, ?)',
      whereArgs: ['INDIA', 'Gold', 'Silver'],
      orderBy: 'asset_type ASC, symbol ASC',
    );
    if (_disposed) return;
    prices = rows.map(InvestmentMarketPrice.fromMap).toList();
    if (prices.isNotEmpty) {
      final latest = prices
          .map((p) => p.fetchedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      lastUpdated ??= latest;
    }
    _updateNextRefresh();
    if (!_disposed) notifyListeners();
  }

  Future<bool> refresh({bool manual = true}) async {
    if (isRefreshing) return false;
    final now = DateTime.now();
    if (manual && cooldownUntil != null && cooldownUntil!.isAfter(now)) {
      errorMessage = refreshAvailability;
      notifyListeners();
      return false;
    }
    if (!manual && !_isDue) return false;

    isRefreshing = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    _lastAttemptAt = now;
    // Manual requests consume the same cooldown even when the provider fails.
    if (manual) {
      cooldownUntil = now.add(_manualCooldown);
      await prefs.setString(_cooldownKey, cooldownUntil!.toIso8601String());
    }
    await prefs.setString(_lastAttemptKey, now.toIso8601String());

    try {
      final snapshot = await _service.fetchIndianGoldSilver();
      await _saveSnapshot(snapshot);
      lastUpdated = DateTime.now();
      if (manual) {
        cooldownUntil = DateTime.now().add(_manualCooldown);
        await prefs.setString(_cooldownKey, cooldownUntil!.toIso8601String());
      }
      await prefs.setString(_lastSuccessKey, lastUpdated!.toIso8601String());
      infoMessage = 'Indian gold and silver rates updated successfully.';
      return true;
    } on MarketPriceException catch (error) {
      errorMessage = error.message;
      if (error.statusCode == 429 ||
          error.statusCode == 500 ||
          error.statusCode == 502 ||
          error.statusCode == 503 ||
          error.statusCode == 504) {
        // Respect provider failures; never spin on a zero-delay retry loop.
        cooldownUntil = DateTime.now().add(const Duration(minutes: 15));
        await prefs.setString(_cooldownKey, cooldownUntil!.toIso8601String());
      }
      return false;
    } on TimeoutException {
      errorMessage = 'The price source took too long to respond. Saved prices are still available.';
      cooldownUntil = DateTime.now().add(const Duration(minutes: 15));
      await prefs.setString(_cooldownKey, cooldownUntil!.toIso8601String());
      return false;
    } catch (error, stackTrace) {
      developer.log(
        'Could not refresh Indian gold and silver prices.',
        name: 'MyMoney.MarketWatch',
        error: error,
        stackTrace: stackTrace,
      );
      errorMessage = 'Could not refresh prices. Saved prices are still available; please try again later.';
      cooldownUntil = DateTime.now().add(const Duration(minutes: 15));
      await prefs.setString(_cooldownKey, cooldownUntil!.toIso8601String());
      return false;
    } finally {
      isRefreshing = false;
      if (!_disposed) {
        _scheduleNext();
        await loadCachedPrices();
        if (!_disposed) notifyListeners();
      }
    }
  }

  Future<void> _saveSnapshot(MetalPriceSnapshot snapshot) async {
    final db = await _database.database;
    final fetchedAt = DateTime.now().toIso8601String();
    final asOf = snapshot.asOf.toIso8601String();
    final age = DateTime.now().difference(snapshot.asOf).inMinutes;
    final status = age <= 45 ? 'fresh' : (age <= 180 ? 'delayed' : 'stale');

    final values = <({String asset, String side, double price})>[
      (asset: 'Gold', side: 'BUY', price: snapshot.goldBuy),
      (asset: 'Gold', side: 'SELL', price: snapshot.goldSell),
      (asset: 'Silver', side: 'BUY', price: snapshot.silverBuy),
      (asset: 'Silver', side: 'SELL', price: snapshot.silverSell),
    ];

    await db.transaction((txn) async {
      for (final item in values) {
        final id =
            'india_${item.asset.toLowerCase()}_${item.side.toLowerCase()}';
        await txn.insert('investment_price_cache', {
          'id': id,
          'asset_type': item.asset,
          'asset_name': item.asset,
          'symbol': item.side,
          'market': 'INDIA',
          'price': item.price,
          'currency': 'INR',
          'price_unit': 'gram',
          'source': snapshot.source,
          'price_status': status,
          'as_of': asOf,
          'fetched_at': fetchedAt,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        // Keep the latest quote cache for fast reads, and append an immutable
        // dated row so later charts can study every successful refresh.
        await txn.insert('investment_price_history', {
          'id': '${id}_${DateTime.now().microsecondsSinceEpoch}',
          'asset_type': item.asset,
          'asset_name': item.asset,
          'symbol': null,
          'market': 'INDIA',
          'purity': null,
          'quote_side': item.side,
          'price': item.price,
          'currency': 'INR',
          'price_unit': 'gram',
          'source': snapshot.source,
          'price_status': status,
          'as_of': asOf,
          'fetched_at': fetchedAt,
          'granularity': 'snapshot',
        });
      }
    });
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (!_started) return;
    _updateNextRefresh();
    final delay = nextRefreshAt == null
        ? Duration.zero
        : nextRefreshAt!.difference(DateTime.now());
    _timer = Timer(delay.isNegative ? Duration.zero : delay, () async {
      await refresh(manual: false);
      _scheduleNext();
    });
  }

  void _updateNextRefresh() {
    // Always schedule from the most recent attempt, not an older successful
    // quote. Otherwise a failed refresh can remain permanently overdue.
    final base = _latestRefreshAttempt;
    final scheduled = base == null
        ? DateTime.now()
        : base.add(interval.duration);
    final cooldown = cooldownUntil;
    nextRefreshAt = cooldown != null && cooldown.isAfter(scheduled)
        ? cooldown
        : scheduled;
  }

  @override
  void dispose() {
    _disposed = true;
    _started = false;
    _timer?.cancel();
    _countdownTimer?.cancel();
    _service.close();
    super.dispose();
  }
}
