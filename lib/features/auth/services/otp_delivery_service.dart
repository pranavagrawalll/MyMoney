import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

enum OtpChannelMode { verifyPhone, verifyEmail }

class OtpConfigurationException implements Exception {
  final String message;
  const OtpConfigurationException(this.message);

  @override
  String toString() => message;
}

class OtpDeliveryException implements Exception {
  final String message;
  final int? statusCode;
  const OtpDeliveryException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Public OTP challenge metadata held by UI state.
/// Never stores or exposes the plain-text OTP secret on the client screen.
class OtpChallenge {
  final String challengeId;
  final OtpChannelMode mode;
  final String destination;
  final String providerLabel;
  final DateTime expiresAt;
  final int attemptsRemaining;
  final DateTime nextResendAt;

  const OtpChallenge({
    required this.challengeId,
    required this.mode,
    required this.destination,
    required this.providerLabel,
    required this.expiresAt,
    required this.attemptsRemaining,
    required this.nextResendAt,
  });

  OtpChallenge copyWith({
    DateTime? expiresAt,
    int? attemptsRemaining,
    DateTime? nextResendAt,
  }) {
    return OtpChallenge(
      challengeId: challengeId,
      mode: mode,
      destination: destination,
      providerLabel: providerLabel,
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
  final String? cloudUserId;
  final String? accessToken;
  final String? refreshToken;
  final DateTime? emailConfirmedAt;

  const OtpVerificationResult({
    required this.success,
    required this.attemptsRemaining,
    this.lockedOut = false,
    this.expired = false,
    required this.message,
    this.cloudUserId,
    this.accessToken,
    this.refreshToken,
    this.emailConfirmedAt,
  });
}

/// Live OTP delivery contract. Verification and secret transmission happen
/// externally via Email or SMS; OTP secrets are never displayed inside the UI.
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

/// Resolves the live OTP provider from [CloudSyncConfig]. When neither Supabase
/// Auth nor a custom SMTP/SMS webhook is configured, returns [UnconfiguredOtpGateway]
/// which fails safely with setup instructions instead of showing a simulated code.
abstract final class OtpGatewayFactory {
  static OtpDeliveryGateway resolve(
    CloudSyncConfig config, {
    http.Client? client,
  }) {
    if (config.hasWebhookOtp) {
      return WebhookOtpGateway(
        baseUrl: config.otpWebhookUrl.trim(),
        client: client,
      );
    }
    if (config.hasSupabase) {
      return SupabaseOtpGateway(
        supabaseUrl: config.normalizedSupabaseUrl,
        anonKey: config.supabaseAnonKey.trim(),
        client: client,
      );
    }
    return const UnconfiguredOtpGateway();
  }
}

/// Safe fallback when no live SMS/SMTP/Supabase Auth credentials exist.
/// Never invents or displays an OTP code on screen.
class UnconfiguredOtpGateway implements OtpDeliveryGateway {
  const UnconfiguredOtpGateway();

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    final targetType = mode == OtpChannelMode.verifyPhone ? 'SMS' : 'Email';
    throw OtpConfigurationException(
      'Live $targetType verification is unavailable on this build right now. '
      'Please try again later.',
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) =>
      sendCode(mode: previous.mode, destination: previous.destination);

  @override
  Future<OtpVerificationResult> verifyCode({
    required OtpChallenge challenge,
    required String enteredCode,
  }) async {
    return OtpVerificationResult(
      success: false,
      attemptsRemaining: challenge.attemptsRemaining,
      message: 'Live OTP provider not configured.',
    );
  }
}

/// Free-tier Supabase Auth OTP gateway calling `/auth/v1/otp` & `/auth/v1/verify`.
class SupabaseOtpGateway implements OtpDeliveryGateway {
  SupabaseOtpGateway({
    required this.supabaseUrl,
    required this.anonKey,
    this.maxAttempts = 3,
    this.resendCooldown = const Duration(seconds: 30),
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String supabaseUrl;
  final String anonKey;
  final int maxAttempts;
  final Duration resendCooldown;
  final http.Client _client;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'apikey': anonKey,
    'Authorization': 'Bearer $anonKey',
  };

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    final uri = Uri.parse('$supabaseUrl/auth/v1/otp');
    final body = mode == OtpChannelMode.verifyPhone
        ? {'phone': destination.trim(), 'create_user': true}
        : {'email': destination.trim(), 'create_user': true};

    final res = await _client
        .post(uri, headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw OtpDeliveryException(
        _extractError(res.body, res.statusCode),
        statusCode: res.statusCode,
      );
    }

    final now = DateTime.now();
    return OtpChallenge(
      challengeId: 'sb_${now.microsecondsSinceEpoch}',
      mode: mode,
      destination: destination.trim(),
      providerLabel: 'Supabase Auth',
      expiresAt: now.add(const Duration(minutes: 10)),
      attemptsRemaining: maxAttempts,
      nextResendAt: now.add(resendCooldown),
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) =>
      sendCode(mode: previous.mode, destination: previous.destination);

  @override
  Future<OtpVerificationResult> verifyCode({
    required OtpChallenge challenge,
    required String enteredCode,
  }) async {
    if (enteredCode.trim().length != 6 ||
        !RegExp(r'^\d{6}$').hasMatch(enteredCode.trim())) {
      return OtpVerificationResult(
        success: false,
        attemptsRemaining: challenge.attemptsRemaining,
        message: 'Enter the complete 6-digit code.',
      );
    }
    if (challenge.attemptsRemaining <= 0) {
      return const OtpVerificationResult(
        success: false,
        attemptsRemaining: 0,
        lockedOut: true,
        message: 'No attempts left · Tap Resend code',
      );
    }

    final uri = Uri.parse('$supabaseUrl/auth/v1/verify');
    final payload = challenge.mode == OtpChannelMode.verifyPhone
        ? {
            'phone': challenge.destination,
            'token': enteredCode.trim(),
            'type': 'sms',
          }
        : {
            'email': challenge.destination,
            'token': enteredCode.trim(),
            'type': 'email',
          };

    var res = await _client
        .post(uri, headers: _headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 15));

    if ((res.statusCode < 200 || res.statusCode >= 300) &&
        challenge.mode == OtpChannelMode.verifyEmail) {
      res = await _client
          .post(
            uri,
            headers: _headers,
            body: jsonEncode({
              'email': challenge.destination,
              'token': enteredCode.trim(),
              'type': 'signup',
            }),
          )
          .timeout(const Duration(seconds: 15));
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      String? cloudUserId;
      String? accessToken;
      String? refreshToken;
      DateTime? emailConfirmedAt;
      try {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        accessToken = decoded['access_token'] as String?;
        refreshToken = decoded['refresh_token'] as String?;
        final userObj = decoded['user'];
        if (userObj is Map<String, dynamic>) {
          cloudUserId = userObj['id'] as String?;
          emailConfirmedAt = DateTime.tryParse(
            (userObj['email_confirmed_at'] ?? userObj['confirmed_at'])
                    as String? ??
                '',
          );
        }
      } catch (_) {}
      if (challenge.mode == OtpChannelMode.verifyEmail &&
          (emailConfirmedAt == null ||
              cloudUserId?.isNotEmpty != true ||
              accessToken?.isNotEmpty != true)) {
        return OtpVerificationResult(
          success: false,
          attemptsRemaining: challenge.attemptsRemaining,
          message: 'Supabase did not confirm this email address and session.',
        );
      }
      return OtpVerificationResult(
        success: true,
        attemptsRemaining: challenge.attemptsRemaining,
        message: 'Verified',
        cloudUserId: cloudUserId,
        accessToken: accessToken,
        refreshToken: refreshToken,
        emailConfirmedAt: emailConfirmedAt,
      );
    }

    final remaining = (challenge.attemptsRemaining - 1).clamp(0, maxAttempts);
    final label = remaining == 1
        ? '1 attempt left'
        : '$remaining attempts left';
    return OtpVerificationResult(
      success: false,
      attemptsRemaining: remaining,
      lockedOut: remaining == 0,
      message: remaining == 0
          ? 'No attempts left · Tap Resend code'
          : 'Wrong code · $label',
    );
  }

  String _extractError(String body, int status) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final msg = (map['msg'] ?? map['error_description'] ?? map['error'])
          ?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    } catch (_) {}
    return 'OTP provider returned HTTP $status';
  }
}

/// Custom HTTPS SMTP/SMS relay gateway (`/send` and `/verify` JSON endpoints).
class WebhookOtpGateway implements OtpDeliveryGateway {
  WebhookOtpGateway({
    required this.baseUrl,
    this.maxAttempts = 3,
    this.resendCooldown = const Duration(seconds: 30),
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final int maxAttempts;
  final Duration resendCooldown;
  final http.Client _client;

  String get _cleanBase => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_cleanBase/send'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'channel': mode == OtpChannelMode.verifyPhone ? 'sms' : 'email',
            'destination': destination.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw OtpDeliveryException(
        'Relay returned HTTP ${res.statusCode}',
        statusCode: res.statusCode,
      );
    }

    String challengeId = 'wh_${DateTime.now().microsecondsSinceEpoch}';
    try {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (decoded['challengeId'] is String) {
        challengeId = decoded['challengeId'] as String;
      }
    } catch (_) {}

    final now = DateTime.now();
    return OtpChallenge(
      challengeId: challengeId,
      mode: mode,
      destination: destination.trim(),
      providerLabel: 'Custom Relay',
      expiresAt: now.add(const Duration(minutes: 5)),
      attemptsRemaining: maxAttempts,
      nextResendAt: now.add(resendCooldown),
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) =>
      sendCode(mode: previous.mode, destination: previous.destination);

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
        message: 'No attempts left · Tap Resend code',
      );
    }

    final res = await _client
        .post(
          Uri.parse('$_cleanBase/verify'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'challengeId': challenge.challengeId,
            'destination': challenge.destination,
            'code': enteredCode.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return OtpVerificationResult(
        success: true,
        attemptsRemaining: challenge.attemptsRemaining,
        message: 'Verified',
      );
    }

    final remaining = (challenge.attemptsRemaining - 1).clamp(0, maxAttempts);
    final label = remaining == 1
        ? '1 attempt left'
        : '$remaining attempts left';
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

/// Test-only in-memory OTP gateway so automated unit and widget tests can
/// test Key-Lock pin-tumbler behavior deterministically without leaking OTPs
/// inside any app screen or production code.
@visibleForTesting
class InMemoryTestOtpGateway implements OtpDeliveryGateway {
  InMemoryTestOtpGateway({
    this.maxAttempts = 3,
    this.resendCooldown = const Duration(seconds: 30),
    this.codeValidity = const Duration(minutes: 5),
    String Function()? codeGenerator,
  }) : _codeGenerator = codeGenerator ?? _defaultRandom6DigitCode;

  final int maxAttempts;
  final Duration resendCooldown;
  final Duration codeValidity;
  final String Function() _codeGenerator;
  final Map<String, String> _issuedSecrets = {};

  static String _defaultRandom6DigitCode() {
    final rng = Random.secure();
    return (100000 + rng.nextInt(900000)).toString();
  }

  String? secretForChallenge(String challengeId) => _issuedSecrets[challengeId];

  @override
  Future<OtpChallenge> sendCode({
    required OtpChannelMode mode,
    required String destination,
  }) async {
    final now = DateTime.now();
    final id = 'test_otp_${now.microsecondsSinceEpoch}';
    _issuedSecrets[id] = _codeGenerator();
    return OtpChallenge(
      challengeId: id,
      mode: mode,
      destination: destination,
      providerLabel: 'Test Gateway',
      expiresAt: now.add(codeValidity),
      attemptsRemaining: maxAttempts,
      nextResendAt: now.add(resendCooldown),
    );
  }

  @override
  Future<OtpChallenge> resendCode(OtpChallenge previous) =>
      sendCode(mode: previous.mode, destination: previous.destination);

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
        message: 'No attempts left · Tap Resend code',
      );
    }
    if (DateTime.now().isAfter(challenge.expiresAt)) {
      return OtpVerificationResult(
        success: false,
        attemptsRemaining: challenge.attemptsRemaining,
        expired: true,
        message: 'Code expired · Tap Resend code',
      );
    }
    final expected = _issuedSecrets[challenge.challengeId];
    if (expected != null && enteredCode.trim() == expected) {
      return OtpVerificationResult(
        success: true,
        attemptsRemaining: challenge.attemptsRemaining,
        message: 'Verified',
      );
    }
    final remaining = (challenge.attemptsRemaining - 1).clamp(0, maxAttempts);
    final label = remaining == 1
        ? '1 attempt left'
        : '$remaining attempts left';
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
