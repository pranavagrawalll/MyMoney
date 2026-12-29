import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/features/news/services/finance_news_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const List<String> financeNewsCategories = [
  'All',
  'Scam Alerts',
  'Cyber Crime',
  'Finance',
  'RBI & Policy',
];

class FinanceNewsScreen extends StatefulWidget {
  final FinanceNewsService? service;
  final List<FinanceNewsItem>? initialItems;
  final VoidCallback? onBack;

  const FinanceNewsScreen({
    super.key,
    this.service,
    this.initialItems,
    this.onBack,
  });

  @override
  State<FinanceNewsScreen> createState() => _FinanceNewsScreenState();
}

class _FinanceNewsScreenState extends State<FinanceNewsScreen> {
  static const String _cacheKey = 'mymoney_finance_news_cache_v1';
  final FinanceNewsPreferences _preferences = FinanceNewsPreferences.instance;
  late final FinanceNewsService _service =
      widget.service ?? FinanceNewsService();
  late final bool _ownsService = widget.service == null;
  List<FinanceNewsItem> _items = [];
  String _selectedCategory = 'All';
  DateTime? _lastFetched;
  bool _loading = true;
  bool _refreshing = false;
  String? _message;

  String? get _accountId => AccountStorageService.instance.activeAccountId;

  @override
  void initState() {
    super.initState();
    if (widget.initialItems != null) {
      _items = FinanceNewsItem.deduplicateAndRank(widget.initialItems!);
    }
    _preferences.addListener(_onPreferenceChanged);
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _preferences.removeListener(_onPreferenceChanged);
    if (_ownsService) _service.close();
    super.dispose();
  }

  void _onPreferenceChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _initialize() async {
    await _preferences.load(accountId: _accountId);
    if (widget.initialItems == null) {
      await _loadCache();
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (_preferences.enabled && widget.initialItems == null) {
      await _refresh();
    }
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(
        AccountStorageService.instance.scopedPrefKey(
          _cacheKey,
          accountId: _accountId,
        ),
      );
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
        return;
      }
      final items = <FinanceNewsItem>[];
      for (final row
          in (decoded['items'] as List).whereType<Map<String, dynamic>>()) {
        try {
          items.add(FinanceNewsItem.fromMap(row));
        } on FormatException {
          continue;
        }
      }
      if (!mounted) return;
      setState(() {
        _items = FinanceNewsItem.deduplicateAndRank(items);
        _lastFetched = DateTime.tryParse(decoded['fetchedAt']?.toString() ?? '')
            ?.toLocal();
      });
    } catch (_) {
      // A damaged local news cache is safe to ignore; a fresh feed can replace it.
    }
  }

  Future<void> _saveCache(
    List<FinanceNewsItem> items,
    DateTime fetchedAt,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AccountStorageService.instance.scopedPrefKey(
        _cacheKey,
        accountId: _accountId,
      ),
      jsonEncode({
        'fetchedAt': fetchedAt.toUtc().toIso8601String(),
        'items': items.map((item) => item.toMap()).toList(),
      }),
    );
  }

  Future<void> _refresh() async {
    if (_refreshing || !_preferences.enabled) return;
    setState(() {
      _refreshing = true;
      _message = null;
    });
    try {
      final items = await _service.fetchLatest();
      if (!_preferences.enabled || !mounted) return;
      if (items.isEmpty) {
        throw const FinanceNewsException('No recent stories were returned.');
      }
      final fetchedAt = DateTime.now();
      await _saveCache(items, fetchedAt);
      if (!mounted) return;
      setState(() {
        _items = items;
        _lastFetched = fetchedAt;
        _message = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = _items.isEmpty
            ? AppLocalizations.of(context).newsUnavailable
            : AppLocalizations.of(context).newsRefreshShowingSaved;
      });
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _toggleFeed(bool enabled) async {
    await _preferences.setEnabled(enabled, accountId: _accountId);
    if (enabled) await _refresh();
  }

  Future<void> _openArticle(FinanceNewsItem item) async {
    if (item.url.scheme != 'https') return;
    try {
      await launchUrl(item.url, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).newsCouldNotOpenArticle),
        ),
      );
    }
  }

  String _relativeTime(DateTime value) {
    final l10n = AppLocalizations.of(context);
    final difference = DateTime.now().difference(value);
    if (difference.isNegative || difference.inMinutes < 1) {
      return l10n.newsJustNow;
    }
    if (difference.inHours < 1) {
      return l10n.newsMinutesAgo(difference.inMinutes);
    }
    if (difference.inDays < 1) {
      return l10n.newsHoursAgo(difference.inHours);
    }
    if (difference.inDays < 30) {
      return l10n.newsDaysAgo(difference.inDays);
    }
    return l10n.newsMonthsAgo((difference.inDays / 30).floor());
  }

  String _categoryLabel(String category, AppLocalizations l10n) =>
      switch (category) {
        'All' => l10n.newsCategoryAll,
        'Scam Alerts' => l10n.newsCategoryScamAlerts,
        'Cyber Crime' => l10n.newsCategoryCyberCrime,
        'RBI & Policy' => l10n.newsCategoryRbiPolicy,
        _ => l10n.newsCategoryFinance,
      };

  String _badgeLabel(String category, AppLocalizations l10n) =>
      switch (category) {
        'Scam Alerts' => l10n.newsBadgeScamAlert,
        'Cyber Crime' => l10n.newsBadgeCyber,
        'RBI & Policy' => l10n.newsCategoryRbiPolicy,
        _ => l10n.newsCategoryFinance,
      };

  Color _categoryColor(String category, ThemeData theme) {
    switch (category) {
      case 'Scam Alerts':
        return const Color(0xFFB91C1C);
      case 'Cyber Crime':
        return const Color(0xFF475569);
      case 'RBI & Policy':
        return const Color(0xFF0F766E);
      default:
        return theme.colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final filteredItems = _selectedCategory == 'All'
        ? _items
        : _items.where((item) => item.category == _selectedCategory).toList();

    final canGoBack = Navigator.of(context).canPop() || widget.onBack != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canGoBack
            ? IconButton(
                key: const ValueKey('news_back_button'),
                tooltip: l10n.newsBackTooltip,
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).maybePop();
                  } else {
                    widget.onBack?.call();
                  }
                },
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        title: Text(
          l10n.financeNewsTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.primary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _refreshing
                ? l10n.newsRefreshingTooltip
                : l10n.newsRefreshTooltip,
            onPressed: !_preferences.enabled || _refreshing ? null : _refresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Material(
        color: Colors.transparent,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
          children: [
            Card(
              elevation: 0,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text(
                  l10n.financeNewsFeedLabel,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  _preferences.enabled
                      ? l10n.newsFeedEnabledDescription
                      : l10n.newsFeedDisabledDescription,
                ),
                value: _preferences.enabled,
                onChanged: _toggleFeed,
              ),
            ),
            if (!_preferences.enabled) ...[
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.newspaper_rounded,
                        size: 36,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.newsFeedTurnedOff,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.newsFeedTurnedOffDescription,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _toggleFeed(true),
                        icon: const Icon(Icons.visibility_outlined),
                        label: Text(l10n.newsTurnOnFeed),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              if (_lastFetched != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                  child: Text(
                    '${l10n.newsUpdatedAt(_relativeTime(_lastFetched!))}${_message == null ? '' : ' · ${_message!}'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _message == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.error,
                    ),
                  ),
                )
              else if (_message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                  child: Text(
                    _message!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: financeNewsCategories
                      .map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(_categoryLabel(category, l10n)),
                            selected: _selectedCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              if (_loading && _items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredItems.isEmpty)
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _items.isEmpty && _refreshing
                          ? l10n.newsLoadingHeadlines
                          : _items.isEmpty
                          ? l10n.newsNoSavedHeadlines
                          : l10n.newsNoCategoryHeadlines,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...filteredItems.map((item) => _newsCard(item, theme)),
              const SizedBox(height: 12),
              Text(
                l10n.newsDisclaimer,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _newsCard(FinanceNewsItem item, ThemeData theme) {
    final accent = _categoryColor(item.category, theme);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openArticle(item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _badgeLabel(item.category, AppLocalizations.of(context)),
                      style: TextStyle(
                        color: accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${item.source} · ${_relativeTime(item.publishedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.summary.isEmpty
                    ? 'Tap to read the full story.'
                    : item.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
