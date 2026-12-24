import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';

/// Subtle, non-blocking live sync status pill shown in the app header.
///
/// Reflects [CloudSyncService.syncState]:
/// - `syncing`: `Syncing…`
/// - `synced`: `Synced`
/// - `offlineQueued`: `Offline — queued`
/// - `error`: `Sync paused`
/// - `idle`: hidden (no visual clutter until sync activates)
class CloudSyncStatusPill extends StatelessWidget {
  const CloudSyncStatusPill({
    super.key,
    required this.syncService,
    this.compact = false,
  });

  final CloudSyncService syncService;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: syncService,
      builder: (context, _) {
        final state = syncService.syncState;
        if (state == CloudSyncState.idle) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final l10n = AppLocalizations.of(context);
        final isDark = theme.brightness == Brightness.dark;

        final (label, icon, color) = switch (state) {
          CloudSyncState.syncing => (
            l10n.syncStatusSyncing,
            Icons.sync_rounded,
            theme.colorScheme.primary,
          ),
          CloudSyncState.synced => (
            l10n.syncStatusSynced,
            Icons.cloud_done_rounded,
            const Color(0xFF10B981),
          ),
          CloudSyncState.offlineQueued => (
            l10n.syncStatusOfflineQueued,
            Icons.cloud_off_rounded,
            const Color(0xFFF59E0B),
          ),
          CloudSyncState.error => (
            l10n.syncStatusPaused,
            Icons.cloud_off_rounded,
            theme.colorScheme.error,
          ),
          CloudSyncState.idle => ('', Icons.cloud_outlined, Colors.transparent),
        };

        final lastStatusMessage =
            syncService.lastStatusMessage?.toLowerCase() ?? '';
        final tooltip = state != CloudSyncState.error
            ? label
            : lastStatusMessage.contains('sign out and sign in')
            ? l10n.syncErrorAuthentication
            : lastStatusMessage.contains('too many requests')
            ? l10n.syncErrorRateLimit
            : l10n.syncErrorGeneric;

        return Tooltip(
          message: tooltip,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.only(right: 4),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 9,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.16 : 0.11),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: color.withValues(alpha: isDark ? 0.35 : 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state == CloudSyncState.syncing)
                  SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.7,
                      color: color,
                    ),
                  )
                else
                  Icon(icon, size: 13, color: color),
                if (!compact) ...[
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                      height: 1.0,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
