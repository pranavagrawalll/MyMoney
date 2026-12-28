import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/app_update_service.dart';
import 'package:mymoney/theme/app_theme.dart';

/// Displays the 3-option GitHub release update dialog:
/// 1. **Update Now** — opens the GitHub Releases page.
/// 2. **Later** — dismisses the prompt temporarily for the current session.
/// 3. **Don't Show Again** — persists suppression for this release tag.
Future<void> showAppUpdateDialog({
  required BuildContext context,
  required AppUpdateInfo update,
  AppUpdateService? service,
  UpdateUrlLauncher? urlLauncher,
}) {
  final updateService = service ?? AppUpdateService.instance;
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext);
      final theme = Theme.of(dialogContext);
      final accent = theme.colorScheme.primary;
      return AlertDialog(
        key: const ValueKey('app_update_dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.system_update_rounded, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.updateAvailableTitle,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.updateAvailableMessage(
                update.latestVersion,
                update.currentVersion,
              ),
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            if (update.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 140),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.18)),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    update.releaseNotes,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                ),
              ),
            ],
          ],
        ),
        actionsAlignment: MainAxisAlignment.end,
        actionsOverflowDirection: VerticalDirection.down,
        actions: [
          TextButton(
            key: const ValueKey('update_dialog_dont_show_btn'),
            onPressed: () async {
              await updateService.dontShowAgain(update.tagName);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.updateDontShowAgain),
          ),
          TextButton(
            key: const ValueKey('update_dialog_later_btn'),
            onPressed: () {
              updateService.dismissTemporarily();
              Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.updateLater),
          ),
          FilledButton.icon(
            key: const ValueKey('update_dialog_now_btn'),
            onPressed: () async {
              await updateService.openReleasesPage(
                url: update.releaseUrl,
                launcher: urlLauncher,
              );
              updateService.dismissTemporarily();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 17),
            label: Text(l10n.updateNow),
          ),
        ],
      );
    },
  );
}

/// Compact top notification banner shown when a newer GitHub release is
/// available and has not been dismissed or suppressed.
class AppUpdateBanner extends StatelessWidget {
  final ThemePalette palette;
  final AppUpdateService? service;
  final UpdateUrlLauncher? urlLauncher;

  const AppUpdateBanner({
    super.key,
    required this.palette,
    this.service,
    this.urlLauncher,
  });

  @override
  Widget build(BuildContext context) {
    final updateService = service ?? AppUpdateService.instance;
    return ListenableBuilder(
      listenable: updateService,
      builder: (context, _) {
        final update = updateService.availableUpdate;
        if (update == null || !updateService.shouldShowPrompt) {
          return const SizedBox.shrink();
        }
        final l10n = AppLocalizations.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: LiquidGlassSurface(
            tintColor: palette.card,
            accentColor: palette.accent,
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              key: const ValueKey('app_update_banner'),
              children: [
                Icon(
                  Icons.system_update_rounded,
                  color: palette.accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.updateAvailableTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: palette.accent,
                        ),
                      ),
                      Text(
                        l10n.updateBannerSubtitle(update.latestVersion),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const ValueKey('update_banner_later_btn'),
                  onPressed: updateService.dismissTemporarily,
                  child: Text(l10n.updateLater),
                ),
                FilledButton(
                  key: const ValueKey('update_banner_view_btn'),
                  onPressed: () => showAppUpdateDialog(
                    context: context,
                    update: update,
                    service: updateService,
                    urlLauncher: urlLauncher,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: Text(l10n.updateNow),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
