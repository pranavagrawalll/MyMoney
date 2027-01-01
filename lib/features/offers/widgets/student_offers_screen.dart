import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/offers/data/student_offers_data.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:url_launcher/url_launcher.dart';

class StudentOffersScreen extends StatefulWidget {
  final ThemePalette palette;

  const StudentOffersScreen({super.key, required this.palette});

  @override
  State<StudentOffersScreen> createState() => _StudentOffersScreenState();
}

class _StudentOffersScreenState extends State<StudentOffersScreen> {
  final _searchController = TextEditingController();
  String _selectedGroup = 'All';
  StudentOfferVerification? _selectedVerification;
  String _query = '';

  List<StudentOfferItem> get _allOffers {
    final remoteRaw = AppRemoteConfig.instance.remoteStudentOffers;
    if (remoteRaw.isEmpty) return kStudentOffers;
    final remoteItems = remoteRaw
        .map((m) => StudentOfferItem.fromJson(m))
        .where((o) => o.name.trim().isNotEmpty)
        .toList();
    if (remoteItems.isEmpty) return kStudentOffers;
    final remoteIds = {for (final r in remoteItems) r.id};
    return [
      ...remoteItems,
      ...kStudentOffers.where((local) => !remoteIds.contains(local.id)),
    ];
  }

  List<StudentOfferItem> get _filteredOffers {
    final q = _query.trim();
    final byFilters = _allOffers.where((item) {
      if (_selectedGroup != 'All' && item.perkGroup != _selectedGroup) {
        return false;
      }
      if (_selectedVerification != null &&
          item.verificationType != _selectedVerification) {
        return false;
      }
      return true;
    });
    if (q.isEmpty) return byFilters.toList();
    return FuzzySearch.filterAndRank<StudentOfferItem>(
      query: q,
      items: byFilters,
      fieldsOf: (item) => [
        item.name,
        item.category,
        item.perkGroup,
        item.benefitSummary,
        item.description,
        item.location,
        if (item.verificationNote != null) item.verificationNote!,
      ],
    );
  }

  String _localizedGroup(String group, AppLocalizations localizations) =>
      switch (group) {
        'Travel & Railways' => localizations.studentOffersGroupTravel,
        'Tech & Developer' => localizations.studentOffersGroupTech,
        'Productivity & Learning' =>
          localizations.studentOffersGroupProductivity,
        'Lifestyle & Shopping' => localizations.studentOffersGroupLifestyle,
        'Food & Entertainment' =>
          localizations.studentOffersGroupFoodEntertainment,
        _ => group,
      };

  String _verificationLabel(
    StudentOfferVerification type,
    AppLocalizations localizations, {
    bool badge = false,
  }) => switch (type) {
    StudentOfferVerification.studentId => localizations.studentOffersVerifyIdCard,
    StudentOfferVerification.collegeEmail =>
      localizations.studentOffersVerifyEmail,
    StudentOfferVerification.both => badge
        ? localizations.studentOffersVerifyBadgeBoth
        : localizations.studentOffersVerifyBoth,
  };

  IconData _verificationIcon(StudentOfferVerification type) => switch (type) {
    StudentOfferVerification.studentId => Icons.badge_outlined,
    StudentOfferVerification.collegeEmail => Icons.alternate_email_rounded,
    StudentOfferVerification.both => Icons.verified_user_outlined,
  };

  Color _verificationColor(StudentOfferVerification type, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return switch (type) {
      StudentOfferVerification.studentId =>
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      StudentOfferVerification.collegeEmail =>
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      StudentOfferVerification.both =>
        isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
    };
  }

  Widget _buildVerificationBadge(
    StudentOfferVerification type,
    AppLocalizations localizations,
    ThemeData theme,
  ) {
    final color = _verificationColor(type, theme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_verificationIcon(type), size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            _verificationLabel(type, localizations, badge: true),
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _localizedOfferCategory(
    String category,
    AppLocalizations localizations,
  ) => switch (category) {
    'AI & Machine Learning' => localizations.studentOffersCategoryAi,
    'Developer Tools' => localizations.studentOffersCategoryDeveloperTools,
    'Design & Creativity' => localizations.studentOffersCategoryDesign,
    'Learning & Education' => localizations.studentOffersCategoryEducation,
    'Media & Entertainment' => localizations.studentOffersCategoryMedia,
    'Productivity' => localizations.studentOffersCategoryProductivity,
    'Science & Research' => localizations.studentOffersCategoryScience,
    'Security & Privacy' => localizations.studentOffersCategorySecurity,
    'Shopping & Lifestyle' => localizations.studentOffersCategoryShopping,
    'Student Memberships' => localizations.studentOffersCategoryMemberships,
    'Travel & Railways' => localizations.studentOffersGroupTravel,
    'Travel & Finance' => localizations.studentOffersCategoryTravel,
    'Food & Entertainment' => localizations.studentOffersGroupFoodEntertainment,
    _ => category,
  };

  String _localizedOfferLocation(
    String location,
    AppLocalizations localizations,
  ) => switch (location) {
    'Global' => localizations.studentOffersGlobal,
    'Limited Countries' => localizations.studentOffersLimitedCountries,
    'Limited Universities' => localizations.studentOffersLimitedUniversities,
    _ => location,
  };

  ({String eligibility, List<String> steps, String tip}) _howToAvail(
    StudentOfferItem offer,
    AppLocalizations localizations,
  ) {
    final nameLower = offer.name.toLowerCase();
    final descLower = '${offer.benefitSummary} ${offer.description}'
        .toLowerCase();
    final isIndia = offer.location.toLowerCase().contains('india');

    String eligibility;
    if (offer.verificationNote != null &&
        offer.verificationNote!.trim().isNotEmpty) {
      eligibility = offer.verificationNote!;
    } else if (offer.isGithubPack) {
      eligibility = localizations.studentOffersEligibilityGithub;
    } else if (nameLower.contains('jio')) {
      eligibility = localizations.studentOffersEligibilityJio;
    } else if (nameLower.contains('internshala')) {
      eligibility = localizations.studentOffersEligibilityInternshala;
    } else if (isIndia) {
      eligibility = localizations.studentOffersEligibilityIndia;
    } else if (descLower.contains('sheerid')) {
      eligibility = localizations.studentOffersEligibilitySheerId;
    } else if (offer.location != 'Global') {
      eligibility = localizations.studentOffersEligibilityLocation(
        _localizedOfferLocation(offer.location, localizations),
      );
    } else {
      eligibility = localizations.studentOffersEligibilityGeneral;
    }

    final steps = offer.howToClaimSteps.isNotEmpty
        ? offer.howToClaimSteps
        : <String>[
            offer.isGithubPack
                ? localizations.studentOffersGithubStep
                : localizations.studentOffersOpenLinkStep(offer.name),
            isIndia && nameLower.contains('jio')
                ? localizations.studentOffersJioStep(offer.name)
                : localizations.studentOffersCreateAccountStep,
            offer.isGithubPack
                ? localizations.studentOffersGithubUnlockStep(
                    offer.name,
                    offer.benefitSummary,
                  )
                : localizations.studentOffersVerifyStep,
            localizations.studentOffersConfirmBenefitStep,
          ];

    String tip;
    if (offer.verificationNote != null &&
        offer.verificationNote!.trim().isNotEmpty) {
      tip = localizations.studentOffersVerifyReminder;
    } else if (descLower.contains('then ') ||
        descLower.contains('/mo') ||
        descLower.contains('month') ||
        descLower.contains('year') ||
        descLower.contains('trial')) {
      tip = localizations.studentOffersRenewalTip;
    } else if (offer.location != 'Global') {
      tip = localizations.studentOffersRegionTip(
        _localizedOfferLocation(offer.location, localizations),
      );
    } else {
      tip = localizations.studentOffersGeneralTip;
    }

    return (eligibility: eligibility, steps: steps, tip: tip);
  }

  void _showHowToAvailSheet(BuildContext context, StudentOfferItem offer) {
    final theme = Theme.of(context);
    final accent = widget.palette.accent;
    final localizations = AppLocalizations.of(context);
    final guide = _howToAvail(offer, localizations);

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
                      localizations.studentOffersHowToAvail,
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
                            _localizedOfferCategory(
                              offer.category,
                              localizations,
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        _buildVerificationBadge(
                          offer.verificationType,
                          localizations,
                          theme,
                        ),
                        Chip(
                          avatar: const Icon(Icons.public_rounded, size: 14),
                          label: Text(
                            _localizedOfferLocation(
                              offer.location,
                              localizations,
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (offer.isGithubPack)
                          Chip(
                            label: Text(
                              localizations.studentOffersGithubPack,
                              style: const TextStyle(fontSize: 11),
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
                      localizations.studentOffersEligibilityTitle,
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
                      localizations.studentOffersStepsTitle,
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
                  label: Text(localizations.studentOffersOfficialLink),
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
    final localizations = AppLocalizations.of(context);
    final accent = widget.palette.accent;
    final groups = ['All', ...kStudentOfferGroups];
    final filtered = _filteredOffers;

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.studentOffersTitle),
        actions: [
          IconButton(
            tooltip: localizations.studentOffersOpenSource,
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
                            localizations.studentOffersHeading,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            localizations.studentOffersResultCount(
                              filtered.length,
                              kStudentOffers.length,
                            ),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localizations.studentOffersSnapshotNotice(
                        studentOffersSnapshotDate,
                      ),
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
                        hintText: localizations.studentOffersSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: localizations.studentOffersClearSearch,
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
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final grp = groups[i];
                    final selected = _selectedGroup == grp;
                    return FilterChip(
                      key: ValueKey('student_offers_group_$grp'),
                      label: Text(
                        grp == 'All'
                            ? localizations.studentOffersAllCategory
                            : _localizedGroup(grp, localizations),
                      ),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedGroup = grp),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: [
                    ChoiceChip(
                      key: const ValueKey('student_offers_verify_all'),
                      label: Text(localizations.studentOffersVerifyAll),
                      selected: _selectedVerification == null,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) =>
                          setState(() => _selectedVerification = null),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      key: const ValueKey('student_offers_verify_id'),
                      avatar: const Icon(Icons.badge_outlined, size: 15),
                      label: Text(localizations.studentOffersVerifyIdCard),
                      selected:
                          _selectedVerification ==
                          StudentOfferVerification.studentId,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(
                        () => _selectedVerification =
                            StudentOfferVerification.studentId,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      key: const ValueKey('student_offers_verify_email'),
                      avatar: const Icon(
                        Icons.alternate_email_rounded,
                        size: 15,
                      ),
                      label: Text(localizations.studentOffersVerifyEmail),
                      selected:
                          _selectedVerification ==
                          StudentOfferVerification.collegeEmail,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(
                        () => _selectedVerification =
                            StudentOfferVerification.collegeEmail,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      key: const ValueKey('student_offers_verify_both'),
                      avatar: const Icon(
                        Icons.verified_user_outlined,
                        size: 15,
                      ),
                      label: Text(localizations.studentOffersVerifyBoth),
                      selected:
                          _selectedVerification ==
                          StudentOfferVerification.both,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(
                        () => _selectedVerification =
                            StudentOfferVerification.both,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          localizations.studentOffersNoMatches(_query),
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
                              color: LiquidGlassScope.of(context)
                                  ? null
                                  : widget.palette.card,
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
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              _localizedOfferCategory(
                                                offer.category,
                                                localizations,
                                              ),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: accent,
                                              ),
                                            ),
                                          ),
                                          _buildVerificationBadge(
                                            offer.verificationType,
                                            localizations,
                                            theme,
                                          ),
                                          if (offer.isGithubPack)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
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
                                              child: Text(
                                                localizations
                                                    .studentOffersGithubPack,
                                                style: const TextStyle(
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
                                            label: Text(
                                              localizations
                                                  .studentOffersHowToAvail,
                                            ),
                                          ),
                                          FilledButton.tonalIcon(
                                            onPressed: () =>
                                                _openUrl(offer.claimUrl),
                                            icon: const Icon(
                                              Icons.open_in_new_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              localizations
                                                  .studentOffersOpenOffer,
                                            ),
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
