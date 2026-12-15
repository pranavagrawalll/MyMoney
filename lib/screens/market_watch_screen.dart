import 'package:material_ui/material_ui.dart';
import 'package:mymoney/widgets/investment_market_watch.dart';

/// Market-wide rates and historical analysis live here.
/// InvestmentMarketWatch owns its own scrolling layout and already includes
/// the historical price analysis section. Do not wrap it in another ListView
/// or add a second InvestmentPriceHistorySection here.
class MarketWatchScreen extends StatelessWidget {
  const MarketWatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InvestmentMarketWatch();
  }
}
