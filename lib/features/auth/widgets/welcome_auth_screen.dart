import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/account/widgets/global_account_avatar.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/auth/models/age_calculator.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/phone_link_dialog.dart';
import 'package:mymoney/features/auth/widgets/reset_password_screen.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

enum AuthInitialMode { welcome, login, register }

/// Welcome + Imperial Emerald Login & Registration flow adapted natively from
/// `code-and-craft-dev/Login-Page-3`, matching MyMoney light/dark surfaces.
class WelcomeAuthScreen extends StatefulWidget {
  final AuthService authService;
  final AuthInitialMode initialMode;
  final bool isAddingAccountModal;
  final VoidCallback? onAuthCompleted;
  final OtpDeliveryGateway? otpGateway;
  final AppLockService? appLockService;

  const WelcomeAuthScreen({
    super.key,
    required this.authService,
    this.initialMode = AuthInitialMode.welcome,
    this.isAddingAccountModal = false,
    this.onAuthCompleted,
    this.otpGateway,
    this.appLockService,
  });

  @override
  State<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends State<WelcomeAuthScreen>
    with TickerProviderStateMixin {
  late bool _showWelcomeHero;
  late bool _isRegister;
  late final AnimationController _curtainController;
  late final AnimationController _authModeController;
  bool _initialAuthAnimationStarted = false;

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
  bool _termsAccepted = false;
  bool _hideRegPw = true;
  bool _hideRegConfirmPw = true;

  bool _submitting = false;
  String? _errorMessage;
  bool _showTryOtherWays = false;
  bool _tryOtherWaysExpanded = false;
  bool _passkeyAvailable = false;
  bool _rememberedPasskeyAvailable = false;

  AppLockService get _appLockService =>
      widget.appLockService ?? AppLockService.instance;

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
      duration: const Duration(milliseconds: 360),
      value: _isRegister ? 1.0 : 0.0,
    );
    _authModeController = AnimationController(
      vsync: this,
      duration: MotionTokens.normal,
    );
    if (!widget.isAddingAccountModal &&
        widget.authService.rememberedAccount != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshRememberedPasskeyAvailability();
      });
    }
  }

  Future<void> _refreshRememberedPasskeyAvailability() async {
    final remembered = widget.authService.rememberedAccount;
    if (remembered == null) {
      if (mounted && _rememberedPasskeyAvailable) {
        setState(() => _rememberedPasskeyAvailable = false);
      }
      return;
    }
    final available = await widget.authService.isPasskeyAvailableFor(
      usernameOrEmail: remembered.username,
      appLockService: _appLockService,
    );
    if (!mounted) return;
    setState(() => _rememberedPasskeyAvailable = available);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialAuthAnimationStarted) return;
    _initialAuthAnimationStarted = true;
    if (MotionTokens.reducedMotion(context)) {
      _authModeController.value = 1.0;
    } else {
      _authModeController.forward();
    }
  }

  @override
  void dispose() {
    _curtainController.dispose();
    _authModeController.dispose();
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
      _showTryOtherWays = false;
      _tryOtherWaysExpanded = false;
    });
    if (reduced) {
      _authModeController.value = 1.0;
    } else {
      _authModeController.forward(from: 0.0);
    }
    if (reduced) {
      _curtainController.value = register ? 1.0 : 0.0;
    } else if (register) {
      _curtainController.forward();
    } else {
      _curtainController.reverse();
    }
  }

  void _showWelcome() {
    setState(() => _showWelcomeHero = true);
    if (MotionTokens.reducedMotion(context)) {
      _authModeController.value = 1.0;
    } else {
      _authModeController.forward(from: 0.0);
    }
  }

  Future<void> _handleAuthBack() async {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      await navigator.maybePop();
      return;
    }
    if (!mounted) return;
    _showWelcome();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    var lastEligibleDate = DateTime(now.year - 10, now.month, now.day);
    if ((calculateAge(lastEligibleDate, asOf: now) ?? 0) < 10) {
      lastEligibleDate = lastEligibleDate.subtract(const Duration(days: 1));
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _regDob ?? DateTime(now.year - 22, 1, 1),
      firstDate: DateTime(1920),
      lastDate: lastEligibleDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _regDob = picked;
      _regAgeCtrl.text = calculateAge(picked)?.toString() ?? '';
    });
  }

  Future<void> _handleSignIn() async {
    final localizations = AppLocalizations.of(context);
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    final legacyDatabaseCheck = widget.authService
        .hasPendingLegacyDatabase()
        .catchError((_) => false);
    try {
      try {
        await widget.authService.signIn(
          username: _loginUsernameCtrl.text,
          password: _loginPasswordCtrl.text,
          notify: false,
          deferCloudMaintenance: true,
        );
      } on EmailVerificationRequiredException catch (error) {
        final verified = await _verifyEmail(error.account, notify: false);
        if (!verified) return;
      }
      if (!mounted) return;

      if (await legacyDatabaseCheck) {
        if (!mounted) return;
        await showLegacyDataMigrationDialog(
          context: context,
          authService: widget.authService,
        );
      }

      if (!mounted) return;
      widget.authService.notifyAuthListeners();
      if (!mounted) return;
      if (widget.isAddingAccountModal) {
        Navigator.of(context).pop(true);
      } else {
        widget.onAuthCompleted?.call();
      }
      widget.authService.runDeferredCloudMaintenance();
    } on AuthException catch (e) {
      final hasPasskey = await widget.authService.isPasskeyAvailableFor(
        usernameOrEmail: _loginUsernameCtrl.text,
        appLockService: _appLockService,
      );
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _showTryOtherWays = true;
          _passkeyAvailable = hasPasskey;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = localizations.authSignInFailure(e.toString()),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _toggleTryOtherWays() async {
    if (_tryOtherWaysExpanded) {
      setState(() => _tryOtherWaysExpanded = false);
      return;
    }
    final hasPasskey = await widget.authService.isPasskeyAvailableFor(
      usernameOrEmail: _loginUsernameCtrl.text,
      appLockService: _appLockService,
    );
    if (!mounted) return;
    setState(() {
      _passkeyAvailable = hasPasskey;
      _tryOtherWaysExpanded = true;
    });
  }

  Future<void> _handlePasskeySignIn() async {
    final localizations = AppLocalizations.of(context);
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    final legacyDatabaseCheck = widget.authService
        .hasPendingLegacyDatabase()
        .catchError((_) => false);
    try {
      await widget.authService.signInWithPasskey(
        usernameOrEmail: _loginUsernameCtrl.text,
        appLockService: _appLockService,
        notify: false,
        deferCloudMaintenance: true,
      );
      if (!mounted) return;

      if (await legacyDatabaseCheck) {
        if (!mounted) return;
        await showLegacyDataMigrationDialog(
          context: context,
          authService: widget.authService,
        );
      }

      if (!mounted) return;
      widget.authService.notifyAuthListeners();
      if (!mounted) return;
      if (widget.isAddingAccountModal) {
        Navigator.of(context).pop(true);
      } else {
        widget.onAuthCompleted?.call();
      }
      widget.authService.runDeferredCloudMaintenance();
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = localizations.authPasskeySignInFailure(
            e.toString(),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool> _verifyEmail(UserAccount account, {bool notify = true}) async {
    OtpVerificationResult? captured;
    final verified = await launchPhoneOrEmailOtpScreen(
      context: context,
      account: account,
      mode: OtpChannelMode.verifyEmail,
      gateway: widget.otpGateway,
      onVerifiedResult: (result) => captured = result,
    );
    if (!verified) {
      await widget.authService.cancelEmailVerification(
        account.id,
        notify: false,
      );
      if (mounted) {
        setState(
          () =>
              _errorMessage = AppLocalizations.of(context)
                  .authEmailVerificationRequired,
        );
      }
      return false;
    }
    await widget.authService.markEmailVerified(
      accountId: account.id,
      cloudUserId: captured?.cloudUserId,
      accessToken: captured?.accessToken,
      refreshToken: captured?.refreshToken,
      emailConfirmedAt: captured?.emailConfirmedAt,
      notify: notify,
    );
    return true;
  }

  Future<void> _handleRegister() async {
    final localizations = AppLocalizations.of(context);
    if (_submitting) return;
    if (!_termsAccepted) {
      setState(() => _errorMessage = localizations.authAcceptTermsError);
      return;
    }
    final pw = _regPasswordCtrl.text;
    final confirm = _regConfirmPasswordCtrl.text;
    if (pw != confirm) {
      setState(() => _errorMessage = localizations.authPasswordsDoNotMatch);
      return;
    }

    final age = calculateAge(_regDob);
    if (_regDob != null && (age == null || age < 10 || age > 120)) {
      setState(() => _errorMessage = localizations.authValidDateOfBirthError);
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
        dateOfBirth: _regDob,
        occupation: _regOccupationCtrl.text,
        bioOrNotes: _regBioCtrl.text,
        termsVersion: TermsAndConditionsScreen.version,
        termsAcceptedAt: DateTime.now(),
        notify: false,
      );
      if (!mounted) return;

      // Email and phone verification are independent. Do not suppress email
      // OTP delivery merely because the user completed phone verification.
      if (!await _verifyEmail(account, notify: false)) return;
      if (!mounted) return;
      final refreshedAccount = widget.authService.currentAccount ?? account;
      if (await widget.authService.hasPendingLegacyDatabase()) {
        if (!mounted) return;
        await showLegacyDataMigrationDialog(
          context: context,
          authService: widget.authService,
        );
      }
      if (!mounted) return;
      if (!refreshedAccount.phoneVerified && !refreshedAccount.hasPhone) {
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
      if (mounted) {
        setState(
          () => _errorMessage = localizations.authAccountCreationFailure(
            e.toString(),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;
    final canvasBg = theme.scaffoldBackgroundColor;
    final cardSurface = theme.colorScheme.surface;
    final headingColor = theme.colorScheme.onSurface;
    final inkColor = theme.colorScheme.onSurface;
    final mutedColor = theme.colorScheme.onSurfaceVariant;

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: canvasBg,
        appBar: widget.isAddingAccountModal
            ? AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  tooltip: AppLocalizations.of(context).authCloseAccountForm,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                title: Text(
                  _isRegister
                      ? AppLocalizations.of(context).authCreateAnotherAccount
                      : AppLocalizations.of(context).authAddExistingAccount,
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
                  accent.withValues(alpha: isDark ? 0.08 : 0.06),
                  canvasBg,
                  accent.withValues(alpha: isDark ? 0.14 : 0.04),
                ],
              ),
            ),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _authModeController,
                        child: _showWelcomeHero
                            ? _buildWelcomeLandingCard(
                                cardSurface: cardSurface,
                                headingColor: headingColor,
                                inkColor: inkColor,
                                mutedColor: mutedColor,
                                isDark: isDark,
                              )
                            : _buildImperialAuthShell(
                                cardSurface: cardSurface,
                                headingColor: headingColor,
                                inkColor: inkColor,
                                mutedColor: mutedColor,
                                isDark: isDark,
                              ),
                        builder: (context, child) {
                          final progress = MotionTokens.easeOut.transform(
                            _authModeController.value,
                          );
                          return Opacity(
                            key: const ValueKey('auth_mode_transition_opacity'),
                            opacity: progress,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - progress)),
                              child: child,
                            ),
                          );
                        },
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
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final surface = theme.colorScheme.surface;
    return Container(
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.24)!,
            accent.withValues(alpha: 0.78),
            Color.lerp(accent, surface, isDark ? 0.3 : 0.56)!,
            accent.withValues(alpha: 0.72),
          ],
        ),
        boxShadow: kIsWeb
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: isDark ? 0.34 : 0.16),
                  blurRadius: 44,
                  offset: const Offset(0, 20),
                ),
                BoxShadow(
                  color: accent.withValues(alpha: 0.1),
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
            final localizations = AppLocalizations.of(context);
            final theme = Theme.of(context);
            final accent = theme.colorScheme.primary;
            final onAccent = theme.colorScheme.onPrimary;
            final isWide = constraints.maxWidth >= 680;
            final leftHero = Container(
              padding: const EdgeInsets.all(34),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(accent, Colors.black, 0.3)!,
                    accent,
                    Color.lerp(accent, theme.colorScheme.surface, 0.18)!,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: MyMoneyLogo.brandEmeraldOnDark.withValues(
                          alpha: 0.45,
                        ),
                      ),
                      color: MyMoneyLogo.brandEmerald,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MyMoneyLogo(
                          size: 16,
                          borderRadiusRatio: 0.28,
                          showBorderOnDark: false,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'MyMoney',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    localizations.authWelcomeHeroTitle,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.6,
                      color: onAccent,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    localizations.authWelcomeHeroDescription,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: onAccent.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _heroChip(
                        context,
                        Icons.account_balance_wallet_outlined,
                        localizations.authCashCardUpi,
                      ),
                      _heroChip(
                        context,
                        Icons.key_rounded,
                        localizations.authKeyLockTwoFactor,
                      ),
                      _heroChip(
                        context,
                        Icons.folder_special_outlined,
                        localizations.authPerUserVaults,
                      ),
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
                    localizations.authGetStarted,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    localizations.authChooseHowToEnter,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    localizations.authChooseHowToEnterDescription,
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
                      label: localizations.authUnlockRememberedAccount(
                        widget.authService.rememberedAccount!.username,
                      ),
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
                        foregroundColor: accent,
                        side: BorderSide(color: accent.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                      label: Text(
                        localizations.authSwitchAccountAnotherUser,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ] else
                    _emeraldGradientButton(
                      key: const ValueKey('welcome_login_btn'),
                      label: localizations.authLoginExistingAccount,
                      icon: Icons.login_rounded,
                      onPressed: () => _openAuthMode(false),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const ValueKey('welcome_signup_btn'),
                    onPressed: () => _openAuthMode(true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      foregroundColor: accent,
                      side: BorderSide(
                        color: accent.withValues(alpha: 0.55),
                        width: 1.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                    label: Text(
                      localizations.authCreateNewAccount,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  if (existingAccounts.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      localizations.authLocalProfilesDevice,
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
                          avatar: UserAccountAvatar(
                            account: acc,
                            radius: 12,
                            backgroundColor: accent,
                            foregroundColor: theme.colorScheme.onPrimary,
                            fontSize: 10.5,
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
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: accent,
            child: Text(
              remembered.initials,
              style: TextStyle(
                color: theme.colorScheme.onPrimary,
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
                  localizations.authLastSignedIn(remembered.fullName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: inkColor,
                  ),
                ),
                Text(
                  localizations.authPasswordRequiredOnLaunch(
                    remembered.username,
                  ),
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

  Widget _heroChip(BuildContext context, IconData icon, String label) {
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: onAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: onAccent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: onAccent),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: onAccent,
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
        final localizations = AppLocalizations.of(context);
        final accent = Theme.of(context).colorScheme.primary;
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
            duration: MotionTokens.resolveDuration(context, MotionTokens.fast),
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
                                accent: Theme.of(context).colorScheme.primary,
                                reduceEffects: MediaQuery.disableAnimationsOf(
                                  context,
                                ),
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
                                    badge: localizations.authMoneyMadeClear,
                                    title: localizations.authWelcomeBack,
                                    copy: localizations
                                        .authWelcomeBackDescription,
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
                                    badge: localizations.authYourMoneyYourWay,
                                    title: localizations.authWelcomeRegister,
                                    copy: localizations
                                        .authWelcomeRegisterDescription,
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
                          if (!widget.isAddingAccountModal)
                            Positioned(
                              top: 12,
                              left: _isRegister ? null : 12,
                              right: _isRegister ? 12 : null,
                              child: IconButton(
                                tooltip: localizations.authBackToWelcome,
                                onPressed: _handleAuthBack,
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: mutedColor,
                                  size: 20,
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
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color.lerp(accent, Colors.black, 0.3)!,
                              accent,
                              Color.lerp(accent, Colors.white, 0.25)!,
                            ],
                          ),
                        ),
                      ),
                      if (!widget.isAddingAccountModal)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _handleAuthBack,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                            ),
                            label: Text(
                              AppLocalizations.of(context).authWelcome,
                            ),
                          ),
                        ),
                      AnimatedCrossFade(
                        duration: MotionTokens.resolveDuration(
                          context,
                          MotionTokens.fast,
                        ),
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
    final theme = Theme.of(context);
    final onAccent = theme.colorScheme.onPrimary;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        alignRight ? 40 : 34,
        24,
        alignRight ? 34 : 40,
        88,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: alignRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: onAccent.withValues(alpha: 0.38)),
              color: onAccent.withValues(alpha: 0.08),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.7,
                color: onAccent,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              fontStyle: FontStyle.italic,
              height: 1.1,
              color: onAccent,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            copy,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontSize: 13.2,
              height: 1.6,
              color: onAccent.withValues(alpha: 0.88),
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
    final localizations = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              localizations.authMemberAccess,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.9,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              localizations.authSignIn,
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
              label: localizations.authUsernameOrEmail,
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
              label: localizations.authPassword,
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
              label: _submitting
                  ? localizations.authSigningIn
                  : localizations.authSignIn,
              onPressed: _submitting ? null : _handleSignIn,
            ),
            if (!widget.isAddingAccountModal &&
                _rememberedPasskeyAvailable &&
                AppRemoteConfig.instance.passkeyLoginEnabled) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('remembered_passkey_signin_btn'),
                  onPressed: _submitting ? null : _handlePasskeySignIn,
                  icon: const Icon(Icons.fingerprint_rounded, size: 20),
                  label: Text(
                    localizations.authSignInWithPasskey,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
            if (_showTryOtherWays) ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const ValueKey('try_other_ways_btn'),
                  onPressed: _submitting ? null : _toggleTryOtherWays,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        localizations.authTryOtherWays,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _tryOtherWaysExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_tryOtherWaysExpanded) ...[
                const SizedBox(height: 4),
                Material(
                  key: const ValueKey('try_other_ways_panel'),
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: isDark ? 0.10 : 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: 0.22),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        key: const ValueKey('forgot_password_btn'),
                        dense: true,
                        leading: Icon(
                          Icons.lock_reset_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 20,
                        ),
                        title: Text(
                          localizations.authForgotPassword,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ResetPasswordScreen(
                              authService: widget.authService,
                            ),
                          ),
                        ),
                      ),
                      if (_passkeyAvailable &&
                          AppRemoteConfig.instance.passkeyLoginEnabled) ...[
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: Theme.of(context).colorScheme.primary
                              .withValues(alpha: 0.14),
                        ),
                        ListTile(
                          key: const ValueKey('passkey_login_btn'),
                          dense: true,
                          leading: Icon(
                            Icons.fingerprint_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 20,
                          ),
                          title: Text(
                            localizations.authLoginUsingPasskey,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                          ),
                          onTap: _submitting ? null : _handlePasskeySignIn,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ],
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  localizations.authDontHaveAccount,
                  style: TextStyle(fontSize: 13, color: mutedColor),
                ),
                TextButton(
                  key: const ValueKey('switch_to_register_btn'),
                  onPressed: () => _openAuthMode(true),
                  child: Text(
                    localizations.authSignUp,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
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
    final localizations = AppLocalizations.of(context);
    final dobLabel = _regDob == null
        ? localizations.authTapToSelectDateOfBirth
        : '${_regDob!.day.toString().padLeft(2, '0')}/${_regDob!.month.toString().padLeft(2, '0')}/${_regDob!.year}';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 22, 32, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            localizations.authNewMembership,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.9,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            localizations.authCreateAccount,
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
            label: localizations.authUsername,
            icon: Icons.alternate_email_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_fullname_field'),
            controller: _regFullNameCtrl,
            label: localizations.fullNameLabel,
            icon: Icons.badge_outlined,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_email_field'),
            controller: _regEmailCtrl,
            label: localizations.emailIdLabel,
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
                  label: localizations.ageLabel,
                  icon: Icons.cake_outlined,
                  readOnly: true,
                  hintText: '—',
                  helperText: localizations.authAgeCalculatedFromDob,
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
                      labelText: localizations.authDateOfBirth,
                      labelStyle: TextStyle(fontSize: 12.5, color: mutedColor),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary
                              .withValues(alpha: isDark ? 0.55 : 0.25),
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
            label: localizations.occupationLabel,
            icon: Icons.work_outline_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 6),
          _underlinedField(
            fieldKey: const ValueKey('reg_password_field'),
            controller: _regPasswordCtrl,
            label: localizations.authPassword,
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
            label: localizations.authConfirmPassword,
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
            label: localizations.authGoalNotesOptional,
            icon: Icons.edit_note_rounded,
            inkColor: inkColor,
            mutedColor: mutedColor,
            isDark: isDark,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                key: const ValueKey('reg_terms_checkbox'),
                value: _termsAccepted,
                onChanged: (value) => setState(() {
                  _termsAccepted = value ?? false;
                  if (_termsAccepted) _errorMessage = null;
                }),
              ),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(localizations.authTermsAgreementIntro),
                    TextButton(
                      key: const ValueKey('reg_terms_link'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TermsAndConditionsScreen(),
                        ),
                      ),
                      child: Text(localizations.authTermsAndConditions),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            _errorPill(_errorMessage!),
          ],
          const SizedBox(height: 14),
          _emeraldGradientButton(
            key: const ValueKey('reg_submit_btn'),
            label: _submitting
                ? localizations.authCreatingAccount
                : localizations.authCreateAccount,
            onPressed: _submitting ? null : _handleRegister,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                localizations.authAlreadyHaveAccount,
                style: TextStyle(fontSize: 13, color: mutedColor),
              ),
              TextButton(
                key: const ValueKey('switch_to_login_btn'),
                onPressed: () => _openAuthMode(false),
                child: Text(
                  localizations.authSignIn,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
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
    bool readOnly = false,
    String? hintText,
    String? helperText,
    VoidCallback? onToggleObscure,
    TextInputType? keyboardType,
    ValueChanged<String>? onSubmitted,
  }) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      readOnly: readOnly,
      enableInteractiveSelection: !readOnly,
      keyboardType: keyboardType,
      onSubmitted: onSubmitted,
      style: TextStyle(
        fontSize: 13.8,
        fontWeight: FontWeight.w500,
        color: inkColor,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        labelText: label,
        hintText: hintText,
        helperText: helperText,
        helperStyle: TextStyle(fontSize: 10.5, color: mutedColor),
        labelStyle: TextStyle(fontSize: 13.5, color: mutedColor),
        floatingLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withValues(
              alpha: isDark ? 0.55 : 0.4,
            ),
            width: 1.4,
          ),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: accent, width: 1.8),
        ),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                tooltip: obscure
                    ? localizations.authShowPassword
                    : localizations.authHidePassword,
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
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final onAccent = theme.colorScheme.onPrimary;
    return Container(
      key: key,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.62)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.black, 0.24)!,
            accent,
            Color.lerp(accent, theme.colorScheme.surface, 0.16)!,
          ],
        ),
        boxShadow: kIsWeb
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.34),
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
                    Icon(icon, size: 18, color: onAccent),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: onAccent,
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
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: Color(0xFFB91C1C),
          ),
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
  final Color accent;
  final bool reduceEffects;

  const _ImperialCurtainPainter({
    required this.progress,
    required this.cardSurface,
    required this.accent,
    this.reduceEffects = false,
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
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.black, 0.3)!,
            accent,
            Color.lerp(accent, cardSurface, 0.18)!,
          ],
        ).createShader(rect),
    );

    // Subtle accent glow inside the themed panel
    if (!reduceEffects) {
      canvas.save();
      canvas.clipPath(emeraldPath);
      canvas.drawCircle(
        Offset(
          p < 0.5 ? size.width * 0.75 : size.width * 0.25,
          size.height * 0.28,
        ),
        size.width * 0.35,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.07)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
      );
      canvas.restore();
    }

    // Crisp accent separator line along the diagonal edge
    canvas.drawPath(
      emeraldPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Color.lerp(
          accent,
          Colors.white,
          0.45,
        )!.withValues(alpha: 0.72),
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(covariant _ImperialCurtainPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.cardSurface != cardSurface ||
      oldDelegate.accent != accent ||
      oldDelegate.reduceEffects != reduceEffects;
}
