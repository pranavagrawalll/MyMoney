import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/services/amount_visibility_service.dart';

/// One-tap Eye Icon Toggle that masks/unmasks monetary amounts globally across
/// Normal View, Launcher View, headers, balances, and transaction lists.
///
/// When [AmountVisibilityService.requireAuthToUnhide] is enabled and an app
/// password or passkey is configured, unhiding prompts verification first.
class HideAmountToggleButton extends StatelessWidget {
  final Color? color;
  final double iconSize;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;
  final AppLockService? appLockService;

  const HideAmountToggleButton({
    super.key,
    this.color,
    this.iconSize = 20,
    this.constraints,
    this.padding,
    this.appLockService,
  });

  Future<bool> _verifyBeforeUnhide(BuildContext context) async {
    final service = AmountVisibilityService.instance;
    if (!service.requireAuthToUnhide) return true;
    final lock = appLockService ?? AppLockService.instance;
    if (!lock.hasAppPassword && !lock.isSupported) return true;

    if (lock.isSupported) {
      final ok = await lock.verifyDevicePasskey(
        reason: 'Verify with Passkey / Biometrics to show hidden amounts',
      );
      if (ok) return true;
    }
    if (!context.mounted) return false;
    if (!lock.hasAppPassword) return false;

    final ctrl = TextEditingController();
    String? error;
    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          key: const ValueKey('hide_amount_unhide_auth_dialog'),
          title: const Text('Verify to Show Amounts'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your App Password to reveal hidden balances and figures.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('hide_amount_unhide_password_field'),
                controller: ctrl,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'App Password',
                  errorText: error,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) async {
                  final ok = await lock.checkAppPassword(ctrl.text);
                  if (ok && ctx.mounted) {
                    Navigator.of(ctx).pop(true);
                  } else {
                    setModalState(() => error = 'Incorrect app password');
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('hide_amount_unhide_verify_btn'),
              onPressed: () async {
                final ok = await lock.checkAppPassword(ctrl.text);
                if (ok && ctx.mounted) {
                  Navigator.of(ctx).pop(true);
                } else {
                  setModalState(() => error = 'Incorrect app password');
                }
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return verified == true;
  }

  @override
  Widget build(BuildContext context) {
    final service = AmountVisibilityService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final hidden = service.isHidden;
        return Tooltip(
          message: hidden ? 'Show amounts' : 'Hide amounts',
          child: IconButton(
            key: const ValueKey('global_hide_amount_toggle'),
            constraints: constraints,
            style: padding != null
                ? IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: padding,
                  )
                : null,
            onPressed: () async {
              if (hidden) {
                final allowed = await _verifyBeforeUnhide(context);
                if (!allowed) return;
              }
              await service.toggle();
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                hidden
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                key: ValueKey(hidden),
                size: iconSize,
                color: color,
              ),
            ),
          ),
        );
      },
    );
  }
}
