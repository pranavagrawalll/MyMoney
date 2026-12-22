import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';

class SupportSubmissionResult {
  final String referenceId;
  final bool savedToCloud;
  final bool emailDelivered;
  final Uri mailtoUri;
  final String formattedBody;
  final String statusMessage;

  const SupportSubmissionResult({
    required this.referenceId,
    required this.savedToCloud,
    required this.emailDelivered,
    required this.mailtoUri,
    required this.formattedBody,
    required this.statusMessage,
  });
}

class FeedbackSubmissionService {
  static const String supportEmail = 'getmymoney.app@gmail.com';
  static const String appVersion = 'v1.0.0';
  static const List<String> supportCategories = [
    'Sync',
    'Balance',
    'Transactions',
    'Investments',
    'Bills',
    'Account',
    'Other',
  ];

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

  static String currentPlatformLabel() {
    if (kIsWeb) return 'Web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
  }

  static String formatSupportMessage({
    required String referenceId,
    required String category,
    required List<String> bulletPoints,
    required UserAccount account,
    String? platformLabel,
    DateTime? timestampUtc,
    String? screenshotName,
  }) {
    final cleanPoints = bulletPoints
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final platform = platformLabel ?? currentPlatformLabel();
    final ts = (timestampUtc ?? DateTime.now()).toUtc().toIso8601String();
    final buffer = StringBuffer()
      ..writeln('Reference ID: $referenceId')
      ..writeln('Category: $category')
      ..writeln('')
      ..writeln('Issue Details:');
    for (var i = 0; i < cleanPoints.length; i++) {
      buffer.writeln('• ${cleanPoints[i]}');
    }
    if (screenshotName != null && screenshotName.trim().isNotEmpty) {
      buffer
        ..writeln('')
        ..writeln('Attachment: ${screenshotName.trim()}');
    }
    buffer
      ..writeln('')
      ..writeln('---')
      ..writeln('Account Email: ${account.email}')
      ..writeln('App Version: $appVersion')
      ..writeln('Platform: $platform')
      ..writeln('Timestamp (UTC): $ts');
    return buffer.toString().trim();
  }

  static Uri buildSupportMailtoUri({
    required String referenceId,
    required String category,
    required String summary,
    required String formattedBody,
  }) {
    final cleanSummary = summary.trim();
    final subject =
        '[MyMoney Support | $category] $cleanSummary ($referenceId)';
    return Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: _encodeQueryParameters({
        'subject': subject,
        'body': formattedBody,
      }),
    );
  }

  static String _encodeQueryParameters(Map<String, String> params) => params
      .entries
      .map(
        (e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&');

  Future<SupportSubmissionResult> submitSupportRequest({
    required UserAccount account,
    required String category,
    required String summary,
    required List<String> bulletPoints,
    Uint8List? screenshot,
    String? screenshotName,
    String? platformLabel,
    DateTime? timestampUtc,
  }) async {
    if (!supportCategories.contains(category)) {
      throw ArgumentError('Choose a valid issue category.');
    }
    final cleanSummary = summary.trim();
    if (cleanSummary.length < 3 || cleanSummary.length > 90) {
      throw ArgumentError('Subject must be between 3 and 90 characters.');
    }
    final cleanPoints = bulletPoints
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (cleanPoints.isEmpty) {
      throw ArgumentError('Add at least one issue detail bullet point.');
    }
    final combinedLength = cleanPoints.fold<int>(0, (s, e) => s + e.length);
    if (combinedLength < 6) {
      throw ArgumentError('Please describe the issue in a bit more detail.');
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

    final feedbackId = _newUuid();
    final referenceId =
        'MM-SUP-${feedbackId.replaceAll('-', '').substring(0, 6).toUpperCase()}';
    final formattedBody = formatSupportMessage(
      referenceId: referenceId,
      category: category,
      bulletPoints: cleanPoints,
      account: account,
      platformLabel: platformLabel,
      timestampUtc: timestampUtc,
      screenshotName: screenshotName,
    );
    final mailtoUri = buildSupportMailtoUri(
      referenceId: referenceId,
      category: category,
      summary: cleanSummary,
      formattedBody: formattedBody,
    );

    final config = await CloudSyncConfig.load();
    var savedToCloud = false;
    var emailDelivered = false;

    if (config.hasSupabase) {
      var session = await _sessionStorage.readCloudSession(account.id);
      if (session != null &&
          session.accessToken.isEmpty &&
          session.refreshToken.isNotEmpty) {
        session = await SupabaseAuthBridge(client: _client)
            .refreshSession(refreshToken: session.refreshToken, config: config);
        if (session != null) {
          await _sessionStorage.writeCloudSession(account.id, session);
        }
      }

      if (session != null && session.accessToken.isNotEmpty) {
        var activeSession = session;
        String? attachmentPath;
        if (screenshot != null) {
          try {
            final upload = await _uploadScreenshot(
              config: config,
              session: activeSession,
              accountId: account.id,
              feedbackId: feedbackId,
              name: screenshotName ?? 'support.png',
              bytes: screenshot,
            );
            attachmentPath = upload.$1;
            activeSession = upload.$2;
          } catch (_) {
            // Attachment upload failure must not block support ticket delivery.
          }
        }

        final dbTitle = '[Help & Support | $category] $cleanSummary';
        final safeTitle = dbTitle.length > 120
            ? dbTitle.substring(0, 120)
            : dbTitle;
        final safeMessage = formattedBody.length > 5000
            ? formattedBody.substring(0, 5000)
            : formattedBody;

        final url = Uri.parse(
          '${config.normalizedSupabaseUrl}/rest/v1/app_feedback',
        );
        final body = jsonEncode({
          'id': feedbackId,
          'user_id': activeSession.userId,
          'feedback_type': 'Bug Report',
          'rating': null,
          'title': safeTitle,
          'message': safeMessage,
          'contact_email': account.email.isNotEmpty ? account.email : null,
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

        try {
          var response = await send(activeSession.accessToken);
          if (response.statusCode == 401 &&
              activeSession.refreshToken.isNotEmpty) {
            final refreshed = await SupabaseAuthBridge(client: _client)
                .refreshSession(
                  refreshToken: activeSession.refreshToken,
                  config: config,
                );
            if (refreshed != null) {
              activeSession = refreshed;
              await _sessionStorage.writeCloudSession(account.id, refreshed);
              response = await send(activeSession.accessToken);
            }
          }
          if (response.statusCode >= 200 && response.statusCode < 300) {
            savedToCloud = true;
          }
        } catch (_) {
          // Offline or unreachable — fall back cleanly to mailto.
        }

        if (savedToCloud) {
          try {
            final fnUri = Uri.parse(
              '${config.normalizedSupabaseUrl}/functions/v1/notify-feedback',
            );
            final fnRes = await _client
                .post(
                  fnUri,
                  headers: {
                    'Content-Type': 'application/json',
                    'apikey': config.supabaseAnonKey.trim(),
                    'Authorization': 'Bearer ${activeSession.accessToken}',
                  },
                  body: jsonEncode({
                    'to': supportEmail,
                    'reference_id': referenceId,
                    'record': {
                      'feedback_type': 'Help & Support - $category',
                      'title': safeTitle,
                      'message': safeMessage,
                      'allow_follow_up': true,
                      'contact_email': account.email,
                      'created_at':
                          (timestampUtc ?? DateTime.now()).toUtc().toIso8601String(),
                    },
                  }),
                )
                .timeout(const Duration(seconds: 10));
            if (fnRes.statusCode >= 200 && fnRes.statusCode < 300) {
              emailDelivered = true;
            }
          } catch (_) {
            // Optional server-side email trigger; mailto fallback stays ready.
          }
        }
      }
    }

    final statusMessage = emailDelivered
        ? 'Support ticket $referenceId saved & emailed to $supportEmail.'
        : savedToCloud
        ? 'Support ticket $referenceId saved. You can also send it directly via your email app to $supportEmail.'
        : 'Ready to send ticket $referenceId to $supportEmail using your email app.';

    return SupportSubmissionResult(
      referenceId: referenceId,
      savedToCloud: savedToCloud,
      emailDelivered: emailDelivered,
      mailtoUri: mailtoUri,
      formattedBody: formattedBody,
      statusMessage: statusMessage,
    );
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
