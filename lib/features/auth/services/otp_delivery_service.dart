import 'dart:math';

enum OtpChannelMode {
  verifyPhone,
  verifyEmail,
}

class OtpChallenge {
  final String challengeId;
  final OtpChannelMode mode;
  final String destination;
  final String code;
  final DateTime expiresAt;
  final int attemptsRemaining;
  final DateTime nextResendAt;

  const OtpChallenge({
    required this.challengeId,
    required this.mode,
    required this.destination,
    required this.code,
    required this.expiresAt,
    required this.attemptsRemaining,
    required this.nextResendAt,
  });

  OtpChallenge copyWith({
    String? code,
    DateTime? expiresAt,
    int? attemptsRemaining,
    DateTime? nextResendAt,
  }) {
    return OtpChallenge(
      challengeId: challengeId,
      mode: mode,
      destination: destination,
      code: code ?? this.code,
      expiresAt: expiresAt ?? this.expiresAt,
      attemptsRemaining: attemptsRemaining ?? this.attemptsRemaining,
      nextResendAt: nextResendAt ?? this.nextResendAt,
    );
  }
}

class OtpVerificationResult {
  final bool success;
  final int attemptsRemaining;
  final bool lockedOut;
  final bool expired;
  final String message;

  const OtpVerificationResult({
    required this.success,
    required this.attemptsRemaining,
    this.lockedOut = false,
    this.expired = false,
    required this.message,
  });
}

/// Abstract OTP delivery interface.
///
/// Swap [LocalDemoOtpGateway] with a real SMS (MSG91 / Twilio / Firebase Auth)
/// or Email (SES / Resend / SMTP backend) implementation once live backend
/// delivery credentials are configured.
abstract class OtpDeliveryGateway {
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  });

  Future<OtpChallenge> resendCode(OtpChallenge previous);

  Future<OtpVerificationResult> verifyCode({
    required OtpChallenge challenge,
    required String enteredCode,
  });
}

/// Local offline OTP generator/verifier used in development and offline mode.
/// Returns the generated 6-digit code in [OtpChallenge.code] so the top
/// simulated SMS / Email notification banner can show the one-tap Fill button.
class LocalDemoOtpGateway implements OtpDeliveryGateway {
  LocalDemoOtpGateway({
    this.maxAttempts = 3,
    this.resendCooldown = const Duration(seconds: 30),
    this.codeValidity = const Duration(minutes: 5),
    String Function()? codeGenerator,
  }) : _codeGenerator = codeGenerator ?? _defaultRandom6DigitCode;

  final int maxAttempts;
  final Duration resendCooldown;
  final Duration codeValidity;
  final String Function() _codeGenerator;

  static String _defaultRandom6DigitCode() {
    final rng = Random.secure();
    final number = 100000 + rng.nextInt(900000);
    return number.toString();
  }

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    final now = DateTime.now();
    return OtpChallenge(
      challengeId: 'otp_${now.microsecondsSinceEpoch}',
      mode: mode,
      destination: destination,
      code: _codeGenerator(),
      expiresAt: now.add(codeValidity),
      attemptsRemaining: maxAttempts,
      nextResendAt: now.add(resendCooldown),
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) async {
    final now = DateTime.now();
    return OtpChallenge(
      challengeId: 'otp_${now.microsecondsSinceEpoch}',
      mode: previous.mode,
      destination: previous.destination,
      code: _codeGenerator(),
      expiresAt: now.add(codeValidity),
      attemptsRemaining: maxAttempts,
      nextResendAt: now.add(resendCooldown),
    );
  }

  @override
  Future<OtpVerificationResult> verifyCode({
    required OtpChallenge challenge,
    required String enteredCode,
  }) async {
    if (challenge.attemptsRemaining <= 0) {
      return const OtpVerificationResult(
        success: false,
        attemptsRemaining: 0,
        lockedOut: true,
        message: 'No attempts left. Tap Resend code.',
      );
    }
    if (DateTime.now().isAfter(challenge.expiresAt)) {
      return OtpVerificationResult(
        success: false,
        attemptsRemaining: challenge.attemptsRemaining,
        expired: true,
        message: 'Code expired. Tap Resend code.',
      );
    }
    if (enteredCode.trim() == challenge.code) {
      return OtpVerificationResult(
        success: true,
        attemptsRemaining: challenge.attemptsRemaining,
        message: 'Verified',
      );
    }

    final remaining = (challenge.attemptsRemaining - 1).clamp(0, maxAttempts);
    final label = remaining == 1 ? '1 attempt left' : '$remaining attempts left';
    return OtpVerificationResult(
      success: false,
      attemptsRemaining: remaining,
      lockedOut: remaining == 0,
      message: remaining == 0
          ? 'No attempts left · Tap Resend code'
          : 'Wrong code · $label',
    );
  }
}
