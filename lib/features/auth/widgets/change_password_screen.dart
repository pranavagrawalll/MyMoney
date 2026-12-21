import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';

/// Password update view using the same compact, split-card treatment as login.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with SingleTickerProviderStateMixin {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  late final AnimationController _entrance;
  bool _hideCurrent = true;
  bool _hideNext = true;
  bool _hideConfirm = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    _current.addListener(_onPasswordChanged);
    _next.addListener(_onPasswordChanged);
    _confirm.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    if (mounted) setState(() => _error = null);
  }

  @override
  void dispose() {
    _current.removeListener(_onPasswordChanged);
    _next.removeListener(_onPasswordChanged);
    _confirm.removeListener(_onPasswordChanged);
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) _entrance.value = 1;
  }

  int get _strength {
    final value = _next.text;
    var score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(value)) score++;
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return score;
  }

  String? get _newPasswordError => _next.text.isEmpty || _next.text.length >= 8
      ? null
      : 'Use at least 8 characters.';

  String? get _confirmPasswordError =>
      _confirm.text.isEmpty || _next.text == _confirm.text
      ? null
      : 'Passwords do not match.';

  Future<void> _updatePassword() async {
    if (_saving) return;
    if (_current.text.isEmpty) {
      setState(() => _error = 'Enter your current password.');
      return;
    }
    if (_next.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters.');
      return;
    }
    if (_next.text == _current.text) {
      setState(
        () => _error = 'Choose a password different from your current one.',
      );
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = 'New passwords do not match.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.authService.changePassword(
        currentPassword: _current.text,
        newPassword: _next.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated securely.')),
      );
      Navigator.of(context).pop(true);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not update your password. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _passwordField({
    Key? key,
    required String label,
    required TextEditingController controller,
    required bool hidden,
    required VoidCallback onToggle,
    String? errorText,
  }) => TextField(
    key: key,
    controller: controller,
    obscureText: hidden,
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(
      labelText: label,
      errorText: errorText,
      border: const OutlineInputBorder(),
      suffixIcon: IconButton(
        tooltip: hidden ? 'Show password' : 'Hide password',
        onPressed: onToggle,
        icon: Icon(
          hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final reducedMotion = MediaQuery.of(context).disableAnimations;
    final brandAnimation = reducedMotion
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(
            parent: _entrance,
            curve: const Interval(0, 0.72, curve: Curves.easeOutCubic),
          );
    final formAnimation = reducedMotion
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(
            parent: _entrance,
            curve: const Interval(0.16, 1, curve: Curves.easeOutCubic),
          );
    const strengthLabels = ['Very weak', 'Fair', 'Good', 'Strong', 'Excellent'];
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48)
                    .clamp(0.0, double.infinity)
                    .toDouble(),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: Card(
                    elevation: 8,
                    clipBehavior: Clip.antiAlias,
                    color: theme.colorScheme.surface,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 700;
                        final brand = Container(
                          padding: const EdgeInsets.all(42),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(accent, Colors.black, 0.32)!,
                                accent,
                                Color.lerp(accent, Colors.black, 0.16)!,
                              ],
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Chip(label: Text('SECURITY')),
                              SizedBox(height: 28),
                              Text(
                                'Update your password',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Choose a unique password to protect your personal financial vault.',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary.withValues(
                                    alpha: 0.84,
                                  ),
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        );
                        final form = Padding(
                          padding: const EdgeInsets.all(36),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Change password',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 22),
                              _passwordField(
                                key: const ValueKey('change_password_current'),
                                label: 'Current Password',
                                controller: _current,
                                hidden: _hideCurrent,
                                onToggle: () => setState(
                                  () => _hideCurrent = !_hideCurrent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _passwordField(
                                key: const ValueKey('change_password_new'),
                                label: 'New Password',
                                controller: _next,
                                hidden: _hideNext,
                                errorText: _newPasswordError,
                                onToggle: () =>
                                    setState(() => _hideNext = !_hideNext),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: _strength / 4,
                                minHeight: 6,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Strength: ${strengthLabels[_strength]}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 14),
                              _passwordField(
                                key: const ValueKey('change_password_confirm'),
                                label: 'Confirm New Password',
                                controller: _confirm,
                                hidden: _hideConfirm,
                                errorText: _confirmPasswordError,
                                onToggle: () => setState(
                                  () => _hideConfirm = !_hideConfirm,
                                ),
                              ),
                              if (_error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 22),
                              FilledButton(
                                onPressed: _saving ? null : _updatePassword,
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: theme.colorScheme.onPrimary,
                                ),
                                child: Text(
                                  _saving ? 'Updating...' : 'Update Password',
                                ),
                              ),
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                child: const Text('Back to Account'),
                              ),
                            ],
                          ),
                        );
                        final animatedBrand = FadeTransition(
                          opacity: brandAnimation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.025),
                              end: Offset.zero,
                            ).animate(brandAnimation),
                            child: brand,
                          ),
                        );
                        final animatedForm = FadeTransition(
                          opacity: formAnimation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.025),
                              end: Offset.zero,
                            ).animate(formAnimation),
                            child: form,
                          ),
                        );
                        return stacked
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [animatedBrand, animatedForm],
                              )
                            : Row(
                                children: [
                                  Expanded(child: animatedBrand),
                                  Expanded(child: animatedForm),
                                ],
                              );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
