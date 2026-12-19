import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/widgets/app_animations.dart';

/// Opens the required 2-option modal for adding another account:
/// 1. Add existing account (Login)
/// 2. Create a new account (Sign Up + OTP)
Future<bool> showAddAnotherAccountChooser({
  required BuildContext context,
  required AuthService authService,
  OtpDeliveryGateway? otpGateway,
}) async {
  final choice = await showModalBottomSheet<AuthInitialMode>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add another account',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Switch between separate My Money vaults without losing your current session or data.',
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                key: const ValueKey('add_existing_account_option'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.35),
                  ),
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF064E3B).withValues(alpha: 0.14),
                  child: const Icon(
                    Icons.login_rounded,
                    color: Color(0xFF047857),
                  ),
                ),
                title: const Text(
                  'Add existing account',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Sign in to another profile and keep this session active',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(sheetCtx).pop(AuthInitialMode.login),
              ),
              const SizedBox(height: 10),
              ListTile(
                key: const ValueKey('create_new_account_option'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.35),
                  ),
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: Color(0xFFA87F24),
                  ),
                ),
                title: const Text(
                  'Create a new account',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Set up a fresh profile with isolated vault & OTP verification',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    Navigator.of(sheetCtx).pop(AuthInitialMode.register),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (choice == null || !context.mounted) return false;

  final added = await Navigator.of(context).push<bool>(
    AnimatedScreenRoute(
      builder: (_) => WelcomeAuthScreen(
        authService: authService,
        initialMode: choice,
        isAddingAccountModal: true,
        otpGateway: otpGateway,
      ),
    ),
  );
  return added == true;
}

/// Logs out cleanly while preserving the user's isolated account folder and
/// giving the option to switch directly if another signed-in session exists.
Future<bool> confirmAndLogOut({
  required BuildContext context,
  required AuthService authService,
}) async {
  final current = authService.currentAccount;
  if (current == null) return false;
  final otherSignedIn = authService.signedInAccounts
      .where((a) => a.id != current.id)
      .toList();

  final action = await showDialog<String>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text('Log out of @${current.username}?'),
      content: const Text(
        'Your financial records, investments, balances, and custom theme will '
        'stay safely saved in your personal account folder. You can sign back in '
        'anytime to resume right where you left off.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
          child: const Text('Cancel'),
        ),
        if (otherSignedIn.isNotEmpty)
          OutlinedButton(
            onPressed: () => Navigator.of(dialogCtx).pop('switch'),
            child: Text('Switch to @${otherSignedIn.first.username}'),
          ),
        FilledButton(
          key: const ValueKey('confirm_logout_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB91C1C),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(dialogCtx).pop('welcome'),
          child: const Text('Log out'),
        ),
      ],
    ),
  );

  if (action == 'switch') {
    await authService.logOutCurrentAccount(switchToAnotherIfAvailable: true);
    return true;
  }
  if (action == 'welcome') {
    await authService.logOutCurrentAccount(switchToAnotherIfAvailable: false);
    return true;
  }
  return false;
}
