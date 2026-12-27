import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/auth_motion_header.dart';
import 'package:mymoney/features/auth/widgets/key_lock_painters.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/l10n/app_localizations.dart';

enum _OtpVisualPhase { entering, verifying, error, success }

/// Animated 6-Digit Key-Cut & Pin-Tumbler Padlock OTP verification screen
/// supporting both `verifyPhone` and `verifyEmail` modes.
class KeyLockOtpScreen extends StatefulWidget {
  final OtpChannelMode mode;
  final String destination;
  final String maskedDestination;
  final OtpDeliveryGateway? gateway;
  final bool autoSubmitOnSixthDigit;
  final String? titleOverride;
  final void Function(OtpVerificationResult result)? onVerifiedResult;

  const KeyLockOtpScreen({
    super.key,
    required this.mode,
    required this.destination,
    required this.maskedDestination,
    this.gateway,
    this.autoSubmitOnSixthDigit = true,
    this.titleOverride,
    this.onVerifiedResult,
  });

  @override
  State<KeyLockOtpScreen> createState() => _KeyLockOtpScreenState();
}

class _KeyLockOtpScreenState extends State<KeyLockOtpScreen>
    with TickerProviderStateMixin {
  static const _fallbackRateLimitCooldown = Duration(seconds: 60);

  static const List<double> _slotRatios = [0.10, 0.25, 0.40, 0.55, 0.70, 0.85];

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  OtpDeliveryGateway? _resolvedGateway;
  OtpChallenge? _challenge;
  _OtpVisualPhase _phase = _OtpVisualPhase.entering;
  String? _statusMessage;
  String? _deliveryError;
  bool _sendingChallenge = true;
  int _resendRemainingSeconds = 0;
  int _resendTotalSeconds = 40;
  bool _isResending = false;

  Timer? _resendTimer;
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
  late final Listenable _visualAnimations;

  int? _activeBeamIndex;
  String _prevCode = '';

  @override
  void initState() {
    super.initState();
    _notchTicker =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addListener(() {
          for (var i = 0; i < 6; i++) {
            final target = _notchTargets[i];
            final current = _notchValues[i];
            final next = current + (target - current) * 0.35;
            if ((next - current).abs() > 0.002) {
              _notchValues[i] = next;
            } else if (current != target) {
              _notchValues[i] = target;
            }
          }
        });

    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _pinTestController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _unlockController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _sealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _visualAnimations = Listenable.merge([
      _notchTicker,
      _beamController,
      _pinTestController,
      _shakeController,
      _unlockController,
      _sealController,
    ]);

    _sendInitialChallenge();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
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

  Future<OtpDeliveryGateway> _ensureGateway() async {
    if (widget.gateway != null) return widget.gateway!;
    if (_resolvedGateway != null) return _resolvedGateway!;
    final config = await CloudSyncConfig.load();
    _resolvedGateway = OtpGatewayFactory.resolve(config);
    return _resolvedGateway!;
  }

  Future<void> _sendInitialChallenge() async {
    setState(() {
      _sendingChallenge = true;
      _deliveryError = null;
    });
    try {
      final gw = await _ensureGateway();
      final challenge = await gw.sendCode(
        mode: widget.mode,
        destination: widget.destination,
      );
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _sendingChallenge = false;
        _startResendCooldown(challenge.nextResendAt);
      });
    } on OtpConfigurationException catch (e) {
      if (!mounted) return;
      debugPrint('OTP send configuration error: ${e.message}');
      _showDeliveryFailure(e.message);
    } on OtpDeliveryException catch (e) {
      if (!mounted) return;
      debugPrint(
        'OTP send failed HTTP ${e.statusCode ?? 'network'}: ${e.message}',
      );
      _showDeliveryFailure(kDebugMode ? _debugDeliveryMessage(e) : e.message);
    } catch (e) {
      if (!mounted) return;
      debugPrint('OTP send unexpected failure: $e');
      _showDeliveryFailure(
        kDebugMode
            ? 'Network/timeout: ${_compactError(e.toString())}'
            : 'Could not send the code. Please try again.',
      );
    }
  }

  String _debugDeliveryMessage(OtpDeliveryException error) {
    final message = _compactError(error.message);
    final status = error.statusCode;
    if (status == 429 || message.toLowerCase().contains('rate limit')) {
      return 'Rate limit: $message';
    }
    if (status != null) return 'HTTP $status: $message';
    return message;
  }

  String _compactError(String value) {
    final compact = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return compact.length <= 110 ? compact : compact.substring(0, 110);
  }

  void _showDeliveryFailure(String message) {
    final cooldownSeconds = _cooldownSecondsFromMessage(message);
    setState(() {
      _sendingChallenge = false;
      _deliveryError = cooldownSeconds == null ? message : null;
      if (cooldownSeconds != null) {
        _resendRemainingSeconds = cooldownSeconds;
        _resendTotalSeconds = cooldownSeconds;
      }
    });
    if (cooldownSeconds != null) {
      _startResendCooldown(
        DateTime.now().add(Duration(seconds: cooldownSeconds)),
      );
    }
  }

  int? _cooldownSecondsFromMessage(String message) {
    final normalized = message.toLowerCase();
    final isResendLimit =
        normalized.contains('resend') ||
        normalized.contains('request') ||
        normalized.contains('rate limit') ||
        normalized.contains('security purposes') ||
        normalized.contains('too many');
    if (!isResendLimit) return null;

    final match = RegExp(
      r'\b(\d+)\s*(?:seconds?|secs?|s)\b',
      caseSensitive: false,
    ).firstMatch(message);
    final seconds = int.tryParse(match?.group(1) ?? '');
    if (seconds != null && seconds > 0) return seconds;

    // Supabase may reply with only "email rate limit exceeded", without a
    // Retry-After value. Keep that response out of the large delivery-error
    // card and prevent the resend control from immediately hitting the limit
    // again. The next request remains subject to the provider's own limit.
    return normalized.contains('rate limit') || normalized.contains('too many')
        ? _fallbackRateLimitCooldown.inSeconds
        : null;
  }

  void _startResendCooldown(DateTime nextResendAt) {
    _resendTimer?.cancel();
    final diff = (nextResendAt.difference(DateTime.now()).inMilliseconds / 1000)
        .ceil();
    _resendRemainingSeconds = diff > 0 ? diff : 0;
    _resendTotalSeconds = _resendRemainingSeconds;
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
    if (_phase == _OtpVisualPhase.verifying ||
        _phase == _OtpVisualPhase.success) {
      return;
    }

    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final clamped = digitsOnly.length > 6
        ? digitsOnly.substring(0, 6)
        : digitsOnly;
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

  Future<void> _submitCode() async {
    final challenge = _challenge;
    final entered = _inputController.text.trim();
    if (challenge == null ||
        entered.length != 6 ||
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

    final gw = await _ensureGateway();
    final result = await gw.verifyCode(
      challenge: challenge,
      enteredCode: entered,
    );
    if (!mounted) return;

    _challenge = challenge.copyWith(
      attemptsRemaining: result.attemptsRemaining,
    );

    if (result.success) {
      widget.onVerifiedResult?.call(result);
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
    _retryResetTimer = Timer(Duration(milliseconds: reduced ? 10 : 650), () {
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
    });
  }

  Future<void> _handleResend() async {
    if (_resendRemainingSeconds > 0 || _isResending || _sendingChallenge) {
      return;
    }

    // The very first delivery can fail before a challenge is created. Keep the
    // bottom resend control useful in that state instead of making the user
    // hunt for a separate retry button.
    if (_challenge == null) {
      await _sendInitialChallenge();
      return;
    }

    setState(() {
      _isResending = true;
      _deliveryError = null;
    });
    try {
      final gw = await _ensureGateway();
      final refreshed = await gw.resendCode(_challenge!);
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
      });
      _startResendCooldown(refreshed.nextResendAt);
      _inputFocusNode.requestFocus();
    } on OtpConfigurationException catch (e) {
      if (mounted) _showDeliveryFailure(e.message);
    } on OtpDeliveryException catch (e) {
      if (mounted) _showDeliveryFailure(e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent = isDark
        ? const Color(0xFF82D9AF)
        : const Color(0xFF064635);
    final cardBg = isDark ? const Color(0xFF13201B) : const Color(0xFFFFFEFC);
    final outerBg = isDark ? const Color(0xFF0B1510) : const Color(0xFFFAF8F4);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE3D8BD);
    final codeText = _inputController.text;

    return Scaffold(
      backgroundColor: outerBg,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: borderColor),
                      boxShadow: kIsWeb
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.45 : 0.10,
                                ),
                                blurRadius: 34,
                                offset: const Offset(0, 16),
                              ),
                            ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AuthMotionHeader(
                          eyebrow: 'ACCOUNT VERIFICATION',
                          title: widget.mode == OtpChannelMode.verifyEmail
                              ? 'Check your email'
                              : 'Verify your number',
                          subtitle: 'A private, one-time step to protect your profile.',
                          height: 112,
                        ),
                        const SizedBox(height: 12),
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
                                : const Color(0xFFF4F0E7),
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
                        const SizedBox(height: 20),

                        // Interactive stage: Boxes + Key OR Padlock OR Verified Seal
                        AnimatedBuilder(
                          animation: _visualAnimations,
                          builder: (context, _) {
                            final shakeOffset = _phase == _OtpVisualPhase.error
                                ? math.sin(
                                        _shakeController.value * math.pi * 6,
                                      ) *
                                      (1.0 - _shakeController.value) *
                                      9.0
                                : 0.0;
                            return Transform.translate(
                              offset: Offset(shakeOffset, 0),
                              child: RepaintBoundary(
                                child: _buildStageContent(
                                  context: context,
                                  codeText: codeText,
                                  isDark: isDark,
                                  primaryAccent: primaryAccent,
                                ),
                              ),
                            );
                          },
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
                        if (widget.mode == OtpChannelMode.verifyEmail &&
                            _phase != _OtpVisualPhase.success &&
                            _deliveryError == null) ...[
                          const SizedBox(height: 12),
                          _buildEmailSpamFolderNotice(
                            context: context,
                            isDark: isDark,
                            primaryAccent: primaryAccent,
                          ),
                        ],
                        const SizedBox(height: 14),

                        _buildResendFooter(
                          primaryAccent: primaryAccent,
                          theme: theme,
                        ),
                      ],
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
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: OtpConfettiPainter(progress: _sealController.value),
                ),
              ),
            ),
            SizedBox(
              width: 190,
              height: 190,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: VerifiedSealPainter(
                    progress: _sealController.value,
                    reduceEffects: kIsWeb,
                  ),
                ),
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
        child: RepaintBoundary(
          child: CustomPaint(
            painter: CutawayPadlockPainter(
              digits: digits,
              testProgress: _pinTestController.value,
              unlockProgress: _unlockController.value,
              isSuccess: _unlockController.value > 0.1,
              reduceEffects: kIsWeb,
            ),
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
                        _inputFocusNode.hasFocus &&
                        i == codeText.length.clamp(0, 5);

                    return Expanded(
                      child: Container(
                        height: 62,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: isErr
                              ? const Color(0xFFFEE2E2)
                              : (isDark
                                    ? const Color(0xFF1E2430)
                                    : const Color(0xFFF8F6F0)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            width: isCurrentSlot ? 1.8 : 1.1,
                            color: isErr
                                ? const Color(0xFFF87171)
                                : isCurrentSlot
                                ? primaryAccent
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : const Color(0xFFE3D8BD)),
                          ),
                          boxShadow: isCurrentSlot && !isErr && !kIsWeb
                              ? [
                                  BoxShadow(
                                    color: primaryAccent.withValues(
                                      alpha: 0.22,
                                    ),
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
                                        : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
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
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _DashedGuidePainter(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.18)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        top: 22,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: GoldenKeyPainter(
                              notchProgress: _notchValues,
                              activeCutIndex: _activeBeamIndex,
                              beamStrength: beamStrength,
                              isError: isErr,
                              reduceEffects: kIsWeb,
                              slotCentersRatio: _slotRatios,
                            ),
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

  Widget _buildResendPill({
    required Color primaryAccent,
    required ThemeData theme,
  }) {
    final showPill =
        _resendRemainingSeconds > 0 || _isResending || _sendingChallenge;
    if (!showPill) return const SizedBox.shrink();
    final seconds = _resendRemainingSeconds;
    return SizedBox(
      width: 174,
      child: Container(
        key: const ValueKey('otp_resend_pill'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: primaryAccent.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isResending || _sendingChallenge)
              SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primaryAccent,
                ),
              )
            else if (_resendRemainingSeconds > 0)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primaryAccent,
                  value: _cooldownProgress(),
                ),
              ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _isResending || _sendingChallenge
                    ? 'Sending...'
                    : 'Wait ${seconds}s to resend',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailSpamFolderNotice({
    required BuildContext context,
    required bool isDark,
    required Color primaryAccent,
  }) {
    final theme = Theme.of(context);
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final message = l10n?.localeName == 'hi'
        ? 'यदि ईमेल इनबॉक्स में तुरंत न दिखे, तो कृपया अपना स्पैम / जंक फ़ोल्डर भी जाँचें।'
        : l10n?.localeName == 'mr'
        ? 'ईमेल इनबॉक्समध्ये लगेच न दिसल्यास, कृपया तुमचा स्पॅम / जंक फोल्डर देखील तपासा.'
        : "Don't see it in your inbox? Please check your Spam / Junk folder as well.";

    return Container(
      key: const ValueKey('otp_email_spam_notice'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : primaryAccent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: primaryAccent.withValues(alpha: isDark ? 0.24 : 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 16,
            color: primaryAccent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResendFooter({
    required Color primaryAccent,
    required ThemeData theme,
  }) {
    final waiting =
        _resendRemainingSeconds > 0 || _isResending || _sendingChallenge;
    return Column(
      key: const ValueKey('otp_resend_footer'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_deliveryError != null) ...[
          Container(
            key: const ValueKey('otp_delivery_notice'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFFDBA74)),
            ),
            child: Text(
              _friendlyDeliveryError(_deliveryError!),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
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
            if (waiting)
              _buildResendPill(primaryAccent: primaryAccent, theme: theme)
            else
              TextButton(
                key: const ValueKey('otp_resend_button'),
                onPressed: _handleResend,
                style: TextButton.styleFrom(
                  foregroundColor: primaryAccent,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Resend code',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
      ],
    );
  }

  String _friendlyDeliveryError(String message) {
    final normalized = message.toLowerCase();
    if (widget.mode == OtpChannelMode.verifyPhone &&
        normalized.contains('unsupported phone provider')) {
      return 'SMS OTP service is unavailable right now.';
    }
    if (widget.mode == OtpChannelMode.verifyEmail &&
        (normalized.contains('not authorized') ||
            normalized.contains('email provider'))) {
      return 'Email OTP service is unavailable right now.';
    }
    return 'Could not send the code. Please try again.';
  }

  double _cooldownProgress() {
    if (_resendRemainingSeconds <= 0) return 1.0;
    final total = _resendTotalSeconds;
    if (total <= 0) return 1.0;
    return ((total - _resendRemainingSeconds) / total).clamp(0.0, 1.0);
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
          backgroundColor: const Color(0xFF064635),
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
      _OtpVisualPhase.entering ||
      _OtpVisualPhase.verifying => 'Enter your code',
      _OtpVisualPhase.error => "That key didn't fit",
      _OtpVisualPhase.success => "You're in",
    };
  }

  String get _subtitleText {
    if (_sendingChallenge) {
      return 'Sending 6 digits to ${widget.maskedDestination}';
    }
    if (_deliveryError != null) {
      return 'We could not send a code to ${widget.maskedDestination}';
    }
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
