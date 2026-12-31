import 'package:flutter/services.dart';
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
    if (pin.length < 4 || pin.length > 6) {
      setState(() => _error = 'Choose a 4 to 6 digit App Lock PIN.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'PINs do not match.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    await widget.service.completeMandatoryPinSetup(pin);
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
                            widget.service.needsMandatorySetup
                                ? 'Set Up Separate App Lock'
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
                            widget.service.needsMandatorySetup
                                ? 'Stay signed in safely. Create a 4–6 digit App Lock PIN (separate from your account sign-in password) or enable Passkey / Biometrics.'
                                : _showPasswordEntry
                                ? 'Enter your account password to unlock MyMoney.'
                                : (l10n?.appLockSubtitle ??
                                      'Verify with Face ID, Touch ID, Fingerprint, or Passkey to continue.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.grey.shade700,
                              height: 1.4,
                            ),
                          ),
                          if (widget.service.needsMandatorySetup) ...[
                            const SizedBox(height: 18),
                            TextField(
                              key: const ValueKey('app_lock_setup_pin_field'),
                              controller: _pinController,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 8,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                labelText: 'App Lock PIN (4–6 digits)',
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
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 8,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                labelText: 'Confirm App Lock PIN',
                                filled: true,
                                fillColor: const Color(0xFFF2F7F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) => _setupMandatoryPin(),
                            ),
                          ],
                          if (!widget.service.needsMandatorySetup &&
                              _showPinEntry &&
                              !_showPasswordEntry) ...[
                            const SizedBox(height: 20),
                            TextField(
                              key: const ValueKey('app_lock_pin_field'),
                              controller: _pinController,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 8,
                                color: _emeraldDeep,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: '••••',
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
                                  : (widget.service.needsMandatorySetup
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
                                      widget.service.needsMandatorySetup
                                          ? Icons.shield_outlined
                                          : ((_showPinEntry ||
                                                    _showPasswordEntry)
                                                ? Icons.lock_open_rounded
                                                : Icons.fingerprint_rounded),
                                    ),
                              label: Text(
                                _verifying
                                    ? (l10n?.appLockVerifying ?? 'Verifying…')
                                    : (widget.service.needsMandatorySetup
                                          ? 'Save App Lock PIN & Continue'
                                          : (_showPasswordEntry
                                                ? 'Unlock with Password'
                                                : (_showPinEntry
                                                      ? (l10n?.appLockUnlockWithPin ??
                                                            'Unlock with PIN')
                                                      : (l10n?.appLockUnlockBiometrics ??
                                                            'Unlock with Biometrics / Passkey')))),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (widget.service.hasFallbackPin)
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
                                  : (l10n?.appLockSignInPassword ??
                                        'Sign in with Password'),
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
