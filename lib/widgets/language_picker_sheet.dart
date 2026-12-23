import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/locale_service.dart';

class LanguagePickerSheet extends StatelessWidget {
  const LanguagePickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (_) => const LanguagePickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = LocaleService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final current = service.locale.languageCode;
        final l10n = Localizations.of<AppLocalizations>(
          context,
          AppLocalizations,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n?.chooseLanguage ?? 'Choose Language',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF064635),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n?.languageAppliesImmediately ??
                    'Changes apply immediately across the app.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              for (final opt in LocaleService.supportedOptions)
                ListTile(
                  leading: Icon(
                    opt.locale.languageCode == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: opt.locale.languageCode == current
                        ? const Color(0xFF064635)
                        : null,
                  ),
                  title: Text(
                    opt.nativeName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(opt.englishName),
                  onTap: () async {
                    await service.setLocale(opt.locale);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
