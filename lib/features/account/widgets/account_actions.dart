import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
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
                'Switch between your personal money profiles without losing your current session or data.',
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
                  backgroundColor: const Color(0xFF064E3B)
                      .withValues(alpha: 0.14),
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
                  backgroundColor: const Color(0xFFD4AF37)
                      .withValues(alpha: 0.18),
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
                  'Set up a fresh profile with private data and email verification',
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
    if (context.mounted && otherSignedIn.isNotEmpty) {
      await showSwitchAccountPasswordDialog(
        context: context,
        authService: authService,
        targetUsername: otherSignedIn.first.username,
        targetAccountId: otherSignedIn.first.id,
      );
    }
    return true;
  }
  if (action == 'welcome') {
    await authService.logOutCurrentAccount(switchToAnotherIfAvailable: false);
    return true;
  }
  return false;
}

/// Requires valid password entry before switching active accounts so no profile
/// can ever be accessed without credential verification.
Future<bool> showSwitchAccountPasswordDialog({
  required BuildContext context,
  required AuthService authService,
  required String targetAccountId,
  required String targetUsername,
}) async {
  final pwCtrl = TextEditingController();
  var hidePw = true;
  String? errorMsg;
  var busy = false;

  final switched = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Unlock @$targetUsername'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the password for this account to switch safely.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('switch_account_password_field'),
              controller: pwCtrl,
              obscureText: hidePw,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: errorMsg,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: hidePw ? 'Show password' : 'Hide password',
                  onPressed: () => setModalState(() => hidePw = !hidePw),
                  icon: Icon(
                    hidePw
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('switch_account_unlock_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF064E3B),
              foregroundColor: const Color(0xFFF6E6B4),
            ),
            onPressed: busy
                ? null
                : () async {
                    setModalState(() {
                      busy = true;
                      errorMsg = null;
                    });
                    try {
                      await authService.switchToAccountWithPassword(
                        accountId: targetAccountId,
                        password: pwCtrl.text,
                      );
                      if (dialogCtx.mounted) {
                        Navigator.of(dialogCtx).pop(true);
                      }
                    } on AuthException catch (e) {
                      if (!dialogCtx.mounted) return;
                      setModalState(() {
                        busy = false;
                        errorMsg = e.message;
                      });
                    } catch (e) {
                      if (!dialogCtx.mounted) return;
                      setModalState(() {
                        busy = false;
                        errorMsg = 'Could not switch accounts: $e';
                      });
                    }
                  },
            child: Text(busy ? 'Unlocking...' : 'Unlock Account'),
          ),
        ],
      ),
    ),
  );

  pwCtrl.dispose();
  return switched == true;
}

/// Password-verified permanent deletion of ONLY the active user's profile and
/// dedicated disk vault (`<appSupportDir>/accounts/<accountId>/`).
Future<bool> confirmAndDeleteAccount({
  required BuildContext context,
  required AuthService authService,
}) async {
  final current = authService.currentAccount;
  if (current == null) return false;

  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<_DeleteAccountRequest>(
    context: context,
    barrierDismissible: false,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    builder: (_) =>
        _DeleteAccountDialog(authService: authService, account: current),
  );
  final deleted = await navigator.push(route);
  await route.completed;

  if (deleted == null || !context.mounted) return false;
  await authService.deleteCurrentAccount(
    password: deleted.password,
    confirmationText: deleted.confirmationText,
    notify: false,
  );
  return true;
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({
    required this.authService,
    required this.account,
  });
  final AuthService authService;
  final UserAccount account;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _confirm = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _confirm.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      widget.authService.validateCurrentAccountDeletion(
        password: _password.text,
        confirmationText: _confirm.text,
      );
      Navigator.of(context).pop(
        _DeleteAccountRequest(
          password: _password.text,
          confirmationText: _confirm.text,
        ),
      );
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    title: Row(
      children: [
        const Icon(Icons.delete_forever_rounded, color: Color(0xFFB91C1C)),
        const SizedBox(width: 8),
        Expanded(child: Text('Delete @${widget.account.username}?')),
      ],
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This permanently deletes ONLY this user profile, saved preferences, '
            'and dedicated account vault folder. Other accounts on this device '
            'will not be affected. This cannot be undone.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('delete_account_confirm_field'),
            controller: _confirm,
            decoration: InputDecoration(
              labelText: 'Type DELETE or ${widget.account.username}',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('delete_account_password_field'),
            controller: _password,
            obscureText: _hidePassword,
            decoration: InputDecoration(
              labelText: 'Re-enter your Password',
              errorText: _error,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('confirm_delete_account_btn'),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB91C1C),
          foregroundColor: Colors.white,
        ),
        onPressed: _submit,
        child: const Text('Delete Permanently'),
      ),
    ],
  );
}

class _DeleteAccountRequest {
  const _DeleteAccountRequest({
    required this.password,
    required this.confirmationText,
  });

  final String password;
  final String confirmationText;
}
