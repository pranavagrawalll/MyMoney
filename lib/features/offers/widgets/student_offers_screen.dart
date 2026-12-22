import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class StudentOffersScreen extends StatefulWidget {
  final ThemePalette palette;

  const StudentOffersScreen({super.key, required this.palette});

  @override
  State<StudentOffersScreen> createState() => _StudentOffersScreenState();
}

class _StudentOffersScreenState extends State<StudentOffersScreen> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _query = '';

  List<StudentOfferItem> get _filteredOffers {
    final q = _query.trim().toLowerCase();
    return kStudentOffers.where((item) {
      if (_selectedCategory != 'All' && item.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.benefitSummary.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  ({String eligibility, List<String> steps, String tip}) _howToAvail(
    StudentOfferItem offer,
  ) {
    final nameLower = offer.name.toLowerCase();
    final descLower = '${offer.benefitSummary} ${offer.description}'
        .toLowerCase();
    final isIndia = offer.location.toLowerCase().contains('india');

    String eligibility;
    if (offer.isGithubPack) {
      eligibility =
          'Active student (13+) verified on GitHub Education with a valid school/college email, student ID, or enrollment letter.';
    } else if (nameLower.contains('jio')) {
      eligibility =
          'Eligible Jio 5G subscriber in India on a qualifying prepaid/postpaid plan (check MyJio app for banner eligibility).';
    } else if (nameLower.contains('internshala')) {
      eligibility =
          'Verified Indian college student with an active Internshala account and valid college ID / student email.';
    } else if (isIndia) {
      eligibility =
          'Indian resident or student at an accredited Indian university/college. Keep your college ID or .edu/.ac.in email ready.';
    } else if (descLower.contains('sheerid')) {
      eligibility =
          'Enrolled student verified via SheerID using your college name, email, or enrollment proof.';
    } else if (offer.location != 'Global') {
      eligibility =
          'Eligible students located in ${offer.location} with a valid school/university email or student ID card.';
    } else {
      eligibility =
          'Enrolled student with a valid .edu / institutional email address or accepted student verification (college ID / enrollment letter).';
    }

    final steps = <String>[
      offer.isGithubPack
          ? 'Sign in to GitHub Education and confirm your GitHub Student Developer Pack is active.'
          : 'Tap "Open Official Offer Link" below to visit ${offer.name}\'s student offer page.',
      isIndia && nameLower.contains('jio')
          ? 'Log in with your Jio number in the MyJio app and locate the ${offer.name} benefit banner.'
          : 'Create an account or sign in using your institutional (.edu / college) email address.',
      offer.isGithubPack
          ? 'Authorize your GitHub account on ${offer.name} to automatically unlock: ${offer.benefitSummary}.'
          : 'Complete student verification (email OTP, SheerID, or student ID upload) if prompted.',
      'Confirm the discount or credits appear in your billing/account page before adding any payment method.',
    ];

    String tip;
    if (descLower.contains('then ') ||
        descLower.contains('/mo') ||
        descLower.contains('month') ||
        descLower.contains('year') ||
        descLower.contains('trial')) {
      tip =
          'Check renewal & auto-pay rules: set a calendar reminder before the promo period ends so you are not charged full price automatically.';
    } else if (offer.location != 'Global') {
      tip =
          'This perk is region-restricted (${offer.location}). Availability and pricing can vary if accessed from another country or via VPN.';
    } else {
      tip =
          'Keep a PDF/photo of your student ID handy in case your college domain is not auto-recognized. Offers may change without notice.';
    }

    return (eligibility: eligibility, steps: steps, tip: tip);
  }

  void _showHowToAvailSheet(BuildContext context, StudentOfferItem offer) {
    final theme = Theme.of(context);
    final accent = widget.palette.accent;
    final guide = _howToAvail(offer);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: widget.palette.card,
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
                      'How to Avail',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offer.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Chip(
                          label: Text(
                            offer.category,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          avatar: const Icon(Icons.public_rounded, size: 14),
                          label: Text(
                            offer.location,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (offer.isGithubPack)
                          Chip(
                            label: const Text(
                              'GitHub Pack',
                              style: TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
                          ),
                      ],
                    ),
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
                      child: Row(
                        children: [
                          Icon(
                            Icons.card_giftcard_rounded,
                            color: accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              offer.benefitSummary,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '1. Eligibility Requirements',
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
                      '2. Step-by-Step Redemption',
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
                  key: const ValueKey('how_to_avail_open_link_btn'),
                  onPressed: () => _openUrl(offer.claimUrl),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Open Official Offer Link'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = widget.palette.accent;
    final categories = ['All', ...kStudentOfferCategories];
    final filtered = _filteredOffers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Offers'),
        actions: [
          IconButton(
            tooltip: 'Open studentoffers.co',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => _openUrl(studentOffersSourceUrl),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Curated Student Discounts',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            '${filtered.length} of ${kStudentOffers.length}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Offline snapshot from studentoffers.co ($studentOffersSnapshotDate). Verify eligibility with your .edu / college email.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('student_offers_search'),
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Search GitHub, Notion, AI tools, cloud…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final cat = categories[i];
                    final selected = _selectedCategory == cat;
                    return FilterChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No offers match "$_query".',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final offer = filtered[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              color: widget.palette.card,
                              margin: EdgeInsets.zero,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: theme.colorScheme.outline.withValues(
                                    alpha: 0.24,
                                  ),
                                ),
                              ),
                              child: InkWell(
                                key: ValueKey('student_offer_card_${offer.id}'),
                                onTap: () =>
                                    _showHowToAvailSheet(context, offer),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          offer.name,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(
                                              alpha: 0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            offer.category,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                        if (offer.isGithubPack)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme
                                                  .colorScheme
                                                  .secondaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Text(
                                              'GitHub Pack',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      offer.benefitSummary,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: accent,
                                          ),
                                    ),
                                    if (offer.description !=
                                        offer.benefitSummary) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        offer.description,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              height: 1.35,
                                            ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.public_rounded,
                                          size: 14,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            offer.location,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.end,
                                      children: [
                                        OutlinedButton.icon(
                                          key: ValueKey(
                                            'student_offer_guide_${offer.id}',
                                          ),
                                          onPressed: () =>
                                              _showHowToAvailSheet(
                                                context,
                                                offer,
                                              ),
                                          icon: const Icon(
                                            Icons.menu_book_rounded,
                                            size: 15,
                                          ),
                                          label: const Text('How to Avail'),
                                        ),
                                        FilledButton.tonalIcon(
                                          onPressed: () =>
                                              _openUrl(offer.claimUrl),
                                          icon: const Icon(
                                            Icons.open_in_new_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Open Offer'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
