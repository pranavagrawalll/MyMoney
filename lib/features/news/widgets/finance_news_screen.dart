import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/news/models/finance_news_item.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/features/news/services/finance_news_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const List<String> financeNewsCategories = [
  'All',
  'Markets',
  'Rapid Moves',
  'Scam & Fraud Alerts',
  'RBI / Policy',
];

class FinanceNewsScreen extends StatefulWidget {
  const FinanceNewsScreen({super.key});

  @override
  State<FinanceNewsScreen> createState() => _FinanceNewsScreenState();
}

class _FinanceNewsScreenState extends State<FinanceNewsScreen> {
  static const String _cacheKey = 'mymoney_finance_news_cache_v1';
  final FinanceNewsPreferences _preferences = FinanceNewsPreferences.instance;
  final FinanceNewsService _service = FinanceNewsService();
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
    _preferences.addListener(_onPreferenceChanged);
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _preferences.removeListener(_onPreferenceChanged);
    _service.close();
    super.dispose();
  }

  void _onPreferenceChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _initialize() async {
    await _preferences.load(accountId: _accountId);
    await _loadCache();
    if (!mounted) return;
    setState(() => _loading = false);
    if (_preferences.enabled) await _refresh();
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
        _items = items;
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
            ? 'News is temporarily unavailable. Check your connection and try again.'
            : 'Could not refresh. Showing the last saved headlines.';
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
        const SnackBar(content: Text('Could not open this article.')),
      );
    }
  }

  String _exactDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')} ${_month(value.month)} ${value.year} · ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  String _month(int month) => const [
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
  ][month - 1];

  String _relativeTime(DateTime value) {
    final difference = DateTime.now().difference(value);
    if (difference.isNegative) return 'just now';
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 30) return '${difference.inDays}d ago';
    return '${(difference.inDays / 30).floor()}mo ago';
  }

  Color _categoryColor(String category, ThemeData theme) {
    if (category == 'Scam & Fraud Alerts') return const Color(0xFFB91C1C);
    if (category == 'Rapid Moves') return const Color(0xFFB45309);
    return theme.colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filteredItems = _selectedCategory == 'All'
        ? _items
        : _items.where((item) => item.category == _selectedCategory).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
      children: [
        Row(
          children: [
            if (Navigator.of(context).canPop())
              IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
              ),
            Expanded(
              child: Text(
                'Finance News',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            IconButton(
              tooltip: _refreshing ? 'Refreshing news' : 'Refresh news',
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
        Card(
          elevation: 0,
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text(
              'Finance News Feed',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _preferences.enabled
                  ? 'Latest Indian markets, policy and safety updates'
                  : 'Off · no news is fetched in the background',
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
                  const Text(
                    'Finance News is turned off',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Turn it on whenever you want a concise Indian finance news feed.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _toggleFeed(true),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Turn on Finance News'),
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
                'Updated ${_relativeTime(_lastFetched!)}${_message == null ? '' : ' · ${_message!}'}',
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
                        label: Text(category),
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
                      ? 'Loading the latest headlines…'
                      : _items.isEmpty
                      ? 'No saved headlines yet. Refresh when you are online.'
                      : 'No headlines in this category yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...filteredItems.map((item) => _newsCard(item, theme)),
          const SizedBox(height: 12),
          Text(
            'News links open the publisher’s site. Headlines are informational and not investment advice.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _newsCard(FinanceNewsItem item, ThemeData theme) {
    final accent = _categoryColor(item.category, theme);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.category,
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  item.source,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              item.headline,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              item.summary.isEmpty
                  ? 'Summary not available from the publisher.'
                  : item.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_exactDate(item.publishedAt)} · ${_relativeTime(item.publishedAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openArticle(item),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Read'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
