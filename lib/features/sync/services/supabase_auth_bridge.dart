import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/local_fs.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

class SupabaseAuthRequestException implements Exception {
  const SupabaseAuthRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SupabaseEmailNotConfirmedException extends SupabaseAuthRequestException {
  const SupabaseEmailNotConfirmedException() : super('Email not confirmed');
}

class TotpEnrollment {
  const TotpEnrollment({
    required this.factorId,
    required this.qrCode,
    required this.secret,
    required this.uri,
  });

  final String factorId;
  final String qrCode;
  final String secret;
  final String uri;
}

class TotpFactor {
  const TotpFactor({required this.id, required this.status});

  final String id;
  final String status;

  bool get isVerified => status == 'verified';
}

/// Handles Supabase Auth (`/auth/v1/*`) and `public.user_profiles` REST calls
/// so local password-protected MyMoney vaults can sync seamlessly across
/// macOS, Android, and Web under strict RLS (`auth.uid()`).
class SupabaseAuthBridge {
  SupabaseAuthBridge({http.Client? client})
    : _hasCustomClient = client != null,
      _client = client ?? http.Client();

  final bool _hasCustomClient;
  final http.Client _client;

  bool get _skipNetwork => LocalVaultFs.isTestEnvironment && !_hasCustomClient;

  Map<String, String> _baseHeaders(
    CloudSyncConfig config, {
    String? bearer,
  }) => {
    'Content-Type': 'application/json',
    'apikey': config.supabaseAnonKey.trim(),
    if (bearer != null && bearer.isNotEmpty) 'Authorization': 'Bearer $bearer',
  };

  Future<CloudAuthSession?> signInWithPassword({
    required String email,
    required String password,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase) return null;
    try {
      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/auth/v1/token?grant_type=password',
      );
      final res = await _client
          .post(
            uri,
            headers: _baseHeaders(config),
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        if (_extractError(res).toLowerCase().contains('email not confirmed')) {
          throw const SupabaseEmailNotConfirmedException();
        }
        return null;
      }
      return _parseSession(res.body, res.statusCode);
    } on SupabaseEmailNotConfirmedException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  Future<CloudAuthSession?> refreshSession({
    required String refreshToken,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase || refreshToken.trim().isEmpty) {
      return null;
    }
    try {
      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/auth/v1/token?grant_type=refresh_token',
      );
      final res = await _client
          .post(
            uri,
            headers: _baseHeaders(config),
            body: jsonEncode({'refresh_token': refreshToken.trim()}),
          )
          .timeout(const Duration(seconds: 8));
      return _parseSession(res.body, res.statusCode);
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut({
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    if (accessToken.isEmpty || !config.hasSupabase) return;
    try {
      await _client
          .delete(
            Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/logout'),
            headers: _baseHeaders(config, bearer: accessToken),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Local session state is still cleared when remote sign-out is offline.
    }
  }

  /// Sends a recovery message. The reset screen still requires the recovery
  /// session in the email redirect before it accepts a new password.
  Future<void> sendPasswordRecovery({
    required String email,
    required String redirectTo,
    required CloudSyncConfig config,
  }) async {
    if (!config.hasSupabase) {
      throw const SupabaseAuthRequestException(
        'Password recovery is unavailable on this build.',
      );
    }
    final uri = Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/recover');
    final res = await _client
        .post(
          uri,
          headers: _baseHeaders(config),
          body: jsonEncode({'email': email.trim(), 'redirect_to': redirectTo}),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
  }

  /// Updates the authenticated recovery user's password. The caller must pass
  /// an access token received from a Supabase recovery redirect, never a token
  /// supplied by an arbitrary URL query parameter.
  Future<void> updatePassword({
    required String accessToken,
    required String newPassword,
    required CloudSyncConfig config,
  }) async {
    if (accessToken.isEmpty || !config.hasSupabase) {
      throw const SupabaseAuthRequestException(
        'Your password-reset session is missing or has expired.',
      );
    }
    final uri = Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/user');
    final res = await _client
        .put(
          uri,
          headers: _baseHeaders(config, bearer: accessToken),
          body: jsonEncode({'password': newPassword}),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
  }

  Future<TotpEnrollment> enrollTotp({
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .post(
          Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/factors'),
          headers: _baseHeaders(config, bearer: accessToken),
          body: jsonEncode({
            'factor_type': 'totp',
            'friendly_name': 'MyMoney authenticator',
            'issuer': 'MyMoney',
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
    try {
      final payload = jsonDecode(res.body) as Map<String, dynamic>;
      final totp = payload['totp'] as Map<String, dynamic>;
      return TotpEnrollment(
        factorId: payload['id'] as String,
        qrCode: totp['qr_code'] as String,
        secret: totp['secret'] as String,
        uri: totp['uri'] as String,
      );
    } catch (_) {
      throw const SupabaseAuthRequestException(
        'The authenticator setup response was invalid.',
      );
    }
  }

  Future<String> createTotpChallenge({
    required String factorId,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .post(
          Uri.parse(
            '${config.normalizedSupabaseUrl}/auth/v1/factors/$factorId/challenge',
          ),
          headers: _baseHeaders(config, bearer: accessToken),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
    final payload = jsonDecode(res.body) as Map<String, dynamic>;
    final id = payload['id'] as String?;
    if (id == null || id.isEmpty) {
      throw const SupabaseAuthRequestException(
        'Could not create TOTP challenge.',
      );
    }
    return id;
  }

  Future<void> verifyTotp({
    required String factorId,
    required String challengeId,
    required String code,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .post(
          Uri.parse(
            '${config.normalizedSupabaseUrl}/auth/v1/factors/$factorId/verify',
          ),
          headers: _baseHeaders(config, bearer: accessToken),
          body: jsonEncode({'challenge_id': challengeId, 'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
  }

  Future<List<TotpFactor>> listTotpFactors({
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .get(
          Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/factors'),
          headers: _baseHeaders(config, bearer: accessToken),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .where(
          (item) => item['factor_type'] == 'totp' || item['type'] == 'totp',
        )
        .map(
          (item) => TotpFactor(
            id: item['id'] as String? ?? '',
            status: item['status'] as String? ?? '',
          ),
        )
        .where((factor) => factor.id.isNotEmpty)
        .toList();
  }

  Future<void> unenrollTotp({
    required String factorId,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    final res = await _client
        .delete(
          Uri.parse(
            '${config.normalizedSupabaseUrl}/auth/v1/factors/$factorId',
          ),
          headers: _baseHeaders(config, bearer: accessToken),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw SupabaseAuthRequestException(_extractError(res));
    }
  }

  /// Supabase sends recovery credentials in the URL fragment, which browsers
  /// do not send to a server. Only accept tokens explicitly marked recovery.
  static String? recoveryAccessTokenFromUri(Uri uri) {
    final fragment = Uri.splitQueryString(uri.fragment);
    return fragment['type'] == 'recovery' ? fragment['access_token'] : null;
  }

  Future<Map<String, dynamic>?> fetchUserProfile({
    required String cloudUserId,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase || accessToken.isEmpty) return null;
    try {
      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/rest/v1/user_profiles',
      ).replace(queryParameters: {'user_id': 'eq.$cloudUserId', 'select': '*'});
      final res = await _client
          .get(uri, headers: _baseHeaders(config, bearer: accessToken))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final list = jsonDecode(res.body) as List<dynamic>;
      if (list.isEmpty) return null;
      final first = list.first;
      return first is Map<String, dynamic> ? first : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> upsertUserProfile({
    required UserAccount account,
    required String cloudUserId,
    required String accessToken,
    required CloudSyncConfig config,
    Map<String, Object?>? profileSettings,
  }) async {
    if (_skipNetwork ||
        !config.hasSupabase ||
        cloudUserId.isEmpty ||
        accessToken.isEmpty) {
      return false;
    }
    try {
      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/rest/v1/user_profiles?on_conflict=user_id',
      );
      final headers = {
        ..._baseHeaders(config, bearer: accessToken),
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      };
      final body = {
        'user_id': cloudUserId,
        'username': account.username,
        'email': account.email,
        'full_name': account.fullName,
        'age': account.age,
        'date_of_birth': account.dateOfBirth?.toIso8601String(),
        'occupation': account.occupation,
        'phone_country_code': account.phoneCountryCode,
        'email_verified': account.emailVerified,
        'bio_or_notes': account.bioOrNotes,
        'created_at': account.createdAt.toUtc().toIso8601String(),
        'updated_at': account.updatedAt.toUtc().toIso8601String(),
        ...?_profileSettingsField(profileSettings),
      };
      final res = await _client
          .post(uri, headers: headers, body: jsonEncode([body]))
          .timeout(const Duration(seconds: 8));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<void> deleteUserCloudData({
    required String cloudUserId,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork ||
        !config.hasSupabase ||
        cloudUserId.isEmpty ||
        accessToken.isEmpty) {
      return;
    }
    const tables = [
      'accounts',
      'categories',
      'finance_transactions',
      'transfers',
      'budgets',
      'investment_transactions',
      'refund_trackers',
      'autopay_mandates',
    ];
    final headers = _baseHeaders(config, bearer: accessToken);
    for (final table in tables) {
      try {
        final uri = Uri.parse(
          '${config.normalizedSupabaseUrl}/rest/v1/$table?owner_account_id=eq.$cloudUserId',
        );
        await _client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    try {
      final profileUri = Uri.parse(
        '${config.normalizedSupabaseUrl}/rest/v1/user_profiles?user_id=eq.$cloudUserId',
      );
      await _client
          .delete(profileUri, headers: headers)
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  CloudAuthSession? _parseSession(String body, int statusCode) {
    if (statusCode < 200 || statusCode >= 300) return null;
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final accessToken = map['access_token'] as String? ?? '';
      final refreshToken = map['refresh_token'] as String? ?? '';
      String userId = '';
      DateTime? emailConfirmedAt;
      final user = map['user'];
      if (user is Map<String, dynamic>) {
        userId = user['id'] as String? ?? '';
        emailConfirmedAt = DateTime.tryParse(
          (user['email_confirmed_at'] ?? user['confirmed_at']) as String? ?? '',
        );
      } else if (map['id'] is String) {
        userId = map['id'] as String;
      }
      if (userId.isEmpty) return null;
      return CloudAuthSession(
        userId: userId,
        accessToken: accessToken,
        refreshToken: refreshToken,
        emailConfirmedAt: emailConfirmedAt,
      );
    } catch (_) {
      return null;
    }
  }

  String _extractError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          decoded['msg'] ?? decoded['error_description'] ?? decoded['error'];
      if (message is String && message.isNotEmpty) return message;
    } catch (_) {}
    return 'Authentication request failed (HTTP ${response.statusCode}).';
  }
}

Map<String, Object?>? _profileSettingsField(
  Map<String, Object?>? profileSettings,
) => profileSettings == null ? null : {'profile_settings': profileSettings};
