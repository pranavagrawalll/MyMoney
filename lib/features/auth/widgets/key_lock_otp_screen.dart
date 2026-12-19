import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/key_lock_painters.dart';

enum _OtpVisualPhase {
  entering,
  verifying,
  error,
  success,
}

/// Animated 6-Digit Key-Cut & Pin-Tumbler Padlock OTP verification screen
/// supporting both `verifyPhone` and `verifyEmail` modes.
class KeyLockOtpScreen extends StatefulWidget {
  final OtpChannelMode mode;
  final String destination;
  final String maskedDestination;
  final OtpDeliveryGateway gateway;
  final bool autoSubmitOnSixthDigit;
  final String? titleOverride;

  const KeyLockOtpScreen({
    super.key,
    required this.mode,
    required this.destination,
    required this.maskedDestination,
    required this.gateway,
    this.autoSubmitOnSixthDigit = true,
    this.titleOverride,
  });

  @override
  State<KeyLockOtpScreen> createState() => _KeyLockOtpScreenState();
}

class _KeyLockOtpScreenState extends State<KeyLockOtpScreen>
    with TickerProviderStateMixin {
  static const List<double> _slotRatios = [0.10, 0.25, 0.40, 0.55, 0.70, 0.85];

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  OtpChallenge? _challenge;
  _OtpVisualPhase _phase = _OtpVisualPhase.entering;
  String? _statusMessage;
  int _resendRemainingSeconds = 0;
  bool _isResending = false;
  bool _showDemoBanner = true;

  Timer? _resendTimer;
  Timer? _autoFillTimer;
  Timer? _retryResetTimer;
  Timer? _verifyStepTimer;

  // Individual animated notch depths for the 6 teeth on the golden key.
  final List<double> _notchValues = List.filled(6, 0.0);
  final List<double> _notchTargets = List.filled(6, 0.0);
  late final AnimationController _notchTicker;
  late final AnimationController _beamController;
  late final AnimationController _pinTestController;
  late final AnimationController _shakeController;
  late final AnimationController _unlockController;
  late final AnimationController _sealController;

  int? _activeBeamIndex;
  String _prevCode = '';

  @override
  void initState() {
    super.initState();
    _notchTicker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        var needsUpdate = false;
        for (var i = 0; i < 6; i++) {
          final target = _notchTargets[i];
          final current = _notchValues[i];
          final next = current + (target - current) * 0.35;
          if ((next - current).abs() > 0.002) {
            _notchValues[i] = next;
            needsUpdate = true;
          } else if (current != target) {
            _notchValues[i] = target;
            needsUpdate = true;
          }
        }
        if (needsUpdate && mounted) setState(() {});
      });

    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _pinTestController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _unlockController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _sealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _sendInitialChallenge();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _autoFillTimer?.cancel();
    _retryResetTimer?.cancel();
    _verifyStepTimer?.cancel();
    _inputController.dispose();
    _inputFocusNode.dispose();
    _notchTicker.dispose();
    _beamController.dispose();
    _pinTestController.dispose();
    _shakeController.dispose();
    _unlockController.dispose();
    _sealController.dispose();
    super.dispose();
  }

  Future<void> _sendInitialChallenge() async {
    final challenge = await widget.gateway.sendCode(
      mode: widget.mode,
      destination: widget.destination,
    );
    if (!mounted) return;
    setState(() {
      _challenge = challenge;
      _showDemoBanner = true;
      _startResendCooldown(challenge.nextResendAt);
    });
  }

  void _startResendCooldown(DateTime nextResendAt) {
    _resendTimer?.cancel();
    final diff = nextResendAt.difference(DateTime.now()).inSeconds;
    _resendRemainingSeconds = diff > 0 ? diff : 0;
    if (_resendRemainingSeconds <= 0) return;

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_resendRemainingSeconds <= 1) {
          _resendRemainingSeconds = 0;
          timer.cancel();
        } else {
          _resendRemainingSeconds--;
        }
      });
    });
  }

  void _onCodeChanged(String raw) {
    if (_phase == _OtpVisualPhase.verifying || _phase == _OtpVisualPhase.success) {
      return;
    }

    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final clamped = digitsOnly.length > 6 ? digitsOnly.substring(0, 6) : digitsOnly;
    if (_inputController.text != clamped) {
      _inputController.value = TextEditingValue(
        text: clamped,
        selection: TextSelection.collapsed(offset: clamped.length),
      );
    }

    final reduced = MotionTokens.reducedMotion(context);
    var changedIdx = -1;
    for (var i = 0; i < 6; i++) {
      final d = i < clamped.length ? clamped[i] : '';
      final prevD = i < _prevCode.length ? _prevCode[i] : '';
      final target = otpDigitNotchDepth(d);
      _notchTargets[i] = target;
      if (reduced) {
        _notchValues[i] = target;
      }
      if (d.isNotEmpty && d != prevD) {
        changedIdx = i;
      }
    }

    if (changedIdx != -1 && !reduced) {
      _activeBeamIndex = changedIdx;
      _beamController.forward(from: 0.0);
    }

    if (reduced) {
      setState(() {});
    } else {
      _notchTicker.forward(from: 0.0);
    }

    if (_phase == _OtpVisualPhase.error && clamped != _prevCode) {
      setState(() {
        _phase = _OtpVisualPhase.entering;
      });
    }

    _prevCode = clamped;

    if (clamped.length == 6 && widget.autoSubmitOnSixthDigit) {
      _submitCode();
    } else {
      setState(() {});
    }
  }

  void _fillFromDemoBanner() {
    final code = _challenge?.code;
    if (code == null ||
        code.length != 6 ||
        _phase == _OtpVisualPhase.verifying ||
        _phase == _OtpVisualPhase.success) {
      return;
    }
    _autoFillTimer?.cancel();
    _retryResetTimer?.cancel();
    _inputController.clear();
    _prevCode = '';
    for (var i = 0; i < 6; i++) {
      _notchTargets[i] = 0.0;
    }
    setState(() {
      _phase = _OtpVisualPhase.entering;
    });

    if (MotionTokens.reducedMotion(context)) {
      _onCodeChanged(code);
      return;
    }

    var idx = 0;
    _autoFillTimer = Timer.periodic(const Duration(milliseconds: 95), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      idx++;
      _onCodeChanged(code.substring(0, idx));
      if (idx >= 6) {
        timer.cancel();
      }
    });
  }

  Future<void> _submitCode() async {
    final challenge = _challenge;
    final entered = _inputController.text.trim();
    if (challenge == null ||
        entered.length < 6 ||
        _phase == _OtpVisualPhase.verifying ||
        _phase == _OtpVisualPhase.success) {
      return;
    }

    _retryResetTimer?.cancel();
    final reduced = MotionTokens.reducedMotion(context);

    setState(() {
      _phase = _OtpVisualPhase.verifying;
      _statusMessage = 'The pins are testing your key...';
    });

    if (!reduced) {
      unawaited(_pinTestController.forward(from: 0.0));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
    } else {
      _pinTestController.value = 1.0;
    }

    final result = await widget.gateway.verifyCode(
      challenge: challenge,
      enteredCode: entered,
    );
    if (!mounted) return;

    _challenge = challenge.copyWith(attemptsRemaining: result.attemptsRemaining);

    if (result.success) {
      setState(() {
        _statusMessage = 'Perfect fit · signed in securely';
      });
      if (!reduced) {
        await _unlockController.forward(from: 0.0);
        if (!mounted) return;
        await Future<void>.delayed(const Duration(milliseconds: 140));
        if (!mounted) return;
      } else {
        _unlockController.value = 1.0;
      }
      setState(() {
        _phase = _OtpVisualPhase.success;
        _showDemoBanner = false;
      });
      if (!reduced) {
        unawaited(_sealController.forward(from: 0.0));
      } else {
        _sealController.value = 1.0;
      }
      return;
    }

    // Wrong code: red shake on padlock & clear boxes/notches cleanly for retry.
    setState(() {
      _phase = _OtpVisualPhase.error;
      _statusMessage = result.message;
    });
    if (!reduced) {
      unawaited(_shakeController.forward(from: 0.0));
    }
    _retryResetTimer = Timer(
      Duration(milliseconds: reduced ? 10 : 650),
      () {
        if (!mounted || _phase != _OtpVisualPhase.error) return;
        _inputController.clear();
        _prevCode = '';
        for (var i = 0; i < 6; i++) {
          _notchTargets[i] = 0.0;
          if (reduced) _notchValues[i] = 0.0;
        }
        if (!reduced) _notchTicker.forward(from: 0.0);
        setState(() {});
        _inputFocusNode.requestFocus();
      },
    );
  }

  Future<void> _handleResend() async {
    if (_resendRemainingSeconds > 0 || _isResending || _challenge == null) return;
    setState(() => _isResending = true);
    try {
      final refreshed = await widget.gateway.resendCode(_challenge!);
      if (!mounted) return;
      _retryResetTimer?.cancel();
      _inputController.clear();
      _prevCode = '';
      for (var i = 0; i < 6; i++) {
        _notchTargets[i] = 0.0;
        _notchValues[i] = 0.0;
      }
      setState(() {
        _challenge = refreshed;
        _phase = _OtpVisualPhase.entering;
        _statusMessage = 'A fresh 6-digit code was sent.';
        _showDemoBanner = true;
      });
      _startResendCooldown(refreshed.nextResendAt);
      _inputFocusNode.requestFocus();
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent = const Color(0xFF5B6DF6);
    final cardBg = isDark ? const Color(0xFF141820) : Colors.white;
    final outerBg = isDark ? const Color(0xFF0A0D13) : const Color(0xFFDCE7FB);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE2E8F0);
    final codeText = _inputController.text;

    final shakeOffset = _phase == _OtpVisualPhase.error
        ? math.sin(_shakeController.value * math.pi * 6) *
              (1.0 - _shakeController.value) *
              9.0
        : 0.0;

    return Scaffold(
      backgroundColor: outerBg,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 76, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.10),
                          blurRadius: 34,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => Navigator.of(context).pop(false),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        // Two-step sign-in badge pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 15,
                                color: theme.colorScheme.onSurface,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Two-step sign-in',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _headlineText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _subtitleText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Interactive stage: Boxes + Key OR Padlock OR Verified Seal
                        Transform.translate(
                          offset: Offset(shakeOffset, 0),
                          child: _buildStageContent(
                            context: context,
                            codeText: codeText,
                            isDark: isDark,
                            primaryAccent: primaryAccent,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Status / Hint caption
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _statusIcon,
                              size: 16,
                              color: _statusColor(theme, primaryAccent),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _captionText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: _phase == _OtpVisualPhase.error
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _phase == _OtpVisualPhase.error
                                      ? const Color(0xFFB91C1C)
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Action CTA button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: _buildPrimaryButton(
                            primaryAccent: primaryAccent,
                            codeLength: codeText.length,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Resend code footer
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              "Didn't get it? ",
                              style: TextStyle(
                                fontSize: 12.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            GestureDetector(
                              onTap: _resendRemainingSeconds == 0 && !_isResending
                                  ? _handleResend
                                  : null,
                              child: Text(
                                _resendRemainingSeconds > 0
                                    ? 'Resend in ${_resendRemainingSeconds}s'
                                    : 'Resend code',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _resendRemainingSeconds > 0
                                      ? theme.colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.5)
                                      : primaryAccent,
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

            // Slide-down simulated SMS / Email notification banner with Fill CTA
            if (_challenge != null)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: MotionTokens.easeOut,
                top: _showDemoBanner ? 10 : -120,
                left: 16,
                right: 16,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Material(
                      color: isDark ? const Color(0xFF1E2430) : Colors.white,
                      elevation: 10,
                      shadowColor: Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF0A0F14),
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Color(0xFFF6E6B4),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        widget.mode == OtpChannelMode.verifyPhone
                                            ? 'MESSAGE'
                                            : 'EMAIL',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.7,
                                          color:
                                              theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        'now',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color:
                                              theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: _challenge!.code,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const TextSpan(
                                          text:
                                              ' is your My Money sign-in code. Don’t share it.',
                                        ),
                                      ],
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton(
                              onPressed: _fillFromDemoBanner,
                              style: FilledButton.styleFrom(
                                backgroundColor: primaryAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                minimumSize: const Size(0, 34),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'Fill',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageContent({
    required BuildContext context,
    required String codeText,
    required bool isDark,
    required Color primaryAccent,
  }) {
    if (_phase == _OtpVisualPhase.success) {
      return SizedBox(
        height: 240,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: OtpConfettiPainter(progress: _sealController.value),
              ),
            ),
            SizedBox(
              width: 190,
              height: 190,
              child: CustomPaint(
                painter: VerifiedSealPainter(progress: _sealController.value),
              ),
            ),
          ],
        ),
      );
    }

    if (_phase == _OtpVisualPhase.verifying) {
      final digits = List<String>.generate(
        6,
        (i) => i < codeText.length ? codeText[i] : '',
      );
      return SizedBox(
        height: 220,
        width: double.infinity,
        child: CustomPaint(
          painter: CutawayPadlockPainter(
            digits: digits,
            testProgress: _pinTestController.value,
            unlockProgress: _unlockController.value,
            isSuccess: _unlockController.value > 0.1,
          ),
        ),
      );
    }

    final isErr = _phase == _OtpVisualPhase.error;
    final beamStrength = _beamController.isAnimating
        ? math.sin(_beamController.value * math.pi)
        : 0.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _inputFocusNode.requestFocus(),
      child: SizedBox(
        height: 215,
        child: Stack(
          children: [
            // Hidden input backing keyboard / paste / widget test input.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 66,
              child: Opacity(
                opacity: 0.01,
                child: TextField(
                  key: const ValueKey('otp_hidden_input'),
                  controller: _inputController,
                  focusNode: _inputFocusNode,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                  onChanged: _onCodeChanged,
                ),
              ),
            ),
            Column(
              children: [
                // 6 rounded digit boxes
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) {
                    final hasChar = i < codeText.length;
                    final digit = hasChar ? codeText[i] : '';
                    final isCurrentSlot =
                        _inputFocusNode.hasFocus && i == codeText.length.clamp(0, 5);

                    return Expanded(
                      child: Container(
                        height: 62,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: isErr
                              ? const Color(0xFFFEE2E2)
                              : (isDark
                                    ? const Color(0xFF1E2430)
                                    : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            width: isCurrentSlot ? 1.8 : 1.1,
                            color: isErr
                                ? const Color(0xFFF87171)
                                : isCurrentSlot
                                    ? primaryAccent
                                    : (isDark
                                          ? Colors.white.withValues(alpha: 0.14)
                                          : const Color(0xFFDDE3EC)),
                          ),
                          boxShadow: isCurrentSlot && !isErr
                              ? [
                                  BoxShadow(
                                    color: primaryAccent.withValues(alpha: 0.22),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: hasChar
                              ? Text(
                                  digit,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: isErr
                                        ? const Color(0xFFB91C1C)
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                )
                              : (isCurrentSlot && !isErr
                                    ? Container(
                                        width: 2,
                                        height: 22,
                                        color: primaryAccent,
                                      )
                                    : const SizedBox.shrink()),
                        ),
                      ),
                    );
                  }),
                ),
                // Vertical dashed guide lines + golden key canvas below
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _DashedGuidePainter(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.18)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        top: 22,
                        child: CustomPaint(
                          painter: GoldenKeyPainter(
                            notchProgress: _notchValues,
                            activeCutIndex: _activeBeamIndex,
                            beamStrength: beamStrength,
                            isError: isErr,
                            slotCentersRatio: _slotRatios,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required Color primaryAccent,
    required int codeLength,
  }) {
    if (_phase == _OtpVisualPhase.success) {
      return FilledButton(
        key: const ValueKey('otp_continue_btn'),
        onPressed: () => Navigator.of(context).pop(true),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF22C55E),
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
        ),
        child: const Text(
          'Continue →',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      );
    }

    if (_phase == _OtpVisualPhase.error) {
      return FilledButton(
        key: const ValueKey('otp_error_btn'),
        onPressed: () {
          _inputController.clear();
          _prevCode = '';
          for (var i = 0; i < 6; i++) {
            _notchTargets[i] = 0.0;
            _notchValues[i] = 0.0;
          }
          setState(() {
            _phase = _OtpVisualPhase.entering;
          });
          _inputFocusNode.requestFocus();
        },
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFEF4444),
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
        ),
        child: const Text(
          "✕ Didn't fit",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      );
    }

    if (_phase == _OtpVisualPhase.verifying) {
      return FilledButton(
        onPressed: null,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: primaryAccent,
          disabledForegroundColor: Colors.white,
          shape: const StadiumBorder(),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Verifying',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return FilledButton(
      key: const ValueKey('otp_verify_btn'),
      onPressed: codeLength == 6 ? _submitCode : null,
      style: FilledButton.styleFrom(
        backgroundColor: primaryAccent,
        disabledBackgroundColor: primaryAccent.withValues(alpha: 0.45),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white,
        shape: const StadiumBorder(),
      ),
      child: const Text(
        'Verify',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }

  String get _headlineText {
    if (widget.titleOverride != null && _phase == _OtpVisualPhase.entering) {
      return widget.titleOverride!;
    }
    return switch (_phase) {
      _OtpVisualPhase.entering || _OtpVisualPhase.verifying => 'Enter your code',
      _OtpVisualPhase.error => "That key didn't fit",
      _OtpVisualPhase.success => "You're in",
    };
  }

  String get _subtitleText {
    return switch (_phase) {
      _OtpVisualPhase.entering || _OtpVisualPhase.verifying =>
        'We sent 6 digits to ${widget.maskedDestination}',
      _OtpVisualPhase.error => 'Check the code and cut a new key.',
      _OtpVisualPhase.success => 'This device is now trusted.',
    };
  }

  String get _captionText {
    return switch (_phase) {
      _OtpVisualPhase.entering => _statusMessage ?? 'Every digit cuts your key',
      _OtpVisualPhase.verifying => 'The pins are testing your key...',
      _OtpVisualPhase.error => _statusMessage ?? 'Wrong code',
      _OtpVisualPhase.success => 'Perfect fit · signed in securely',
    };
  }

  IconData get _statusIcon {
    return switch (_phase) {
      _OtpVisualPhase.entering => Icons.key_rounded,
      _OtpVisualPhase.verifying => Icons.lock_clock_outlined,
      _OtpVisualPhase.error => Icons.error_outline_rounded,
      _OtpVisualPhase.success => Icons.lock_open_rounded,
    };
  }

  Color _statusColor(ThemeData theme, Color primaryAccent) {
    return switch (_phase) {
      _OtpVisualPhase.entering => primaryAccent,
      _OtpVisualPhase.verifying => theme.colorScheme.onSurfaceVariant,
      _OtpVisualPhase.error => const Color(0xFFB91C1C),
      _OtpVisualPhase.success => const Color(0xFF16A34A),
    };
  }
}

class _DashedGuidePainter extends CustomPainter {
  final Color color;

  const _DashedGuidePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final step = size.width / 6;
    for (var i = 0; i < 6; i++) {
      final x = step * i + step / 2;
      for (var y = 4.0; y < size.height * 0.56; y += 6.0) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 3.0), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGuidePainter oldDelegate) =>
      oldDelegate.color != color;
}
