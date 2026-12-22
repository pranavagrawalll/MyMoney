import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/offers/services/card_offers_service.dart';
import 'package:mymoney/theme/app_theme.dart';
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
  late final CardOffersService _service;
  List<SavedCardEntry> _savedCards = const [];
  CardOffersResult? _result;
  String? _validationError;
  bool _loading = false;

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
    if (widget.service == null) {
      _service.close();
    }
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final cards = await _service.loadSavedCards(accountId: widget.account?.id);
    if (!mounted) return;
    setState(() => _savedCards = cards);
  }

  Future<void> _lookup({String? overrideCard, int? overridePoints}) async {
    final cardName = (overrideCard ?? _cardController.text).trim();
    final err = CardOffersService.validateCardName(cardName);
    if (err != null) {
      setState(() => _validationError = err);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = widget.palette.accent;
    return Scaffold(
      appBar: AppBar(title: const Text('Card Offers & Points')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
            children: [
              Text(
                'Card Offers & Points Optimizer',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Check discounts, lounge access rules, fee waivers, and the best redemption paths for your reward points.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: widget.palette.card,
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
                          final q = value.text.trim().toLowerCase();
                          if (q.isEmpty) {
                            return CardOffersService.popularIndianCards;
                          }
                          return CardOffersService.popularIndianCards.where(
                            (c) => c.toLowerCase().contains(q),
                          );
                        },
                        onSelected: (selection) {
                          _cardController.text = selection;
                          setState(() => _validationError = null);
                        },
                        fieldViewBuilder: (
                          ctx,
                          controller,
                          focusNode,
                          onSubmitted,
                        ) {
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
                              labelText: 'Which card do you have?',
                              hintText: 'e.g., HDFC Regalia Gold, SBI Cashback',
                              prefixIcon: const Icon(Icons.credit_card_rounded),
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
                        decoration: const InputDecoration(
                          labelText: 'Current reward points (optional)',
                          hintText: 'e.g., 12500',
                          prefixIcon: Icon(Icons.stars_rounded),
                          border: OutlineInputBorder(),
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
                              ? 'Checking live benefits…'
                              : 'Find Offers & Best Redemption',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_savedCards.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'Your Saved Cards',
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
                                ? '${saved.name} • ${saved.pointsBalance} pts'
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
              const SizedBox(height: 16),
              Text(
                'Offers and redemption policies can change — verify with your issuing bank before transacting.',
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

  Widget _buildResultCard(ThemeData theme, CardOffersResult result) {
    final accent = widget.palette.accent;
    return Card(
      color: widget.palette.card,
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
                        ? 'Web-grounded'
                        : (result.isLiveAi ? 'Live AI' : 'Offline Guide'),
                    style: const TextStyle(fontSize: 11),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._renderSimpleMarkdown(theme, result.markdown),
            if (result.sources.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(
                'Sources',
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

  List<Widget> _renderSimpleMarkdown(ThemeData theme, String md) {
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
      widgets.add(
        Padding(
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
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  List<InlineSpan> _boldSpans(String text) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*');
    var idx = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > idx) spans.add(TextSpan(text: text.substring(idx, m.start)));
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
