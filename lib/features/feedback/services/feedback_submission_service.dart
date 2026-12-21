import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';

class FeedbackSubmissionService {
  FeedbackSubmissionService({
    http.Client? client,
    SecureSessionStorage? sessionStorage,
  }) : _client = client ?? http.Client(),
       _sessionStorage = sessionStorage ?? SecureSessionStorage();

  final http.Client _client;
  final SecureSessionStorage _sessionStorage;

  void close() => _client.close();

  Future<void> submit({
    required UserAccount account,
    required String type,
    required String title,
    required String message,
    int? rating,
    String? contactEmail,
    Uint8List? screenshot,
    String? screenshotName,
  }) async {
    final cleanTitle = title.trim();
    final cleanMessage = message.trim();
    if (!const {
      'Bug Report',
      'Feature Request',
      'UI/UX Suggestion',
      'General Feedback',
    }.contains(type)) {
      throw ArgumentError('Choose a valid feedback type.');
    }
    if (cleanTitle.length < 3 || cleanTitle.length > 120) {
      throw ArgumentError('Title must be between 3 and 120 characters.');
    }
    if (cleanMessage.length < 10 || cleanMessage.length > 5000) {
      throw ArgumentError('Message must be between 10 and 5,000 characters.');
    }
    if (rating != null && (rating < 1 || rating > 5)) {
      throw ArgumentError('Rating must be between 1 and 5.');
    }
    final cleanEmail = contactEmail?.trim();
    if (cleanEmail != null &&
        cleanEmail.isNotEmpty &&
        (cleanEmail.length > 254 ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail))) {
      throw ArgumentError('Enter a valid contact email address.');
    }
    if (screenshot != null && screenshot.length > 3 * 1024 * 1024) {
      throw ArgumentError('Screenshot must be 3 MB or smaller.');
    }
    final extension = screenshotName?.split('.').last.toLowerCase();
    if (screenshot != null &&
        !const {'png', 'jpg', 'jpeg', 'webp'}.contains(extension)) {
      throw ArgumentError('Screenshot must be a PNG, JPG, or WebP image.');
    }
    if (screenshot != null && !_hasImageSignature(screenshot, extension!)) {
      throw ArgumentError('The selected screenshot is not a valid image file.');
    }

    final config = await CloudSyncConfig.load();
    if (!config.hasSupabase) {
      throw StateError('Feedback needs an active Supabase connection.');
    }
    var session = await _sessionStorage.readCloudSession(account.id);
    if (session == null) {
      throw StateError(
        'Sign in online to your verified account before submitting feedback.',
      );
    }
    if (session.accessToken.isEmpty && session.refreshToken.isNotEmpty) {
      session = await SupabaseAuthBridge(client: _client)
          .refreshSession(refreshToken: session.refreshToken, config: config);
      if (session == null) {
        throw StateError(
          'Your cloud session expired. Sign in again to continue.',
        );
      }
      await _sessionStorage.writeCloudSession(account.id, session);
    }
    if (session.accessToken.isEmpty) {
      throw StateError(
        'A verified cloud session is required to submit feedback.',
      );
    }

    final feedbackId = _newUuid();
    String? attachmentPath;
    if (screenshot != null) {
      final upload = await _uploadScreenshot(
        config: config,
        session: session,
        accountId: account.id,
        feedbackId: feedbackId,
        name: screenshotName ?? 'screenshot.png',
        bytes: screenshot,
      );
      attachmentPath = upload.$1;
      session = upload.$2;
    }

    final url = Uri.parse(
      '${config.normalizedSupabaseUrl}/rest/v1/app_feedback',
    );
    final body = jsonEncode({
      'id': feedbackId,
      'user_id': session.userId,
      'feedback_type': type,
      'rating': rating,
      'title': cleanTitle,
      'message': cleanMessage,
      'contact_email': cleanEmail?.isNotEmpty == true ? cleanEmail : null,
      'attachment_path': attachmentPath,
    });
    Future<http.Response> send(String token) => _client
        .post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'apikey': config.supabaseAnonKey.trim(),
            'Authorization': 'Bearer $token',
            'Prefer': 'return=minimal',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 15));
    var response = await send(session.accessToken);
    if (response.statusCode == 401 && session.refreshToken.isNotEmpty) {
      final refreshed = await SupabaseAuthBridge(client: _client)
          .refreshSession(refreshToken: session.refreshToken, config: config);
      if (refreshed != null) {
        session = refreshed;
        await _sessionStorage.writeCloudSession(account.id, refreshed);
        response = await send(session.accessToken);
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(response));
    }
  }

  Future<(String, CloudAuthSession)> _uploadScreenshot({
    required CloudSyncConfig config,
    required CloudAuthSession session,
    required String accountId,
    required String feedbackId,
    required String name,
    required Uint8List bytes,
  }) async {
    final extension = name.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => 'image/png',
    };
    final safeExtension = extension == 'jpeg' ? 'jpg' : extension;
    final path = '${session.userId}/$feedbackId.$safeExtension';
    final encodedPath = path.split('/').map(Uri.encodeComponent).join('/');
    final url = Uri.parse(
      '${config.normalizedSupabaseUrl}/storage/v1/object/app-feedback-attachments/$encodedPath',
    );
    Future<http.Response> send(String bearer) => _client
        .post(
          url,
          headers: {
            'Content-Type': mime,
            'apikey': config.supabaseAnonKey.trim(),
            'Authorization': 'Bearer $bearer',
            'x-upsert': 'false',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 20));
    var response = await send(session.accessToken);
    if (response.statusCode == 401 && session.refreshToken.isNotEmpty) {
      final refreshed = await SupabaseAuthBridge(client: _client)
          .refreshSession(refreshToken: session.refreshToken, config: config);
      if (refreshed != null) {
        await _sessionStorage.writeCloudSession(accountId, refreshed);
        session = refreshed;
        response = await send(refreshed.accessToken);
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Screenshot could not be uploaded. Please try again.');
    }
    return (path, session);
  }

  String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  String _friendlyError(http.Response response) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      return 'Your account is not authorized to submit feedback. Sign in again or contact support.';
    }
    if (response.statusCode >= 500) {
      return 'Feedback service is temporarily unavailable. Your submission was not saved; try again later.';
    }
    if (response.statusCode == 404) {
      final details = _postgrestErrorDetails(response.body);
      developer.log(
        'Feedback insert returned 404 for public.app_feedback. '
        'Apply migration 20261222000000_app_feedback.sql. '
        'PostgREST code: ${details.$1 ?? 'unknown'}; '
        'message: ${details.$2 ?? 'no PostgREST error details'}',
        name: 'MyMoney.Feedback',
      );
      return 'Feedback is not set up on this server yet. The required Supabase migration may not be deployed; please try again later.';
    }
    return 'Feedback could not be saved (${response.statusCode}). Check your connection and try again.';
  }

  (String?, String?) _postgrestErrorDetails(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final code = decoded['code']?.toString();
        final message = decoded['message']?.toString();
        return (
          code?.substring(0, min(code.length, 80)),
          message?.substring(0, min(message.length, 400)),
        );
      }
    } catch (_) {
      // Avoid exposing a malformed response body in the user-facing message.
    }
    return (null, null);
  }

  bool _hasImageSignature(Uint8List bytes, String? extension) {
    bool startsWith(List<int> signature) {
      if (bytes.length < signature.length) return false;
      for (var index = 0; index < signature.length; index += 1) {
        if (bytes[index] != signature[index]) return false;
      }
      return true;
    }

    return switch (extension) {
      'png' => startsWith(const [137, 80, 78, 71, 13, 10, 26, 10]),
      'jpg' || 'jpeg' => startsWith(const [255, 216, 255]),
      'webp' =>
        bytes.length >= 12 &&
            startsWith(const [82, 73, 70, 70]) &&
            bytes[8] == 87 &&
            bytes[9] == 69 &&
            bytes[10] == 66 &&
            bytes[11] == 80,
      _ => false,
    };
  }
}
