import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/local_fs.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';

/// Handles Supabase Auth (`/auth/v1/*`) and `public.user_profiles` REST calls
/// so local password-protected My Money vaults can sync seamlessly across
/// macOS, Android, and Web under strict RLS (`auth.uid()`).
class SupabaseAuthBridge {
  SupabaseAuthBridge({http.Client? client})
      : _hasCustomClient = client != null,
        _client = client ?? http.Client();

  final bool _hasCustomClient;
  final http.Client _client;

  bool get _skipNetwork => LocalVaultFs.isTestEnvironment && !_hasCustomClient;

  Map<String, String> _baseHeaders(CloudSyncConfig config, {String? bearer}) => {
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
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return _parseSession(res.body, res.statusCode);
    } catch (_) {
      return null;
    }
  }

  Future<CloudAuthSession?> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    required String fullName,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase) return null;
    try {
      final uri = Uri.parse('${config.normalizedSupabaseUrl}/auth/v1/signup');
      final res = await _client
          .post(
            uri,
            headers: _baseHeaders(config),
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'data': {
                'username': username.trim(),
                'full_name': fullName.trim(),
              },
            }),
          )
          .timeout(const Duration(seconds: 8));
      return _parseSession(res.body, res.statusCode);
    } catch (_) {
      return null;
    }
  }

  /// Signs into an existing cloud user or registers an offline-created account.
  Future<CloudAuthSession?> signInOrRegister({
    required String email,
    required String password,
    required String username,
    required String fullName,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase) return null;
    final signedIn = await signInWithPassword(
      email: email,
      password: password,
      config: config,
    );
    if (signedIn != null) return signedIn;

    return signUpWithEmail(
      email: email,
      password: password,
      username: username,
      fullName: fullName,
      config: config,
    );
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

  Future<Map<String, dynamic>?> fetchUserProfile({
    required String cloudUserId,
    required String accessToken,
    required CloudSyncConfig config,
  }) async {
    if (_skipNetwork || !config.hasSupabase || accessToken.isEmpty) return null;
    try {
      final uri = Uri.parse(
        '${config.normalizedSupabaseUrl}/rest/v1/user_profiles',
      ).replace(
        queryParameters: {'user_id': 'eq.$cloudUserId', 'select': '*'},
      );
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
        'phone_number': account.phoneNumber,
        'email_verified': account.emailVerified,
        'phone_verified': account.phoneVerified,
        'bio_or_notes': account.bioOrNotes,
        'created_at': account.createdAt.toUtc().toIso8601String(),
        'updated_at': account.updatedAt.toUtc().toIso8601String(),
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
      final user = map['user'];
      if (user is Map<String, dynamic>) {
        userId = user['id'] as String? ?? '';
      } else if (map['id'] is String) {
        userId = map['id'] as String;
      }
      if (userId.isEmpty) return null;
      return CloudAuthSession(
        userId: userId,
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } catch (_) {
      return null;
    }
  }
}
