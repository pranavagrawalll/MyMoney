import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/auth_motion_header.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';

/// Secure Supabase password recovery. A password can only be changed after
/// Supabase redirects back with a short-lived `type=recovery` access token.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _bridge = SupabaseAuthBridge();
  bool _submitting = false;
  bool _sent = false;
  bool _complete = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  String? _message;

  String? get _recoveryToken =>
      SupabaseAuthBridge.recoveryAccessTokenFromUri(Uri.base);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _redirectTo {
    final base = Uri.base;
    if (base.scheme == 'http' || base.scheme == 'https') {
      return '${base.origin}/reset-password';
    }
    return 'http://localhost:3000/reset-password';
  }

  InputDecoration _inputDecoration(String label, {Widget? suffixIcon}) =>
      InputDecoration(
        labelText: label,
        suffixIcon: suffixIcon,
        floatingLabelStyle: TextStyle(
          color: Theme.of(context).colorScheme.primary,
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
      );

  Future<void> _sendRecovery() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _message = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await _bridge.sendPasswordRecovery(
        email: email,
        redirectTo: _redirectTo,
        config: await CloudSyncConfig.load(),
      );
      if (!mounted) return;
      setState(() => _sent = true);
    } on SupabaseAuthRequestException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Could not send the recovery email. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _updatePassword() async {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _message = 'Use at least 8 characters.');
      return;
    }
    if (password != _confirm.text) {
      setState(() => _message = 'Passwords do not match.');
      return;
    }
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await _bridge.updatePassword(
        accessToken: _recoveryToken!,
        newPassword: password,
        config: await CloudSyncConfig.load(),
      );
      if (widget.authService.currentAccount != null) {
        await widget.authService.logOutCurrentAccount();
      }
      if (!mounted) return;
      setState(() => _complete = true);
    } on SupabaseAuthRequestException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not update your password.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = _recoveryToken;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Reset password'),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              color: theme.colorScheme.surface,
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
                side: BorderSide(color: accent.withValues(alpha: 0.32)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: AuthMotionHeader(
                      eyebrow: 'ACCOUNT RECOVERY',
                      title: token == null
                          ? 'Forgot password?'
                          : 'Secure password reset',
                      subtitle: token == null
                          ? 'We’ll help you get back into your account.'
                          : 'Choose a new password for your profile.',
                      height: 116,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      child: _complete
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: accent,
                                  size: 52,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Password updated',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'Georgia',
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text('Sign in with your new password.'),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: () => Navigator.of(
                                    context,
                                  ).pushNamedAndRemoveUntil('/', (_) => false),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: accent,
                                    foregroundColor:
                                        theme.colorScheme.onPrimary,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: const Text('Go to sign in'),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  token == null
                                      ? 'Recover your account'
                                      : 'Choose a new password',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'Georgia',
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  token == null
                                      ? 'We will send a secure recovery email.'
                                      : 'This recovery session is verified by Supabase.',
                                ),
                                const SizedBox(height: 20),
                                if (token == null) ...[
                                  TextField(
                                    key: const ValueKey('reset_email_field'),
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: _inputDecoration(
                                      'Email ID',
                                      suffixIcon: Icon(
                                        Icons.alternate_email_rounded,
                                        color: accent,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    key: const ValueKey('send_reset_link_btn'),
                                    onPressed: _submitting
                                        ? null
                                        : _sendRecovery,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(
                                      _submitting
                                          ? 'Sending...'
                                          : 'Send reset link',
                                    ),
                                  ),
                                  if (_sent)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 12),
                                      child: Text(
                                        'Check your email, then open the recovery link in this browser.',
                                      ),
                                    ),
                                ] else ...[
                                  TextField(
                                    key: const ValueKey(
                                      'reset_new_password_field',
                                    ),
                                    controller: _password,
                                    obscureText: !_showPassword,
                                    decoration: _inputDecoration(
                                      'New password',
                                      suffixIcon: IconButton(
                                        tooltip: _showPassword
                                            ? 'Hide password'
                                            : 'Show password',
                                        onPressed: () => setState(
                                          () => _showPassword = !_showPassword,
                                        ),
                                        icon: Icon(
                                          _showPassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          color: accent,
                                          size: 19,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    key: const ValueKey(
                                      'reset_confirm_password_field',
                                    ),
                                    controller: _confirm,
                                    obscureText: !_showConfirmPassword,
                                    decoration: _inputDecoration(
                                      'Confirm new password',
                                      suffixIcon: IconButton(
                                        tooltip: _showConfirmPassword
                                            ? 'Hide password'
                                            : 'Show password',
                                        onPressed: () => setState(
                                          () => _showConfirmPassword =
                                              !_showConfirmPassword,
                                        ),
                                        icon: Icon(
                                          _showConfirmPassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          color: accent,
                                          size: 19,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    key: const ValueKey(
                                      'reset_password_submit_btn',
                                    ),
                                    onPressed: _submitting
                                        ? null
                                        : _updatePassword,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(
                                      _submitting
                                          ? 'Updating...'
                                          : 'Update password',
                                    ),
                                  ),
                                ],
                                if (_message != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Text(
                                      _message!,
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
