import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/services/currency_exchange_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wires [CurrencyExchangeService] into account balances, totals, analytics,
/// and exports so accounts stored in native currencies (USD, EUR, AED, etc.)
/// automatically convert into the user's base display currency.
class MultiCurrencyLedger {
  MultiCurrencyLedger({CurrencyExchangeService? exchangeService})
    : _exchange = exchangeService ?? CurrencyExchangeService();

  final CurrencyExchangeService _exchange;
  static const String baseCurrencyPrefKey = 'mymoney_base_display_currency';

  CurrencyRateSnapshot? _latestSnapshot;
  String _baseCurrency = 'INR';

  String get baseCurrency => _baseCurrency;
  CurrencyRateSnapshot? get snapshot => _latestSnapshot;

  Future<String> loadBaseCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    _baseCurrency =
        (prefs.getString(baseCurrencyPrefKey) ?? 'INR').toUpperCase();
    return _baseCurrency;
  }

  Future<void> setBaseCurrency(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return;
    _baseCurrency = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(baseCurrencyPrefKey, normalized);
    await refreshRates();
  }

  Future<CurrencyRateSnapshot?> refreshRates() async {
    final base = await loadBaseCurrency();
    _latestSnapshot = await _exchange.fetchLatestRates(baseCurrency: base);
    return _latestSnapshot;
  }

  /// Converts [amount] from [fromCurrency] to [toCurrency] using [snapshot].
  /// Returns [amount] unchanged if currencies match or no live/cached rate exists.
  static double convertAmount({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
    required CurrencyRateSnapshot? snapshot,
  }) {
    final from = fromCurrency.trim().toUpperCase();
    final to = toCurrency.trim().toUpperCase();
    if (from == to || snapshot == null) return amount;

    final rateFrom = snapshot.rateFor(from);
    final rateTo = snapshot.rateFor(to);
    if (rateFrom == null || rateTo == null || rateFrom <= 0) {
      return amount;
    }
    return amount * (rateTo / rateFrom);
  }

  /// Converts an account balance into [baseCurrency].
  double accountBalanceInBase(FinanceAccount account) => convertAmount(
    amount: account.balance,
    fromCurrency: account.currency,
    toCurrency: _baseCurrency,
    snapshot: _latestSnapshot,
  );

  /// Sums all Cash/Card/UPI/Bank accounts converted into [baseCurrency].
  double totalBalanceInBase(List<FinanceAccount> accounts) => accounts.fold(
    0.0,
    (sum, a) => sum + accountBalanceInBase(a),
  );

  static String symbolFor(String code) =>
      CurrencyExchangeService.metadataFor(code).symbol;
}
