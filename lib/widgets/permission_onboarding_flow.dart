import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/permission_onboarding_service.dart';

/// Sequential first-run permission flow presenting one clear dialog per
/// permission with rationale, **Allow**, and **Don't ask again**.
class PermissionOnboardingFlow {
  const PermissionOnboardingFlow._();

  static Future<void> runIfNeeded(
    BuildContext context, {
    bool forceAll = false,
  }) async {
    // Never show mobile/native permission dialogs on Web builds.
    if (kIsWeb) return;
    // Avoid blocking automated widget tests with an unrequested modal dialog;
    // Settings → Permissions (forceAll: true) still opens the flow anytime.
    if (!forceAll && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    final service = PermissionOnboardingService.instance;
    service.beginPromptFlow();
    try {
      if (forceAll) {
        await service.resetAll();
      }
      final pending = await service.pendingPrompts();
      if (pending.isEmpty || !context.mounted) return;
      final localizations = AppLocalizations.of(context);

      await service.markInitialRunSeen();
      for (var i = 0; i < pending.length; i++) {
        if (!context.mounted) return;
        final spec = pending[i];
        final title = switch (spec.id) {
          OnboardingPermission.notifications =>
            localizations.permissionNotificationsTitle,
          OnboardingPermission.smsListener => localizations.permissionSmsTitle,
          OnboardingPermission.overlay => localizations.permissionOverlayTitle,
          OnboardingPermission.camera => localizations.permissionCameraTitle,
          OnboardingPermission.location =>
            localizations.permissionLocationTitle,
        };
        final rationale = switch (spec.id) {
          OnboardingPermission.notifications =>
            localizations.permissionNotificationsRationale,
          OnboardingPermission.smsListener =>
            localizations.permissionSmsRationale,
          OnboardingPermission.overlay =>
            localizations.permissionOverlayRationale,
          OnboardingPermission.camera =>
            localizations.permissionCameraRationale,
          OnboardingPermission.location =>
            localizations.permissionLocationRationale,
        };
        final action = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(Icons.security_rounded, color: Color(0xFF064635)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizations.permissionStepProgress(i + 1, pending.length),
                  style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF064635),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(rationale),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('dont_ask'),
                child: Text(localizations.permissionDontAskAgain),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('skip'),
                child: Text(localizations.permissionNotNow),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF064635),
                ),
                onPressed: () => Navigator.of(ctx).pop('allow'),
                child: Text(localizations.permissionAllow),
              ),
            ],
          ),
        );

        if (action == 'allow') {
          await service.requestPermission(spec.id);
        } else if (action == 'dont_ask') {
          await service.setDecision(spec.id, PermissionDecision.dontAskAgain);
        } else {
          await service.setDecision(spec.id, PermissionDecision.denied);
        }
      }
    } finally {
      service.endPromptFlow();
    }
  }
}
