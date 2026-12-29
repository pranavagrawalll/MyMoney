import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  static const version = 'Version 2.0 · Effective 29 December 2026';

  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final sections = <(IconData, String, String)>[
      (Icons.info_outline_rounded, l10n.termsSection1Title, l10n.termsSection1Body),
      (Icons.warning_amber_rounded, l10n.termsSection2Title, l10n.termsSection2Body),
      (Icons.show_chart_rounded, l10n.termsSection3Title, l10n.termsSection3Body),
      (Icons.document_scanner_outlined, l10n.termsSection4Title, l10n.termsSection4Body),
      (Icons.account_balance_outlined, l10n.termsSection5Title, l10n.termsSection5Body),
      (Icons.storage_rounded, l10n.termsSection6Title, l10n.termsSection6Body),
      (Icons.security_rounded, l10n.termsSection7Title, l10n.termsSection7Body),
      (Icons.rule_rounded, l10n.termsSection8Title, l10n.termsSection8Body),
      (Icons.copyright_rounded, l10n.termsSection9Title, l10n.termsSection9Body),
      (Icons.shield_outlined, l10n.termsSection10Title, l10n.termsSection10Body),
      (Icons.gpp_maybe_outlined, l10n.termsSection11Title, l10n.termsSection11Body),
      (Icons.gavel_rounded, l10n.termsSection12Title, l10n.termsSection12Body),
    ];

    final sectionKeys = List.generate(sections.length, (_) => GlobalKey());

    return Scaffold(
      appBar: AppBar(title: Text(l10n.termsScreenTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
            children: [
              // Branded header summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      MyMoneyLogo.brandEmerald,
                      MyMoneyLogo.brandEmeraldDark,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const MyMoneyLogo(
                          size: 36,
                          borderRadiusRatio: 0.26,
                          showBorderOnDark: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.termsScreenTitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.termsVersion,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.termsIntro,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick table of contents chips
              Text(
                l10n.termsQuickJumpLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < sections.length; i++)
                    ActionChip(
                      avatar: Icon(sections[i].$1, size: 15),
                      label: Text(
                        '${i + 1}. ${sections[i].$2.replaceFirst(RegExp(r'^\d+\.\s*'), '')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: () {
                        final ctx = sectionKeys[i].currentContext;
                        if (ctx != null) {
                          Scrollable.ensureVisible(
                            ctx,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Structured legal clauses
              for (var i = 0; i < sections.length; i++) ...[
                Container(
                  key: sectionKeys[i],
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: MyMoneyLogo.brandEmerald.withValues(
                                alpha: theme.brightness == Brightness.dark
                                    ? 0.45
                                    : 0.1,
                              ),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              sections[i].$1,
                              size: 16,
                              color: MyMoneyLogo.titleColorFor(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              sections[i].$2,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        sections[i].$3,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.55,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 6),
              // Footer reminder
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n.termsAcceptanceFooter,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
