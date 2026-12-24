import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  static const version = 'Version 1.0 · Effective 21 December 2026';

  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final sections = <(String, String)>[
      (localizations.termsSection1Title, localizations.termsSection1Body),
      (localizations.termsSection2Title, localizations.termsSection2Body),
      (localizations.termsSection3Title, localizations.termsSection3Body),
      (localizations.termsSection4Title, localizations.termsSection4Body),
      (localizations.termsSection5Title, localizations.termsSection5Body),
      (localizations.termsSection6Title, localizations.termsSection6Body),
      (localizations.termsSection7Title, localizations.termsSection7Body),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(localizations.termsScreenTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                localizations.termsVersion,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Text(localizations.termsIntro, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),
              for (final section in sections) ...[
                Text(
                  section.$1,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.$2,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 18),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(localizations.termsLegalReviewNotice),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
