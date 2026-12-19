import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/phone_link_dialog.dart';

enum AuthInitialMode {
  welcome,
  login,
  register,
}

/// Welcome + Imperial Emerald Login & Registration flow adapted natively from
/// `code-and-craft-dev/Login-Page-3`, matching My Money light/dark surfaces.
class WelcomeAuthScreen extends StatefulWidget {
  final AuthService authService;
  final AuthInitialMode initialMode;
  final bool isAddingAccountModal;
  final VoidCallback? onAuthCompleted;
  final OtpDeliveryGateway? otpGateway;

  const WelcomeAuthScreen({
    super.key,
    required this.authService,
    this.initialMode = AuthInitialMode.welcome,
    this.isAddingAccountModal = false,
    this.onAuthCompleted,
    this.otpGateway,
  });

  @override
  State<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends State<WelcomeAuthScreen>
    with SingleTickerProviderStateMixin {
  static const Color _alabaster = Color(0xFFF8F7F4);
  static const Color _porcelain = Color(0xFFFDFCF9);
  static const Color _emerald950 = Color(0xFF022C22);
  static const Color _emerald900 = Color(0xFF064E3B);
  static const Color _emerald800 = Color(0xFF065F46);
  static const Color _emerald700 = Color(0xFF047857);
  static const Color _goldLight = Color(0xFFF6E6B4);
  static const Color _goldMid = Color(0xFFD4AF37);
  static const Color _inkLight = Color(0xFF0F2922);
  static const Color _mutedLight = Color(0xFF526861);

  late bool _showWelcomeHero;
  late bool _isRegister;
  late final AnimationController _curtainController;

  final TextEditingController _loginUsernameCtrl = TextEditingController();
  final TextEditingController _loginPasswordCtrl = TextEditingController();
  final FocusNode _loginPasswordFocus = FocusNode();
  bool _hideLoginPw = true;

  // Sign Up fields
  final _regUsernameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regFullNameCtrl = TextEditingController();
  final _regAgeCtrl = TextEditingController();
  final _regOccupationCtrl = TextEditingController();
  final _regBioCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _regConfirmPasswordCtrl = TextEditingController();
  DateTime? _regDob;
  bool _hideRegPw = true;
  bool _hideRegConfirmPw = true;

  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _showWelcomeHero = widget.initialMode == AuthInitialMode.welcome;
    _isRegister = widget.initialMode == AuthInitialMode.register;
    if (!widget.isAddingAccountModal &&
        _loginUsernameCtrl.text.isEmpty &&
        widget.authService.rememberedAccount != null) {
      _loginUsernameCtrl.text = widget.authService.rememberedAccount!.username;
    }
    _curtainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
      value: _isRegister ? 1.0 : 0.0,
    );
  }

  @override
  void dispose() {
    _curtainController.dispose();
    _loginUsernameCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _loginPasswordFocus.dispose();
    _regUsernameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regFullNameCtrl.dispose();
    _regAgeCtrl.dispose();
    _regOccupationCtrl.dispose();
    _regBioCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regConfirmPasswordCtrl.dispose();
    super.dispose();
  }

  void _openAuthMode(bool register) {
    final reduced = MotionTokens.reducedMotion(context);
    setState(() {
      _showWelcomeHero = false;
      _isRegister = register;
      _errorMessage = null;
    });
    if (reduced) {
      _curtainController.value = register ? 1.0 : 0.0;
    } else if (register) {
      _curtainController.forward();
    } else {
      _curtainController.reverse();
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _regDob ?? DateTime(now.year - 22, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 10, 12, 31),
    );
    if (picked == null || !mounted) return;
    final computedAge = now.year -
        picked.year -
        ((now.month < picked.month ||
                (now.month == picked.month && now.day < picked.day))
            ? 1
            : 0);
    setState(() {
      _regDob = picked;
      if (_regAgeCtrl.text.trim().isEmpty && computedAge > 0) {
        _regAgeCtrl.text = computedAge.toString();
      }
    });
  }

  Future<void> _handleSignIn() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final account = await widget.authService.signIn(
        username: _loginUsernameCtrl.text,
        password: _loginPasswordCtrl.text,
        notify: false,
      );
      if (!mounted) return;

      if (await widget.authService.hasPendingLegacyDatabase()) {
        if (!mounted) return;
        await showLegacyDataMigrationDialog(
          context: context,
          authService: widget.authService,
        );
      }

      if (!mounted) return;
      if (!account.phoneVerified && !account.hasPhone) {
        await showPhoneLinkingPrompt(
          context: context,
          authService: widget.authService,
          otpGateway: widget.otpGateway,
        );
      }

      widget.authService.notifyAuthListeners();
      if (!mounted) return;
      if (widget.isAddingAccountModal) {
        Navigator.of(context).pop(true);
      } else {
        widget.onAuthCompleted?.call();
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleRegister() async {
    if (_submitting) return;
    final pw = _regPasswordCtrl.text;
    final confirm = _regConfirmPasswordCtrl.text;
    if (pw != confirm) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }

    final age = int.tryParse(_regAgeCtrl.text.trim());
    if (_regAgeCtrl.text.trim().isNotEmpty &&
        (age == null || age < 10 || age > 120)) {
      setState(() => _errorMessage = 'Please enter a valid Age (10–120).');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final account = await widget.authService.signUp(
        username: _regUsernameCtrl.text,
        password: pw,
        email: _regEmailCtrl.text,
        fullName: _regFullNameCtrl.text,
        age: age,
        dateOfBirth: _regDob,
        occupation: _regOccupationCtrl.text,
        bioOrNotes: _regBioCtrl.text,
        notify: false,
      );
      if (!mounted) return;

      if (await widget.authService.hasPendingLegacyDatabase()) {
        if (!mounted) return;
        await showLegacyDataMigrationDialog(
          context: context,
          authService: widget.authService,
        );
      }

      if (!mounted) return;
      // Optional Email OTP right away or Phone Linking + OTP prompt.
      final linkedPhone = await showPhoneLinkingPrompt(
        context: context,
        authService: widget.authService,
        otpGateway: widget.otpGateway,
      );
      if (!linkedPhone && mounted) {
        // Also offer quick Email key-lock verification if phone was deferred.
        final verifyEmailNow = await showDialog<bool>(
          context: context,
          builder: (dCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Verify Email with Key-Lock OTP?'),
            content: Text(
              'Would you like to verify ${account.email} now using the 6-digit animated key?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(false),
                child: const Text('Later'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _emerald900,
                  foregroundColor: _goldLight,
                ),
                onPressed: () => Navigator.of(dCtx).pop(true),
                child: const Text('Verify Email'),
              ),
            ],
          ),
        );
        if (verifyEmailNow == true && mounted) {
          OtpVerificationResult? captured;
          final verified = await launchPhoneOrEmailOtpScreen(
            context: context,
            account: account,
            mode: OtpChannelMode.verifyEmail,
            gateway: widget.otpGateway,
            onVerifiedResult: (res) => captured = res,
          );
          if (verified) {
            await widget.authService.markEmailVerified(
              cloudUserId: captured?.cloudUserId,
              accessToken: captured?.accessToken,
              refreshToken: captured?.refreshToken,
            );
          }
        }
      }

      widget.authService.notifyAuthListeners();
      if (!mounted) return;
      if (widget.isAddingAccountModal) {
        Navigator.of(context).pop(true);
      } else {
        widget.onAuthCompleted?.call();
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Account creation failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canvasBg = isDark ? const Color(0xFF0A1411) : _alabaster;
    final cardSurface = isDark ? const Color(0xFF101D19) : _porcelain;
    final headingColor = isDark ? _goldLight : _emerald950;
    final inkColor = isDark ? const Color(0xFFE7EFEA) : _inkLight;
    final mutedColor = isDark ? const Color(0xFF9FB4AB) : _mutedLight;

    return PopScope(
      canPop: widget.isAddingAccountModal,
      child: Scaffold(
      backgroundColor: canvasBg,
      appBar: widget.isAddingAccountModal
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              title: Text(
                _isRegister ? 'Create Another Account' : 'Add Existing Account',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: inkColor,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.65, -0.65),
              radius: 1.4,
              colors: [
                _goldMid.withValues(alpha: isDark ? 0.08 : 0.09),
                canvasBg,
                _emerald900.withValues(alpha: isDark ? 0.14 : 0.07),
              ],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_showWelcomeHero)
                      _buildWelcomeLandingCard(
                        cardSurface: cardSurface,
                        headingColor: headingColor,
                        inkColor: inkColor,
                        mutedColor: mutedColor,
                        isDark: isDark,
                      )
                    else
                      _buildImperialAuthShell(
                        cardSurface: cardSurface,
                        headingColor: headingColor,
                        inkColor: inkColor,
                        mutedColor: mutedColor,
                        isDark: isDark,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildGoldBorderShell({required Widget child, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _goldLight.withValues(alpha: 0.88),
            const Color(0xFFA87F24).withValues(alpha: 0.60),
            _emerald900.withValues(alpha: isDark ? 0.55 : 0.28),
            _goldLight.withValues(alpha: 0.78),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _emerald950.withValues(alpha: isDark ? 0.55 : 0.24),
            blurRadius: 44,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: _goldMid.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildWelcomeLandingCard({
    required Color cardSurface,
    required Color headingColor,
    required Color inkColor,
    required Color mutedColor,
    required bool isDark,
  }) {
    final existingAccounts = widget.authService.allRegisteredAccounts;
    return _buildGoldBorderShell(
      isDark: isDark,
      child: Container(
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(22.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 680;
            final leftHero = Container(
              padding: const EdgeInsets.all(34),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_emerald950, _emerald900, _emerald800],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _goldLight.withValues(alpha: 0.40),
                      ),
                      color: _goldLight.withValues(alpha: 0.08),
                    ),
                    child: const Text(
                      'MY MONEY SUITE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                        color: _goldLight,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Welcome to\nMy Money',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.6,
                      color: _goldLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Private local-first ledgers, strict investment separation, and multi-account security — every profile stored inside its own vault.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: _alabaster.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _heroChip(Icons.account_balance_wallet_outlined, 'Cash + Card + UPI'),
                      _heroChip(Icons.key_rounded, 'Key-Lock 2FA'),
                      _heroChip(Icons.folder_special_outlined, 'Per-User Vaults'),
                    ],
                  ),
                ],
              ),
            );

            final rightActions = Padding(
              padding: const EdgeInsets.all(34),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'GET STARTED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: isDark ? _goldMid : _emerald700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose how to enter',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in to pick up where you left off, or create a separate encrypted profile.',
                    style: TextStyle(fontSize: 13.5, color: mutedColor),
                  ),
                  const SizedBox(height: 24),
                  if (widget.authService.rememberedAccount != null &&
                      !widget.isAddingAccountModal) ...[
                    _buildRememberedUserBanner(
                      remembered: widget.authService.rememberedAccount!,
                      isDark: isDark,
                      inkColor: inkColor,
                      mutedColor: mutedColor,
                    ),
                    const SizedBox(height: 14),
                    _emeraldGradientButton(
                      key: const ValueKey('welcome_login_btn'),
                      label:
                          'Unlock @${widget.authService.rememberedAccount!.username} with Password',
                      icon: Icons.lock_open_rounded,
                      onPressed: () {
                        _loginUsernameCtrl.text =
                            widget.authService.rememberedAccount!.username;
                        _openAuthMode(false);
                        _loginPasswordFocus.requestFocus();
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('welcome_switch_account_btn'),
                      onPressed: () {
                        _loginUsernameCtrl.clear();
                        _openAuthMode(false);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        foregroundColor: isDark ? _goldLight : _emerald900,
                        side: BorderSide(
                          color: isDark
                              ? _goldMid.withValues(alpha: 0.45)
                              : _emerald700.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                      label: const Text(
                        'Switch account / Sign in as another user',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ] else
                    _emeraldGradientButton(
                      key: const ValueKey('welcome_login_btn'),
                      label: 'Log in to an existing account',
                      icon: Icons.login_rounded,
                      onPressed: () => _openAuthMode(false),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const ValueKey('welcome_signup_btn'),
                    onPressed: () => _openAuthMode(true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      foregroundColor: isDark ? _goldLight : _emerald900,
                      side: BorderSide(
                        color: isDark
                            ? _goldMid.withValues(alpha: 0.55)
                            : _emerald700.withValues(alpha: 0.45),
                        width: 1.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                    label: const Text(
                      'Create a new account',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                  ),
                  if (existingAccounts.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'LOCAL PROFILES ON THIS DEVICE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: mutedColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: existingAccounts.take(4).map((acc) {
                        return ActionChip(
                          avatar: CircleAvatar(
                            backgroundColor: _emerald900,
                            child: Text(
                              acc.initials,
                              style: const TextStyle(
                                color: _goldLight,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          label: Text('@${acc.username}'),
                          onPressed: () {
                            _loginUsernameCtrl.text = acc.username;
                            _openAuthMode(false);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            );

            if (isWide) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 11, child: leftHero),
                    Expanded(flex: 12, child: rightActions),
                  ],
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [leftHero, rightActions],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRememberedUserBanner({
    required UserAccount remembered,
    required bool isDark,
    required Color inkColor,
    required Color mutedColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : _emerald900.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? _goldMid.withValues(alpha: 0.35)
              : _emerald700.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: _emerald900,
            child: Text(
              remembered.initials,
              style: const TextStyle(
                color: _goldLight,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last signed in · ${remembered.fullName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: inkColor,
                  ),
                ),
                Text(
                  '@${remembered.username} · Password required on launch',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: mutedColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _goldLight.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: _goldLight),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: _goldLight,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImperialAuthShell({
    required Color cardSurface,
    required Color headingColor,
    required Color inkColor,
    required Color mutedColor,
    required bool isDark,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktopCard = constraints.maxWidth >= 720;
        final maxAvailableHeight = math.max(
          540.0,
          MediaQuery.sizeOf(context).height - 48,
        );
        final desiredHeight = _isRegister ? 700.0 : 550.0;
        final cardHeight = isDesktopCard
            ? math.min(desiredHeight, maxAvailableHeight)
            : null;

        return _buildGoldBorderShell(
          isDark: isDark,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 340),
            curve: MotionTokens.smoothInOut,
            height: cardHeight,
            decoration: BoxDecoration(
              color: cardSurface,
              borderRadius: BorderRadius.circular(22.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: isDesktopCard
                ? AnimatedBuilder(
                    animation: _curtainController,
                    builder: (context, _) {
                      final t = MotionTokens.smoothInOut.transform(
                        _curtainController.value,
                      );
                      final showRegisterSide = t >= 0.5;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _ImperialCurtainPainter(
                                progress: t,
                                cardSurface: cardSurface,
                              ),
                            ),
                          ),
                          // Top back-to-welcome affordance (when not adding inside modal)
                          if (!widget.isAddingAccountModal)
                            Positioned(
                              top: 12,
                              left: _isRegister ? null : 12,
                              right: _isRegister ? 12 : null,
                              child: IconButton(
                                tooltip: 'Back to Welcome',
                                onPressed: () =>
                                    setState(() => _showWelcomeHero = true),
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: mutedColor,
                                  size: 20,
                                ),
                              ),
                            ),

                          // Login form (left 51% — strictly clear of diagonal >= 0.54*W)
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: constraints.maxWidth * 0.51,
                            child: IgnorePointer(
                              ignoring: showRegisterSide,
                              child: Opacity(
                                opacity: (1.0 - t * 2).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(-80 * t, 0),
                                  child: _buildLoginForm(
                                    headingColor: headingColor,
                                    inkColor: inkColor,
                                    mutedColor: mutedColor,
                                    isDark: isDark,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Welcome Back! curtain panel (right 37% — inside emerald >= 0.62*W)
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 0,
                            width: constraints.maxWidth * 0.37,
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: (1.0 - t * 2).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(80 * t, 0),
                                  child: _buildEmeraldCopyPanel(
                                    alignRight: true,
                                    badge: 'MY MONEY VAULT',
                                    title: 'Welcome\nBack!',
                                    copy:
                                        'Enter your password to reopen your isolated financial ledger, balances, and investments.',
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Welcome! curtain panel (left 35% in Register mode — inside emerald <= 0.36*W)
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: constraints.maxWidth * 0.35,
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(-80 * (1.0 - t), 0),
                                  child: _buildEmeraldCopyPanel(
                                    alignRight: false,
                                    badge: 'PRIVATE MEMBERSHIP',
                                    title: 'Welcome!',
                                    copy:
                                        'Create your encrypted My Money profile with your personal ledger folder and key-lock protection.',
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Register form (right 53% — starts at 0.47*W, strictly clear of diagonal <= 0.44*W)
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 0,
                            width: constraints.maxWidth * 0.53,
                            child: IgnorePointer(
                              ignoring: !showRegisterSide,
                              child: Opacity(
                                opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(80 * (1.0 - t), 0),
                                  child: _buildRegisterForm(
                                    headingColor: headingColor,
                                    inkColor: inkColor,
                                    mutedColor: mutedColor,
                                    isDark: isDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Reference mobile top gradient bar (height: 5px in Login-Page-3 CSS)
                      Container(
                        height: 6,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_emerald950, _emerald800, _goldMid],
                          ),
                        ),
                      ),
                      if (!widget.isAddingAccountModal)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () =>
                                setState(() => _showWelcomeHero = true),
                            icon: const Icon(Icons.arrow_back_rounded, size: 17),
                            label: const Text('Welcome'),
                          ),
                        ),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 280),
                        crossFadeState: _isRegister
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: _buildLoginForm(
                          headingColor: headingColor,
                          inkColor: inkColor,
                          mutedColor: mutedColor,
                          isDark: isDark,
                        ),
                        secondChild: _buildRegisterForm(
                          headingColor: headingColor,
                          inkColor: inkColor,
                          mutedColor: mutedColor,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildEmeraldCopyPanel({
    required bool alignRight,
    required String badge,
    required String title,
    required String copy,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        alignRight ? 40 : 34,
        24,
        alignRight ? 34 : 40,
        88,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _goldLight.withValues(alpha: 0.38)),
              color: _goldLight.withValues(alpha: 0.08),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.7,
                color: _goldLight,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              fontStyle: FontStyle.italic,
              height: 1.1,
              color: _goldLight,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            copy,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontSize: 13.2,
              height: 1.6,
              color: _alabaster.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm({
    required Color headingColor,
    required Color inkColor,
    required Color mutedColor,
    required bool isDark,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'MEMBER ACCESS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.9,
                color: isDark ? _goldMid : _emerald700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Sign In',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: headingColor,
              ),
            ),
            const SizedBox(height: 18),
            _underlinedField(
              fieldKey: const ValueKey('login_username_field'),
              controller: _loginUsernameCtrl,
              label: 'Username or Email',
              icon: Icons.person_outline_rounded,
              inkColor: inkColor,
              mutedColor: mutedColor,
              isDark: isDark,
            ),
            const SizedBox(height: 16),
            _underlinedField(
              fieldKey: const ValueKey('login_password_field'),
              controller: _loginPasswordCtrl,
              focusNode: _loginPasswordFocus,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              obscure: _hideLoginPw,
              onToggleObscure: () =>
                  setState(() => _hideLoginPw = !_hideLoginPw),
              inkColor: inkColor,
              mutedColor: mutedColor,
              isDark: isDark,
              onSubmitted: (_) => _handleSignIn(),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              _errorPill(_errorMessage!),
            ],
            const SizedBox(height: 22),
            _emeraldGradientButton(
              key: const ValueKey('login_submit_btn'),
              label: _submitting ? 'Signing In...' : 'Sign In',
              onPressed: _submitting ? null : _handleSignIn,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  "Don't have an account?",
                  style: TextStyle(fontSize: 13, color: mutedColor),
                ),
                TextButton(
                  key: const ValueKey('switch_to_register_btn'),
                  onPressed: () => _openAuthMode(true),
                  child: Text(
                    'Sign Up',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isDark ? _goldLight : _emerald700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterForm({
    required Color headingColor,
    required Color inkColor,
    required Color mutedColor,
    required bool isDark,
  }) {
    final dobLabel = _regDob == null
        ? 'Tap to select Date of Birth'
        : '${_regDob!.day.toString().padLeft(2, '0')}/${_regDob!.month.toString().padLeft(2, '0')}/${_regDob!.year}';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 22, 32, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'NEW MEMBERSHIP',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.9,
              color: isDark ? _goldMid : _emerald700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Create Account',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 8),
          _underlinedField(
            fieldKey: const ValueKey('reg_username_field'),
            controller: _regUsernameCtrl,
            label: 'Username',
            icon: Icons.alternate_email_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_fullname_field'),
            controller: _regFullNameCtrl,
            label: 'Full Name',
            icon: Icons.badge_outlined,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_email_field'),
            controller: _regEmailCtrl,
            label: 'Email ID',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 86,
                child: _underlinedField(
                  fieldKey: const ValueKey('reg_age_field'),
                  controller: _regAgeCtrl,
                  label: 'Age',
                  icon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                  inkColor: inkColor,
                  mutedColor: mutedColor,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  key: const ValueKey('reg_dob_picker'),
                  onTap: _pickDob,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      labelText: 'Date of Birth',
                      labelStyle: TextStyle(fontSize: 12.5, color: mutedColor),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: _emerald900.withValues(alpha: isDark ? 0.55 : 0.25),
                          width: 1.4,
                        ),
                      ),
                      suffixIcon: Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: mutedColor,
                      ),
                    ),
                    child: Text(
                      dobLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.2,
                        color: _regDob == null ? mutedColor : inkColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_occupation_field'),
            controller: _regOccupationCtrl,
            label: 'Occupation',
            icon: Icons.work_outline_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_password_field'),
            controller: _regPasswordCtrl,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            obscure: _hideRegPw,
            onToggleObscure: () => setState(() => _hideRegPw = !_hideRegPw),
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_confirm_password_field'),
            controller: _regConfirmPasswordCtrl,
            label: 'Confirm Password',
            icon: Icons.verified_user_outlined,
            obscure: _hideRegConfirmPw,
            onToggleObscure: () =>
                setState(() => _hideRegConfirmPw = !_hideRegConfirmPw),
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_bio_field'),
            controller: _regBioCtrl,
            label: 'Personal Financial Goal / Note (Optional)',
            icon: Icons.edit_note_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            _errorPill(_errorMessage!),
          ],
          const SizedBox(height: 14),
          _emeraldGradientButton(
            key: const ValueKey('reg_submit_btn'),
            label: _submitting ? 'Creating Account...' : 'Create Account',
            onPressed: _submitting ? null : _handleRegister,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Already have an account?',
                style: TextStyle(fontSize: 13, color: mutedColor),
              ),
              TextButton(
                key: const ValueKey('switch_to_login_btn'),
                onPressed: () => _openAuthMode(false),
                child: Text(
                  'Sign In',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? _goldLight : _emerald700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _underlinedField({
    required Key fieldKey,
    required TextEditingController controller,
    FocusNode? focusNode,
    required String label,
    required IconData icon,
    required Color inkColor,
    required Color mutedColor,
    required bool isDark,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    TextInputType? keyboardType,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      keyboardType: keyboardType,
      onSubmitted: onSubmitted,
      style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w500, color: inkColor),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        labelText: label,
        labelStyle: TextStyle(fontSize: 13.5, color: mutedColor),
        floatingLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDark ? _goldLight : _emerald700,
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: _emerald900.withValues(alpha: isDark ? 0.55 : 0.25),
            width: 1.4,
          ),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: isDark ? _goldMid : _emerald700,
            width: 1.8,
          ),
        ),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                onPressed: onToggleObscure,
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: mutedColor,
                ),
              )
            : Icon(icon, size: 18, color: mutedColor),
      ),
    );
  }

  Widget _emeraldGradientButton({
    Key? key,
    required String label,
    IconData? icon,
    required VoidCallback? onPressed,
  }) {
    return Container(
      key: key,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _goldMid.withValues(alpha: 0.65)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_emerald950, _emerald900, _emerald800],
        ),
        boxShadow: [
          BoxShadow(
            color: _emerald950.withValues(alpha: 0.42),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: _goldLight),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: _goldLight,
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

  Widget _errorPill(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: Color(0xFFB91C1C)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB91C1C),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Diagonal animated emerald/gold curtain sweep replicating Login-Page-3's
/// signature split-panel reveal natively on a Flutter Canvas.
class _ImperialCurtainPainter extends CustomPainter {
  final double progress; // 0 = Sign In (curtain on right), 1 = Register (left)
  final Color cardSurface;

  const _ImperialCurtainPainter({
    required this.progress,
    required this.cardSurface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Interpolate diagonal divider cleanly from right half to left half.
    final p = progress.clamp(0.0, 1.0);

    final emeraldPath = Path();
    if (p < 0.5) {
      // Right-anchored emerald curtain sweeping cleanly clear of left 51% Login box
      final sweepXTop = _lerp(size.width * 0.54, -size.width * 0.15, p * 2);
      final sweepXBottom = _lerp(size.width * 0.62, -size.width * 0.05, p * 2);
      emeraldPath
        ..moveTo(sweepXTop, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(sweepXBottom, size.height)
        ..close();
    } else {
      // Left-anchored emerald curtain sweeping back cleanly clear of right 53% Register box
      final t2 = (p - 0.5) * 2;
      final rightTop = _lerp(size.width * 1.15, size.width * 0.45, t2);
      final rightBottom = _lerp(size.width * 1.25, size.width * 0.36, t2);
      emeraldPath
        ..moveTo(0, 0)
        ..lineTo(rightTop, 0)
        ..lineTo(rightBottom, size.height)
        ..lineTo(0, size.height)
        ..close();
    }

    final rect = Offset.zero & size;
    canvas.drawPath(
      emeraldPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF022C22),
            Color(0xFF064E3B),
            Color(0xFF065F46),
          ],
        ).createShader(rect),
    );

    // Subtle warm gold highlight glow inside the emerald panel
    canvas.save();
    canvas.clipPath(emeraldPath);
    canvas.drawCircle(
      Offset(p < 0.5 ? size.width * 0.75 : size.width * 0.25, size.height * 0.28),
      size.width * 0.35,
      Paint()
        ..color = const Color(0xFFF6E6B4).withValues(alpha: 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
    );
    canvas.restore();

    // Crisp gold separator line along the diagonal edge
    canvas.drawPath(
      emeraldPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFF6E6B4).withValues(alpha: 0.72),
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(covariant _ImperialCurtainPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.cardSurface != cardSurface;
}
