import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mymoney/features/auth/services/local_fs.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Per-account cloud authentication tokens cached securely after login or OTP.
class CloudAuthSession {
  final String userId;
  final String accessToken;
  final String refreshToken;
  final DateTime? emailConfirmedAt;

  const CloudAuthSession({
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    this.emailConfirmedAt,
  });

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'emailConfirmedAt': emailConfirmedAt?.toIso8601String(),
  };

  factory CloudAuthSession.fromMap(Map<String, dynamic> map) =>
      CloudAuthSession(
        userId: map['userId'] as String? ?? '',
        accessToken: map['accessToken'] as String? ?? '',
        refreshToken: map['refreshToken'] as String? ?? '',
        emailConfirmedAt: DateTime.tryParse(
          map['emailConfirmedAt'] as String? ?? '',
        ),
      );
}

/// Stores session tokens and remembered user metadata using
/// [FlutterSecureStorage]. Non-secret metadata can fall back locally, while
/// cloud credentials only use a local fallback in debug and test builds.
class SecureSessionStorage {
  SecureSessionStorage({
    FlutterSecureStorage? secureStorage,
    this.fallbackDirectoryResolver,
    @visibleForTesting this.isTestEnvironmentOverride,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;
  final String? Function()? fallbackDirectoryResolver;

  @visibleForTesting
  final bool? isTestEnvironmentOverride;

  bool get _allowCloudSessionFallback =>
      isTestEnvironmentOverride ??
      (kDebugMode || LocalVaultFs.isTestEnvironment);

  static const String _activeAccountKey = 'mymoney_secure_active_account_id';
  static const String _lastSignedInKey = 'mymoney_secure_last_account_id';
  static const String _signedInAccountsKey =
      'mymoney_secure_signed_in_account_ids';
  static const String _sessionTokenPrefix = 'mymoney_secure_token_';
  static const String _cloudSessionPrefix = 'mymoney_secure_cloud_session_';
  static const String _fallbackPrefsPrefix = 'mymoney_secure_fallback_';

  Future<String?> readLastSignedInAccountId() => _read(_lastSignedInKey);

  Future<void> writeLastSignedInAccountId(String? accountId) async {
    if (accountId == null || accountId.isEmpty) {
      await _delete(_lastSignedInKey);
    } else {
      await _write(_lastSignedInKey, accountId);
    }
  }

  Future<String?> readActiveAccountId() => _read(_activeAccountKey);

  Future<void> writeActiveAccountId(String? accountId) async {
    if (accountId == null || accountId.isEmpty) {
      await _delete(_activeAccountKey);
    } else {
      await _write(_activeAccountKey, accountId);
    }
  }

  Future<List<String>> readSignedInAccountIds() async {
    final raw = await _read(_signedInAccountsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<String>().where((id) => id.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeSignedInAccountIds(List<String> ids) async {
    final unique = ids.toSet().where((e) => e.isNotEmpty).toList();
    await _write(_signedInAccountsKey, jsonEncode(unique));
  }

  Future<String> issueSessionToken(String accountId) async {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final token = base64UrlEncode(bytes);
    await _write('$_sessionTokenPrefix$accountId', token);
    return token;
  }

  Future<bool> hasSessionToken(String accountId) async {
    final token = await _read('$_sessionTokenPrefix$accountId');
    return token != null && token.isNotEmpty;
  }

  Future<void> revokeSessionToken(String accountId) =>
      _delete('$_sessionTokenPrefix$accountId');

  Future<void> writeCloudSession(
    String accountId,
    CloudAuthSession session,
  ) async {
    final key = '$_cloudSessionPrefix$accountId';
    final value = jsonEncode(session.toMap());
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      if (!_allowCloudSessionFallback) {
        throw StateError(
          'Secure storage is unavailable; the cloud session was not saved.',
        );
      }
      await _writeFallback(key, value);
    }
  }

  Future<CloudAuthSession?> readCloudSession(String accountId) async {
    final key = '$_cloudSessionPrefix$accountId';
    String? raw;
    try {
      raw = await _secureStorage.read(key: key);
    } catch (_) {
      if (_allowCloudSessionFallback) raw = await _readFallback(key);
    }
    if (raw == null && _allowCloudSessionFallback) {
      raw = await _readFallback(key);
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final session = CloudAuthSession.fromMap(decoded);
      if (session.userId.isEmpty ||
          (session.accessToken.isEmpty && session.refreshToken.isEmpty)) {
        return null;
      }
      return session;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCloudSession(String accountId) =>
      _delete('$_cloudSessionPrefix$accountId');

  Future<String?> _read(String key) async {
    try {
      final value = await _secureStorage.read(key: key);
      if (value != null) return value;
    } on MissingPluginException {
      // Headless widget/unit tests fallback below.
    } on PlatformException {
      // Unsigned macOS Keychain builds can raise -34018; fallback safely.
    } catch (_) {
      // Fallback below.
    }
    return _readFallback(key);
  }

  Future<void> _write(String key, String value) async {
    var wroteToSecure = false;
    try {
      await _secureStorage.write(key: key, value: value);
      wroteToSecure = true;
    } on MissingPluginException {
      // Fallback handles persistence in tests.
    } on PlatformException {
      // Unsigned macOS dev builds use local fallback file/prefs.
    } catch (_) {
      // Fallback below.
    }
    if (!wroteToSecure) {
      await _writeFallback(key, value);
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // Ignore secure storage platform errors when clearing.
    }
    await _deleteFallback(key);
  }

  Future<String?> _readFallback(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final prefVal = prefs.getString('$_fallbackPrefsPrefix$key');
    if (prefVal != null) return prefVal;

    final dirPath = fallbackDirectoryResolver?.call();
    if (dirPath != null) {
      final raw = await LocalVaultFs.readFile(
        p.join(dirPath, '.session_vault.json'),
      );
      if (raw != null) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          return map[key] as String?;
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }

  Future<void> _writeFallback(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_fallbackPrefsPrefix$key', value);

    final dirPath = fallbackDirectoryResolver?.call();
    if (dirPath != null) {
      final vaultPath = p.join(dirPath, '.session_vault.json');
      final existingRaw = await LocalVaultFs.readFile(vaultPath);
      Map<String, dynamic> map = {};
      if (existingRaw != null) {
        try {
          map = jsonDecode(existingRaw) as Map<String, dynamic>;
        } catch (_) {
          map = {};
        }
      }
      map[key] = value;
      await LocalVaultFs.writeFile(vaultPath, jsonEncode(map));
    }
  }

  Future<void> _deleteFallback(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_fallbackPrefsPrefix$key');

    final dirPath = fallbackDirectoryResolver?.call();
    if (dirPath != null) {
      final vaultPath = p.join(dirPath, '.session_vault.json');
      final existingRaw = await LocalVaultFs.readFile(vaultPath);
      if (existingRaw != null) {
        try {
          final map = jsonDecode(existingRaw) as Map<String, dynamic>;
          map.remove(key);
          await LocalVaultFs.writeFile(vaultPath, jsonEncode(map));
        } catch (_) {
          // Ignore malformed fallback vault during delete.
        }
      }
    }
  }
}
