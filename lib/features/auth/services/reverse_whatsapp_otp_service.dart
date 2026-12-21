import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

class ReverseWhatsAppChallenge {
  const ReverseWhatsAppChallenge({
    required this.id,
    required this.code,
    required this.expiresAt,
  });

  final String id;
  final String code;
  final DateTime expiresAt;
}

class ReverseWhatsAppSessionException implements Exception {
  const ReverseWhatsAppSessionException();
}

/// Creates and checks short-lived, user-owned WhatsApp reverse OTP attempts.
/// A provider webhook validates the inbound message; this client never marks
/// an attempt verified itself.
class ReverseWhatsAppOtpService {
  ReverseWhatsAppOtpService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  void dispose() => _client.close();

  Future<ReverseWhatsAppChallenge> create({
    required String phoneE164,
    required CloudAuthSession session,
    required CloudSyncConfig config,
    Future<CloudAuthSession?> Function()? refreshSession,
  }) async {
    if (!config.hasSupabase || !config.hasWhatsAppReverseOtp) {
      throw const FormatException(
        'WhatsApp verification is not configured yet.',
      );
    }
    if (!RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(phoneE164)) {
      throw const FormatException('Enter a valid phone number first.');
    }
    var activeSession = session;
    var refreshedAfterAuthError = false;
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = 'MM-${100000 + Random.secure().nextInt(900000)}';
      final expiresAt = DateTime.now().toUtc().add(const Duration(minutes: 5));
      http.Response res;
      while (true) {
        res = await _client
            .post(
              Uri.parse(
                '${config.normalizedSupabaseUrl}/rest/v1/phone_verifications',
              ),
              headers: {
                'Content-Type': 'application/json',
                'apikey': config.supabaseAnonKey,
                'Authorization': 'Bearer ${activeSession.accessToken}',
                'Prefer': 'return=representation',
              },
              body: jsonEncode({
                'user_id': activeSession.userId,
                'phone_number': phoneE164,
                'code': code,
                'verified': false,
                'expires_at': expiresAt.toIso8601String(),
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (!_isExpiredJwtResponse(res) ||
            refreshedAfterAuthError ||
            refreshSession == null) {
          break;
        }
        CloudAuthSession? refreshed;
        try {
          refreshed = await refreshSession();
        } catch (_) {
          refreshed = null;
        }
        if (refreshed == null ||
            refreshed.userId != session.userId ||
            refreshed.accessToken.trim().isEmpty) {
          throw const ReverseWhatsAppSessionException();
        }
        activeSession = refreshed;
        refreshedAfterAuthError = true;
      }
      if (res.statusCode == 409) {
        developer.log(
          'Duplicate OTP challenge (HTTP 409); retrying. Response body: '
          '${res.body}',
          name: 'ReverseWhatsAppOtpService',
        );
        continue;
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final message =
            'Could not start WhatsApp verification (HTTP ${res.statusCode}): '
            '${res.body}';
        developer.log(message, name: 'ReverseWhatsAppOtpService');
        throw FormatException(message);
      }
      dynamic decoded;
      try {
        decoded = jsonDecode(res.body);
      } on FormatException catch (error) {
        final message =
            'Could not start WhatsApp verification: invalid JSON response '
            '(HTTP ${res.statusCode}): ${res.body}';
        developer.log('$message ($error)', name: 'ReverseWhatsAppOtpService');
        throw FormatException(message);
      }
      if (decoded is! List ||
          decoded.isEmpty ||
          decoded.first is! Map<String, dynamic> ||
          decoded.first['id'] is! String) {
        final message =
            'Could not start WhatsApp verification: unexpected response '
            '(HTTP ${res.statusCode}): ${res.body}';
        developer.log(message, name: 'ReverseWhatsAppOtpService');
        throw FormatException(message);
      }
      final id = decoded.first['id'] as String;
      return ReverseWhatsAppChallenge(
        id: id,
        code: code,
        expiresAt: expiresAt.toLocal(),
      );
    }
    throw const FormatException(
      'Could not generate a unique verification code.',
    );
  }

  Future<bool> isVerified({
    required String challengeId,
    required CloudAuthSession session,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .get(
          Uri.parse(
            '${config.normalizedSupabaseUrl}/rest/v1/phone_verifications',
          ).replace(
            queryParameters: {'id': 'eq.$challengeId', 'select': 'verified'},
          ),
          headers: {
            'apikey': config.supabaseAnonKey,
            'Authorization': 'Bearer ${session.accessToken}',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      developer.log(
        'Reverse WhatsApp OTP status check failed: HTTP ${res.statusCode}; '
        'body: ${res.body}',
        name: 'ReverseWhatsAppOtpService',
      );
      return false;
    }
    final rows = jsonDecode(res.body) as List<dynamic>;
    return rows.isNotEmpty &&
        (rows.first as Map<String, dynamic>)['verified'] == true;
  }

  Uri messageUri({required String businessNumber, required String code}) {
    final number = businessNumber.replaceAll(RegExp(r'[^0-9]'), '');
    return Uri.https('wa.me', number, {'text': 'Verify MyMoney Code: $code'});
  }

  bool _isExpiredJwtResponse(http.Response response) {
    if (response.statusCode == 401) return true;
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> && decoded['code'] == 'PGRST303';
    } catch (_) {
      return false;
    }
  }
}
