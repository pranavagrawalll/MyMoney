import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/offers/data/card_catalog_data.dart';
import 'package:mymoney/features/offers/services/card_offers_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:url_launcher/url_launcher.dart';

class CardOffersScreen extends StatefulWidget {
  final ThemePalette palette;
  final UserAccount? account;
  final CardOffersService? service;

  const CardOffersScreen({
    super.key,
    required this.palette,
    this.account,
    this.service,
  });

  @override
  State<CardOffersScreen> createState() => _CardOffersScreenState();
}

class _CardOffersScreenState extends State<CardOffersScreen> {
  final _cardController = TextEditingController();
  final _pointsController = TextEditingController();
  final _catalogSearchController = TextEditingController();
  late final CardOffersService _service;
  List<SavedCardEntry> _savedCards = const [];
  CardOffersResult? _result;
  String? _validationError;
  bool _loading = false;

  String _selectedNetwork = 'All';
  String _selectedBank = 'All';
  String _selectedType = 'All';
  String _selectedCategory = 'All';
  String _catalogQuery = '';

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? CardOffersService();
    _loadSaved();
  }

  @override
  void dispose() {
    _cardController.dispose();
    _pointsController.dispose();
    _catalogSearchController.dispose();
    if (widget.service == null) {
      _service.close();
    }
    super.dispose();
  }

  List<CardCatalogEntry>? _cachedFilteredCatalog;
  String? _cachedCatalogKey;

  List<CardCatalogEntry> get _filteredCatalog {
    final key =
        '$_selectedNetwork|$_selectedBank|$_selectedType|$_selectedCategory|${_catalogQuery.trim()}';
    if (_cachedFilteredCatalog != null && _cachedCatalogKey == key) {
      return _cachedFilteredCatalog!;
    }
    _cachedCatalogKey = key;
    final base = kIndianCardCatalog.where((entry) {
      if (_selectedNetwork != 'All' && entry.network != _selectedNetwork) {
        return false;
      }
      if (_selectedBank != 'All' && entry.bank != _selectedBank) {
        return false;
      }
      if (_selectedType != 'All' && entry.cardType != _selectedType) {
        return false;
      }
      if (_selectedCategory != 'All' && entry.category != _selectedCategory) {
        return false;
      }
      return true;
    });
    final q = _catalogQuery.trim();
    _cachedFilteredCatalog = q.isEmpty
        ? base.toList()
        : FuzzySearch.filterAndRank<CardCatalogEntry>(
            query: q,
            items: base,
            fieldsOf: (e) => [
              e.name,
              e.bank,
              e.network,
              e.cardType,
              e.category,
              e.summary,
              ...e.keywords,
            ],
          );
    return _cachedFilteredCatalog!;
  }

  bool get _hasActiveCatalogFilters =>
      _selectedNetwork != 'All' ||
      _selectedBank != 'All' ||
      _selectedType != 'All' ||
      _selectedCategory != 'All' ||
      _catalogQuery.trim().isNotEmpty;

  void _resetCatalogFilters() {
    _catalogSearchController.clear();
    setState(() {
      _selectedNetwork = 'All';
      _selectedBank = 'All';
      _selectedType = 'All';
      _selectedCategory = 'All';
      _catalogQuery = '';
    });
  }

  Future<void> _loadSaved() async {
    final cards = await _service.loadSavedCards(accountId: widget.account?.id);
    if (!mounted) return;
    setState(() => _savedCards = cards);
  }

  Future<void> _lookup({String? overrideCard, int? overridePoints}) async {
    final localizations = AppLocalizations.of(context);
    final cardName = (overrideCard ?? _cardController.text).trim();
    final err = CardOffersService.validateCardName(cardName);
    if (err != null) {
      setState(() => _validationError = localizations.cardOffersInvalidCard);
      return;
    }
    final points =
        overridePoints ?? CardOffersService.parsePoints(_pointsController.text);
    setState(() {
      _validationError = null;
      _loading = true;
      if (overrideCard != null) _cardController.text = overrideCard;
      if (overridePoints != null) {
        _pointsController.text = overridePoints > 0 ? '$overridePoints' : '';
      }
    });

    final updatedSaved = await _service.saveCard(
      SavedCardEntry(name: cardName, pointsBalance: points),
      accountId: widget.account?.id,
    );
    final res = await _service.lookupOffers(
      cardName: cardName,
      pointsBalance: points,
      account: widget.account,
    );
    if (!mounted) return;
    setState(() {
      _savedCards = updatedSaved;
      _result = res;
      _loading = false;
    });
  }

  Future<void> _removeSaved(String name) async {
    final updated = await _service.removeCard(
      name,
      accountId: widget.account?.id,
    );
    if (!mounted) return;
    setState(() => _savedCards = updated);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  ({
    String eligibility,
    List<String> steps,
    String tip,
    String? sourceUrl,
    String sourceLabel,
  })
  _cardHowToAvail({required CardOffersResult result, String? focusItem}) {
    final card = result.cardName;
    final lower = (focusItem ?? card).toLowerCase();
    final isPoints =
        lower.contains('point') ||
        lower.contains('redeem') ||
        lower.contains('transfer') ||
        lower.contains('miles') ||
        lower.contains('voucher') ||
        lower.contains('statement');
    final isLounge = lower.contains('lounge') || lower.contains('airport');
    final isFeeWaiver =
        lower.contains('waiver') ||
        lower.contains('annual fee') ||
        lower.contains('milestone');

    String eligibility;
    List<String> steps;
    String tip;

    if (isLounge) {
      eligibility =
          'Active $card in good standing. Many issuers now require meeting a quarterly or monthly minimum retail spend before complimentary lounge access unlocks.';
      steps = [
        'Check your latest card statement or issuer app to confirm quarterly spend threshold is met.',
        'Carry the physical $card (or verified DreamFolks / Priority Pass QR code linked to your card).',
        'Swipe/tap at the participating domestic or international lounge reception — a small refundable auth fee (₹2–₹25) may be charged.',
        'Keep a screenshot of your available complimentary visit quota before travel.',
      ];
      tip = 'Add-on card lounge access and spend thresholds vary by issuer. Always verify the live lounge list before arriving at the airport.';
    } else if (isFeeWaiver) {
      eligibility =
          'Applicable to $card holders tracking annual/quarterly spend milestones toward renewal fee waiver or bonus vouchers.';
      steps = [
        'Open your issuing bank app and check total eligible retail spends since card anniversary.',
        'Note excluded categories (typically rent, wallet loads, EMI fees, government & fuel surcharges).',
        'Complete remaining eligible spends at least 5–7 days before your anniversary/statement cutoff so transactions settle in time.',
        'Claim milestone vouchers from the Rewards/Benefits section or confirm waiver reflects on the renewal statement.',
      ];
      tip = 'Pending/unsettled authorizations do not count until posted. Refunds or reversals can drop you below the milestone threshold.';
    } else if (isPoints) {
      eligibility =
          'Active $card with redeemable reward points${result.pointsBalance > 0 ? ' (currently tracking ${result.pointsBalance} pts)' : ''}.';
      steps = [
        'Log in to your issuing bank\'s official rewards portal (e.g., SmartBuy, Rewards360, Travel Edge, or Amex portal).',
        'Compare per-point value: flights/hotel transfers typically beat statement credit or physical catalogues.',
        'Select your redemption option (partner transfer, travel booking, or voucher) and verify any redemption/convenience fee.',
        'Confirm OTP to redeem and save the confirmation reference until points/credits reflect.',
      ];
      tip = 'Check point expiry dates and monthly transfer/redemption caps before initiating a large transfer.';
    } else {
      eligibility =
          'Active $card cardholder with eligible retail/online transactions. Some offers require minimum cart value or promo code at checkout.';
      steps = [
        'Open the merchant or bank offer page via the official link below and note the promo code & minimum spend.',
        'Ensure your card is eligible (check exclusions like corporate/add-on cards or EMI vs non-EMI).',
        'Select $card at checkout and verify the instant discount or cashback terms appear before paying.',
        'Save the invoice/offer terms until the cashback or reward points post to your statement.',
      ];
      tip = 'Bank offers frequently have per-card monthly caps and end early once quota is exhausted. Double-check on your issuing bank\'s site.';
    }

    final matchedSource = result.sources.isNotEmpty
        ? result.sources.first
        : null;
    return (
      eligibility: eligibility,
      steps: steps,
      tip: tip,
      sourceUrl: matchedSource?.url,
      sourceLabel: matchedSource != null
          ? 'Open Official Link (${matchedSource.title})'
          : 'Search Official Bank Offer Page',
    );
  }

  void _showCardHowToAvailSheet(
    BuildContext context,
    CardOffersResult result, {
    String? focusItem,
  }) {
    final theme = Theme.of(context);
    final accent = widget.palette.accent;
    final localizations = AppLocalizations.of(context);
    final guide = _cardHowToAvail(result: result, focusItem: focusItem);
    final fallbackSearchUrl =
        'https://www.google.com/search?q=${Uri.encodeComponent('${result.cardName} official offers redemption guide')}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LiquidGlassScope.of(context)
          ? null
          : widget.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        builder: (_, scrollController) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  children: [
                    Text(
                      localizations.cardOffersHowToAvail,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.cardName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (focusItem != null && focusItem.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          focusItem.replaceAll('**', ''),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: accent,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      localizations.cardOffersEligibilityTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      guide.eligibility,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      localizations.cardOffersRedemptionSteps,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < guide.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                guide.steps[i],
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.38,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.amber.shade700.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: Colors.amber.shade800,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              guide.tip,
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: FilledButton.icon(
                  key: const ValueKey('card_how_to_avail_open_link_btn'),
                  onPressed: () =>
                      _openUrl(guide.sourceUrl ?? fallbackSearchUrl),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(
                    guide.sourceUrl == null
                        ? localizations.cardOffersSearchOfficialBankPage
                        : localizations.cardOffersOpenOfficialSource(
                            result.sources.first.title,
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final accent = widget.palette.accent;
    return Scaffold(
      appBar: AppBar(title: Text(localizations.cardOffersTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
            children: [
              Text(
                localizations.cardOffersHeading,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                localizations.cardOffersDescription,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: LiquidGlassScope.of(context)
                    ? null
                    : widget.palette.card,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.25),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Autocomplete<String>(
                        optionsBuilder: (value) {
                          final q = value.text.trim();
                          if (q.isEmpty) {
                            return CardOffersService.popularIndianCards;
                          }
                          return FuzzySearch.filterAndRank<CardCatalogEntry>(
                            query: q,
                            items: kIndianCardCatalog,
                            fieldsOf: (c) => [
                              c.name,
                              c.bank,
                              c.network,
                              c.category,
                              ...c.keywords,
                            ],
                          ).map((c) => c.name);
                        },
                        onSelected: (selection) {
                          _cardController.text = selection;
                          setState(() => _validationError = null);
                        },
                        fieldViewBuilder:
                            (ctx, controller, focusNode, onSubmitted) {
                              if (controller.text != _cardController.text &&
                                  _cardController.text.isNotEmpty) {
                                controller.text = _cardController.text;
                              }
                              return TextField(
                                key: const ValueKey('card_offers_card_input'),
                                controller: controller,
                                focusNode: focusNode,
                                onChanged: (v) {
                                  _cardController.text = v;
                                  if (_validationError != null) {
                                    setState(() => _validationError = null);
                                  }
                                },
                                onSubmitted: (_) => _lookup(),
                                decoration: InputDecoration(
                                  labelText: localizations.cardOffersCardLabel,
                                  hintText: localizations.cardOffersCardHint,
                                  prefixIcon: const Icon(
                                    Icons.credit_card_rounded,
                                  ),
                                  errorText: _validationError,
                                  border: const OutlineInputBorder(),
                                ),
                              );
                            },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('card_offers_points_input'),
                        controller: _pointsController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: localizations.cardOffersPointsLabel,
                          hintText: localizations.cardOffersPointsHint,
                          prefixIcon: const Icon(Icons.stars_rounded),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: CardOffersService.popularIndianCards
                            .take(6)
                            .map(
                              (card) => ActionChip(
                                label: Text(
                                  card,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    setState(() => _cardController.text = card),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        key: const ValueKey('card_offers_lookup_btn'),
                        onPressed: _loading ? null : () => _lookup(),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        icon: _loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.travel_explore_rounded),
                        label: Text(
                          _loading
                              ? localizations.cardOffersLookupLoading
                              : localizations.cardOffersLookup,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_savedCards.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  localizations.cardOffersSavedCards,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _savedCards
                      .map(
                        (saved) => InputChip(
                          avatar: const Icon(Icons.credit_card, size: 16),
                          label: Text(
                            saved.pointsBalance > 0
                                ? localizations.cardOffersSavedCardPoints(
                                    saved.name,
                                    saved.pointsBalance,
                                  )
                                : saved.name,
                          ),
                          onPressed: _loading
                              ? null
                              : () => _lookup(
                                  overrideCard: saved.name,
                                  overridePoints: saved.pointsBalance,
                                ),
                          onDeleted: () => _removeSaved(saved.name),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (_result != null) ...[
                const SizedBox(height: 20),
                _buildResultCard(theme, _result!),
              ],
              const SizedBox(height: 22),
              _buildCatalogBrowser(theme),
              const SizedBox(height: 16),
              Text(
                localizations.cardOffersDisclaimer,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCatalogBrowser(ThemeData theme) {
    final accent = widget.palette.accent;
    final filtered = _filteredCatalog;
    final banks = kIndianCardBanks;

    return Card(
      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.credit_score_rounded, color: accent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Browse Cards by Bank, Type & Network',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                if (_hasActiveCatalogFilters)
                  TextButton(
                    key: const ValueKey('card_catalog_clear_filters'),
                    onPressed: _resetCatalogFilters,
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Explore Visa, Mastercard, RuPay, Amex & Diners Club cards across major Indian banks. Tap any card to select it above.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('card_catalog_search_input'),
              controller: _catalogSearchController,
              onChanged: (v) => setState(() => _catalogQuery = v),
              decoration: InputDecoration(
                hintText: 'Search bank, card name, network, or perk…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _catalogQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _catalogSearchController.clear();
                          setState(() => _catalogQuery = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Network filter chips
            Text(
              'Network',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', ...kCardNetworks].map((net) {
                  final selected = _selectedNetwork == net;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('card_net_${net.toLowerCase().replaceAll(' ', '_')}'),
                      label: Text(net),
                      selected: selected,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _selectedNetwork = net),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            // Bank dropdown + Card type chips
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: DropdownButtonFormField<String>(
                    key: const ValueKey('card_bank_dropdown'),
                    initialValue: _selectedBank,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bank / Issuer',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'All',
                        child: Text('All Banks & Issuers'),
                      ),
                      for (final bank in banks)
                        DropdownMenuItem(
                          value: bank,
                          child: Text(bank, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedBank = v);
                    },
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: ['All', ...kCardTypes].map((type) {
                    return ChoiceChip(
                      key: ValueKey('card_type_${type.toLowerCase()}'),
                      label: Text(type == 'All' ? 'Credit & Debit' : type),
                      selected: _selectedType == type,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _selectedType = type),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Category filter chips
            Text(
              'Category',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', ...kCardCategories].map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('card_cat_${cat.toLowerCase().replaceAll(' ', '_')}'),
                      label: Text(cat),
                      selected: _selectedCategory == cat,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${filtered.length} ${filtered.length == 1 ? 'card' : 'cards'} shown',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 34,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      const Text('No cards match your current filters.'),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _resetCatalogFilters,
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final entry = filtered[i];
                  return Material(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() {
                          _cardController.text = entry.name;
                          _validationError = null;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Selected ${entry.name} (${entry.network}). Tap "Lookup Offers" above.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.22,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.name,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 16,
                                  color: accent,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.summary,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _MiniBadge(label: entry.bank, color: accent),
                                _MiniBadge(
                                  label: entry.network,
                                  color: const Color(0xFF1D4ED8),
                                ),
                                _MiniBadge(
                                  label: entry.cardType,
                                  color: const Color(0xFF0E7490),
                                ),
                                _MiniBadge(
                                  label: entry.category,
                                  color: const Color(0xFF7C3AED),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(ThemeData theme, CardOffersResult result) {
    final accent = widget.palette.accent;
    return Card(
      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  result.cardName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                Chip(
                  label: Text(
                    result.isLiveGrounded
                        ? AppLocalizations.of(context).cardOffersWebGrounded
                        : (result.isLiveAi
                              ? AppLocalizations.of(context).cardOffersLiveAi
                              : AppLocalizations.of(context)
                                    .cardOffersOfflineGuide),
                    style: const TextStyle(fontSize: 11),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                OutlinedButton.icon(
                  key: const ValueKey('card_offers_how_to_avail_btn'),
                  onPressed: () => _showCardHowToAvailSheet(context, result),
                  icon: const Icon(Icons.menu_book_rounded, size: 15),
                  label: Text(
                    AppLocalizations.of(context).cardOffersHowToAvail,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._renderSimpleMarkdown(theme, result),
            if (result.sources.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(
                AppLocalizations.of(context).cardOffersSources,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: result.sources
                    .map(
                      (src) => ActionChip(
                        avatar: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: Text(
                          src.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _openUrl(src.url),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _renderSimpleMarkdown(ThemeData theme, CardOffersResult result) {
    final md = result.markdown;
    final widgets = <Widget>[];
    for (final raw in md.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }
      final isHeading = line.startsWith('#');
      final isBullet = line.startsWith('- ') || line.startsWith('* ');
      final clean = line
          .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^[-*]\s+'), '');
      final row = Padding(
        padding: EdgeInsets.only(left: isBullet ? 6 : 0, bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isBullet)
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 7),
                child: Icon(
                  Icons.circle,
                  size: 5,
                  color: widget.palette.accent,
                ),
              ),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: isHeading
                      ? theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        )
                      : theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  children: _boldSpans(clean),
                ),
              ),
            ),
            if (isBullet)
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: widget.palette.accent.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
      );
      if (isBullet) {
        widgets.add(
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () =>
                _showCardHowToAvailSheet(context, result, focusItem: clean),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: row,
            ),
          ),
        );
      } else {
        widgets.add(row);
      }
    }
    return widgets;
  }

  List<InlineSpan> _boldSpans(String text) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*');
    var idx = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > idx) {
        spans.add(TextSpan(text: text.substring(idx, m.start)));
      }
      spans.add(
        TextSpan(
          text: m.group(1),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      );
      idx = m.end;
    }
    if (idx < text.length) spans.add(TextSpan(text: text.substring(idx)));
    return spans;
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.45)! : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
