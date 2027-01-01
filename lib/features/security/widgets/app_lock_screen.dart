import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

class AppLockScreen extends StatefulWidget {
  final AppLockService service;
  final VoidCallback onUsePasswordFallback;
  final Future<bool> Function(String password)? onVerifyPassword;

  const AppLockScreen({
    super.key,
    required this.service,
    required this.onUsePasswordFallback,
    this.onVerifyPassword,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with SingleTickerProviderStateMixin {
  static const Color _emeraldDeep = Color(0xFF064635);
  static const Color _emeraldMid = Color(0xFF0A6C52);
  static const Color _emeraldLight = Color(0xFF148F6E);

  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _verifying = false;
  bool _showPinEntry = false;
  bool _showPasswordEntry = false;
  bool _obscurePassword = true;
  bool _obscureAppPwd = true;
  bool _alsoEnablePasskey = false;
  String? _error;

  @override
  void dispose() {
    _pulseController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _setupMandatoryPin() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'Choose an App Password / PIN (at least 4 characters).');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'App Passwords do not match.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    await widget.service.completeMandatoryPinSetup(pin);
    if (_alsoEnablePasskey && widget.service.isSupported) {
      await widget.service.enable();
    }
    if (!mounted) return;
    setState(() => _verifying = false);
  }

  Future<void> _unlockBiometric() async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    final ok = await widget.service.unlock();
    if (!mounted) return;
    setState(() {
      _verifying = false;
      if (!ok) {
        _error = 'Authentication cancelled or failed. Try again.';
      }
    });
  }

  Future<void> _unlockWithPin() async {
    final pin = _pinController.text.trim();
    if (pin.length < 4 || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    final ok = await widget.service.verifyFallbackPin(pin);
    if (!mounted) return;
    setState(() {
      _verifying = false;
      if (!ok) {
        _error = 'Incorrect PIN. Please try again.';
        _pinController.clear();
      }
    });
  }

  Future<void> _unlockWithPassword() async {
    final password = _passwordController.text;
    if (password.isEmpty || _verifying) return;
    final verifier = widget.onVerifyPassword;
    if (verifier == null) {
      widget.onUsePasswordFallback();
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    bool ok = false;
    try {
      ok = await verifier(password);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      _passwordController.clear();
      setState(() => _verifying = false);
      widget.service.unlockAfterPasswordAuth();
      return;
    }
    setState(() {
      _verifying = false;
      _error = 'Incorrect password. Please try again.';
      _passwordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final isSetupMode = widget.service.needsSetupPrompt;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_emeraldDeep, _emeraldMid, _emeraldDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Emerald Brand Shield Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const MyMoneyLogo(size: 32),
                        const SizedBox(width: 10),
                        Text(
                          l10n?.appTitle ?? 'MyMoney',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    // Sleek Card Matching Login Theme
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 32,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ScaleTransition(
                            scale: Tween<double>(begin: 0.94, end: 1.04)
                                .animate(
                                  CurvedAnimation(
                                    parent: _pulseController,
                                    curve: Curves.easeInOut,
                                  ),
                                ),
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [_emeraldDeep, _emeraldLight],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: [
                                  BoxShadow(
                                    color: _emeraldDeep.withValues(alpha: 0.28),
                                    blurRadius: 22,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _showPasswordEntry
                                    ? Icons.password_rounded
                                    : (_showPinEntry
                                          ? Icons.pin_rounded
                                          : Icons.fingerprint_rounded),
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            isSetupMode
                                ? 'Set Up App Password'
                                : (l10n?.appLockTitle ?? 'MyMoney is locked'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: _emeraldDeep,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isSetupMode
                                ? 'Protect this device once. Create a separate App Password (or PIN) and optionally enable Passkey/Biometrics — no need to re-enter your login password on every open.'
                                : _showPasswordEntry
                                ? 'Forgot your App Password? Enter your account login password.'
                                : _showPinEntry
                                ? 'Enter your App Password / PIN to unlock MyMoney.'
                                : (l10n?.appLockSubtitle ??
                                      'Verify with Face ID, Touch ID, Fingerprint, Passkey, or App Password.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.grey.shade700,
                              height: 1.4,
                            ),
                          ),
                          if (isSetupMode) ...[
                            const SizedBox(height: 18),
                            TextField(
                              key: const ValueKey('app_lock_setup_pin_field'),
                              controller: _pinController,
                              obscureText: _obscureAppPwd,
                              enableSuggestions: false,
                              autocorrect: false,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                labelText: 'App Password or PIN (4+ chars)',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscureAppPwd = !_obscureAppPwd,
                                  ),
                                  icon: Icon(
                                    _obscureAppPwd
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF2F7F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              key: const ValueKey(
                                'app_lock_setup_confirm_pin_field',
                              ),
                              controller: _confirmPinController,
                              obscureText: _obscureAppPwd,
                              enableSuggestions: false,
                              autocorrect: false,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Confirm App Password / PIN',
                                filled: true,
                                fillColor: const Color(0xFFF2F7F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) => _setupMandatoryPin(),
                            ),
                            if (widget.service.isSupported) ...[
                              const SizedBox(height: 8),
                              Material(
                                type: MaterialType.transparency,
                                child: CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  value: _alsoEnablePasskey,
                                  activeColor: _emeraldDeep,
                                  onChanged: (v) => setState(
                                    () => _alsoEnablePasskey = v ?? false,
                                  ),
                                  title: const Text(
                                    'Also enable Passkey / Biometric unlock',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: _emeraldDeep,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                          if (!isSetupMode &&
                              _showPinEntry &&
                              !_showPasswordEntry) ...[
                            const SizedBox(height: 20),
                            TextField(
                              key: const ValueKey('app_lock_pin_field'),
                              controller: _pinController,
                              obscureText: _obscureAppPwd,
                              enableSuggestions: false,
                              autocorrect: false,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                hintText: 'App Password / PIN',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscureAppPwd = !_obscureAppPwd,
                                  ),
                                  icon: Icon(
                                    _obscureAppPwd
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF2F7F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: _emeraldDeep,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onSubmitted: (_) => _unlockWithPin(),
                            ),
                          ],
                          if (_showPasswordEntry) ...[
                            const SizedBox(height: 20),
                            TextField(
                              key: const ValueKey('app_lock_password_field'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              autofocus: true,
                              enableSuggestions: false,
                              autocorrect: false,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Account password',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: _emeraldDeep,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF2F7F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: _emeraldDeep,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onSubmitted: (_) => _unlockWithPassword(),
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const ValueKey('app_lock_unlock_btn'),
                              onPressed: _verifying
                                  ? null
                                  : (isSetupMode
                                        ? _setupMandatoryPin
                                        : (_showPasswordEntry
                                              ? _unlockWithPassword
                                              : (_showPinEntry
                                                    ? _unlockWithPin
                                                    : _unlockBiometric))),
                              style: FilledButton.styleFrom(
                                backgroundColor: _emeraldDeep,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: _verifying
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      isSetupMode
                                          ? Icons.shield_outlined
                                          : ((_showPinEntry ||
                                                    _showPasswordEntry)
                                                ? Icons.lock_open_rounded
                                                : Icons.fingerprint_rounded),
                                    ),
                              label: Text(
                                _verifying
                                    ? (l10n?.appLockVerifying ?? 'Verifying…')
                                    : (isSetupMode
                                          ? 'Save App Password & Continue'
                                          : (_showPasswordEntry
                                                ? 'Unlock with Account Password'
                                                : (_showPinEntry
                                                      ? 'Unlock with App Password'
                                                      : (l10n?.appLockUnlockBiometrics ??
                                                            'Unlock with Biometrics / Passkey')))),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (isSetupMode &&
                              !widget.service.needsMandatorySetup)
                            TextButton(
                              key: const ValueKey('app_lock_skip_setup_btn'),
                              onPressed: () =>
                                  widget.service.dismissOptionalSetupPrompt(),
                              child: const Text(
                                'Skip for now',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          if (!isSetupMode && widget.service.hasFallbackPin)
                            TextButton.icon(
                              key: const ValueKey('app_lock_toggle_pin_btn'),
                              onPressed: () {
                                setState(() {
                                  _showPasswordEntry = false;
                                  _showPinEntry = !_showPinEntry;
                                  _error = null;
                                  _pinController.clear();
                                  _passwordController.clear();
                                });
                              },
                              icon: Icon(
                                _showPinEntry
                                    ? Icons.fingerprint_rounded
                                    : Icons.pin_rounded,
                                size: 18,
                                color: _emeraldDeep,
                              ),
                              label: Text(
                                _showPinEntry
                                    ? (l10n?.appLockUnlockBiometrics ??
                                          'Use Biometrics / Passkey')
                                    : (l10n?.appLockUsePin ??
                                          'Use Fallback PIN'),
                                style: const TextStyle(
                                  color: _emeraldDeep,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (!isSetupMode)
                            TextButton.icon(
                              key: const ValueKey(
                                'app_lock_password_fallback_btn',
                              ),
                              onPressed: () {
                                if (widget.onVerifyPassword == null) {
                                  widget.onUsePasswordFallback();
                                  return;
                                }
                                setState(() {
                                  _showPasswordEntry = !_showPasswordEntry;
                                  _showPinEntry = false;
                                  _error = null;
                                  _pinController.clear();
                                  _passwordController.clear();
                                });
                              },
                              icon: Icon(
                                _showPasswordEntry
                                    ? Icons.fingerprint_rounded
                                    : Icons.password_rounded,
                                size: 18,
                                color: Colors.grey.shade700,
                              ),
                              label: Text(
                                _showPasswordEntry
                                    ? (l10n?.appLockUnlockBiometrics ??
                                          'Use Biometrics / Passkey')
                                    : 'Forgot? Use Account Login Password',
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_rounded,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Encrypted local session · Stay signed in',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
