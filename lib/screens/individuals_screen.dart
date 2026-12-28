import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/models/page_tutorial.dart';
import 'package:mymoney/models/safekeeping_entry.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/repositories/safekeeping_repository.dart';
import 'package:mymoney/screens/lending_screen.dart';
import 'package:mymoney/screens/safekeeping_screen.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';

class _IndividualLedger {
  final String displayName;
  final List<LendingEntry> lendingEntries = [];
  final List<SafekeepingEntry> safekeepingEntries = [];
  final List<({String groupName, double netAmount})> groupBalances = [];

  _IndividualLedger(this.displayName);

  double get lentOpen => lendingEntries
      .where((e) => !e.isSettled && e.direction == LendingDirection.lent)
      .fold<double>(0, (s, e) => s + e.remainingBalance());

  double get borrowedOpen => lendingEntries
      .where((e) => !e.isSettled && e.direction == LendingDirection.borrowed)
      .fold<double>(0, (s, e) => s + e.remainingBalance());

  double get safekeepingGivenOpen => safekeepingEntries
      .where((e) => !e.isReturned && e.direction == SafekeepingDirection.given)
      .fold<double>(0, (s, e) => s + e.finalAmount);

  double get safekeepingTakenOpen => safekeepingEntries
      .where((e) => !e.isReturned && e.direction == SafekeepingDirection.taken)
      .fold<double>(0, (s, e) => s + e.finalAmount);

  double get totalReceivable => lentOpen + safekeepingGivenOpen;
  double get totalPayable => borrowedOpen + safekeepingTakenOpen;
  double get netBalance => totalReceivable - totalPayable;
  int get totalEntryCount => lendingEntries.length + safekeepingEntries.length;
}

class IndividualsScreen extends StatefulWidget {
  final Color accentColor;
  final String currency;
  final bool embedded;
  final List<LendingEntry>? initialLending;
  final List<SafekeepingEntry>? initialSafekeeping;
  final List<HouseholdGroup>? initialHouseholdGroups;
  final VoidCallback? onDataChanged;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenSafekeeping;

  const IndividualsScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.currency = '₹',
    this.embedded = false,
    this.initialLending,
    this.initialSafekeeping,
    this.initialHouseholdGroups,
    this.onDataChanged,
    this.onOpenLending,
    this.onOpenSafekeeping,
  });

  @override
  State<IndividualsScreen> createState() => _IndividualsScreenState();
}

class _IndividualsScreenState extends State<IndividualsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<LendingEntry> _lending = const [];
  List<SafekeepingEntry> _safekeeping = const [];
  List<HouseholdGroup> _groups = const [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialLending != null && widget.initialSafekeeping != null) {
      _lending = widget.initialLending!;
      _safekeeping = widget.initialSafekeeping!;
      _groups = widget.initialHouseholdGroups ?? const [];
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant IndividualsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLending != null && widget.initialSafekeeping != null) {
      _lending = widget.initialLending!;
      _safekeeping = widget.initialSafekeeping!;
      _groups = widget.initialHouseholdGroups ?? _groups;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait<dynamic>([
        LendingRepository().getEntries(),
        SafekeepingRepository().getEntries(),
        HouseholdSyncService.instance.loadGroups(),
      ]);
      if (!mounted) return;
      setState(() {
        _lending = results[0] as List<LendingEntry>;
        _safekeeping = results[1] as List<SafekeepingEntry>;
        _groups = results[2] as List<HouseholdGroup>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<_IndividualLedger> _buildLedgers() {
    final byKey = <String, _IndividualLedger>{};
    _IndividualLedger ensure(String rawName) {
      final trimmed = rawName.trim().isEmpty ? 'Unknown' : rawName.trim();
      final key = trimmed.toLowerCase();
      return byKey.putIfAbsent(key, () => _IndividualLedger(trimmed));
    }

    for (final entry in _lending) {
      ensure(entry.counterparty).lendingEntries.add(entry);
    }
    for (final entry in _safekeeping) {
      ensure(entry.counterparty).safekeepingEntries.add(entry);
    }
    for (final group in _groups) {
      final net = group.memberBalances;
      for (final entry in net.entries) {
        if (entry.value.abs() > 0.01) {
          ensure(entry.key).groupBalances.add((
            groupName: group.name,
            netAmount: entry.value,
          ));
        }
      }
    }

    final q = _query.trim().toLowerCase();
    final list = byKey.values
        .where((item) => q.isEmpty || item.displayName.toLowerCase().contains(q))
        .toList();
    list.sort((a, b) {
      final absCmp = b.netBalance.abs().compareTo(a.netBalance.abs());
      if (absCmp != 0) return absCmp;
      return a.displayName.toLowerCase().compareTo(
        b.displayName.toLowerCase(),
      );
    });
    return list;
  }

  Future<void> _openLending() async {
    if (widget.onOpenLending != null) {
      widget.onOpenLending!();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LendingScreen(
          accentColor: widget.accentColor,
          onChanged: () {
            widget.onDataChanged?.call();
            _load();
          },
        ),
      ),
    );
    await _load();
    widget.onDataChanged?.call();
  }

  Future<void> _openSafekeeping() async {
    if (widget.onOpenSafekeeping != null) {
      widget.onOpenSafekeeping!();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SafekeepingScreen(
          onChanged: () {
            widget.onDataChanged?.call();
            _load();
          },
        ),
      ),
    );
    await _load();
    widget.onDataChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final green = isDark ? const Color(0xFF4CD995) : const Color(0xFF159B70);
    final red = isDark ? const Color(0xFFFF7A6B) : const Color(0xFFE16D55);

    final ledgers = _buildLedgers();
    final totalReceive = ledgers.fold<double>(
      0,
      (s, e) => s + e.totalReceivable,
    );
    final totalPay = ledgers.fold<double>(0, (s, e) => s + e.totalPayable);
    final netAll = totalReceive - totalPay;

    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                TutorialAnchor(
                  id: 'individuals.search',
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      hintText: l10n.individualsSearchHint,
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close, size: 18),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TutorialAnchor(
                  id: 'individuals.summary',
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SummaryChipCard(
                        label: l10n.toReceiveLabel,
                        amount: totalReceive,
                        currency: widget.currency,
                        color: green,
                      ),
                      _SummaryChipCard(
                        label: l10n.toPayLabel,
                        amount: totalPay,
                        currency: widget.currency,
                        color: red,
                      ),
                      _SummaryChipCard(
                        label: l10n.netPositionLabel,
                        amount: netAll,
                        currency: widget.currency,
                        color: netAll >= 0 ? green : red,
                        showPositiveSign: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    LiquidGlassPillSurface(
                      selected: true,
                      tintColor: theme.colorScheme.surface,
                      accentColor: widget.accentColor,
                      child: FilledButton.tonalIcon(
                        onPressed: _openLending,
                        style: LiquidGlassScope.of(context)
                            ? FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: isDark
                                    ? Colors.white
                                    : widget.accentColor,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: const StadiumBorder(),
                              )
                            : null,
                        icon: const Icon(Icons.handshake_outlined, size: 17),
                        label: Text(l10n.lendingTitle),
                      ),
                    ),
                    LiquidGlassPillSurface(
                      tintColor: theme.colorScheme.surface,
                      accentColor: widget.accentColor,
                      child: OutlinedButton.icon(
                        onPressed: _openSafekeeping,
                        style: LiquidGlassScope.of(context)
                            ? OutlinedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: isDark
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                side: BorderSide.none,
                                shape: const StadiumBorder(),
                              )
                            : null,
                        icon: const Icon(Icons.lock_outline_rounded, size: 17),
                        label: Text(l10n.safeKeepingTitle),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (ledgers.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.people_outline_rounded,
                            size: 40,
                            color: widget.accentColor,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.individualsEmptyTitle,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.individualsEmptySubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final person in ledgers)
                    _buildPersonCard(context, person, green, red),
              ],
            ),
          );

    if (widget.embedded) return body;
    final palette = ThemePalette(
      accent: widget.accentColor,
      background: theme.scaffoldBackgroundColor,
      card: theme.colorScheme.surface,
      chart: theme.colorScheme.secondary,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.individualsTitle)),
      body: SafeArea(
        child: Stack(
          children: [
            body,
            Positioned.fill(
              child: PageTutorialOverlay(
                pageKey: PageTutorials.individualsKey,
                palette: palette,
                onChanged: () => CloudSyncService.instance.notifyLocalChange(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonCard(
    BuildContext context,
    _IndividualLedger person,
    Color green,
    Color red,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final net = person.netBalance;
    final netColor = net.abs() < 0.01
        ? theme.colorScheme.onSurfaceVariant
        : (net > 0 ? green : red);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        leading: CircleAvatar(
          backgroundColor: widget.accentColor.withValues(alpha: 0.14),
          child: Text(
            person.displayName[0].toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: widget.accentColor,
            ),
          ),
        ),
        title: Text(
          person.displayName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          l10n.individualsEntrySummary(
            person.lendingEntries.length,
            person.safekeepingEntries.length,
          ),
          style: theme.textTheme.bodySmall,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              CurrencyFormatter.format(
                net,
                currency: widget.currency,
                showPositiveSign: true,
              ),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: netColor,
                fontSize: 14.5,
              ),
            ),
            Text(
              net.abs() < 0.01
                  ? l10n.settledLabel
                  : (net > 0 ? l10n.toReceiveLabel : l10n.toPayLabel),
              style: theme.textTheme.labelSmall?.copyWith(color: netColor),
            ),
          ],
        ),
        children: [
          for (final l in person.lendingEntries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                l.direction == LendingDirection.lent
                    ? Icons.call_made_rounded
                    : Icons.call_received_rounded,
                size: 18,
                color: l.direction == LendingDirection.lent ? green : red,
              ),
              title: Text(
                '${l.direction == LendingDirection.lent ? l10n.lentShort : l10n.borrowedShort} • ${CurrencyFormatter.format(l.remainingBalance(), currency: widget.currency)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${l10n.principalAmountShort}: ${CurrencyFormatter.format(l.principalAmount, currency: widget.currency)} · '
                '${l10n.interestRateShort}: ${l.interestType == LendingInterestType.none || l.interestRate <= 0 ? '0%' : '${l.interestRate}%'} · '
                '${l10n.finalAmountShort}: ${CurrencyFormatter.format(l.totalPayable(), currency: widget.currency)}',
                style: theme.textTheme.bodySmall,
              ),
              trailing: TextButton(
                onPressed: _openLending,
                child: Text(l10n.manageLabel),
              ),
            ),
          for (final s in person.safekeepingEntries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: s.direction == SafekeepingDirection.given ? green : red,
              ),
              title: Text(
                '${s.direction == SafekeepingDirection.given ? l10n.safeKeepingGiven : l10n.safeKeepingTaken} • ${CurrencyFormatter.format(s.finalAmount, currency: widget.currency)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${l10n.principalAmountShort}: ${CurrencyFormatter.format(s.principalAmount, currency: widget.currency)} · '
                '${l10n.interestRateShort}: 0% · '
                '${s.isReturned ? l10n.safeKeepingReturned : l10n.safeKeepingOpen}',
                style: theme.textTheme.bodySmall,
              ),
              trailing: TextButton(
                onPressed: _openSafekeeping,
                child: Text(l10n.manageLabel),
              ),
            ),
          for (final gb in person.groupBalances)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.groups_outlined, size: 18),
              title: Text(gb.groupName),
              trailing: Text(
                CurrencyFormatter.format(
                  gb.netAmount,
                  currency: widget.currency,
                  showPositiveSign: true,
                ),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: gb.netAmount >= 0 ? green : red,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryChipCard extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final Color color;
  final bool showPositiveSign;

  const _SummaryChipCard({
    required this.label,
    required this.amount,
    required this.currency,
    required this.color,
    this.showPositiveSign = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 145),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            CurrencyFormatter.format(
              amount,
              currency: currency,
              showPositiveSign: showPositiveSign,
            ),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
