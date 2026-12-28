import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Metadata describing an available GitHub release newer than the running app.
class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String tagName;
  final String releaseName;
  final String releaseNotes;
  final String releaseUrl;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tagName,
    required this.releaseName,
    required this.releaseNotes,
    required this.releaseUrl,
  });
}

typedef UpdateUrlLauncher = Future<bool> Function(Uri uri);

/// Checks GitHub Releases for newer MyMoney versions with offline safety,
/// session-only dismissal (**Later**), and persisted per-release suppression
/// (**Don't Show Again**).
class AppUpdateService extends ChangeNotifier {
  AppUpdateService({this.currentVersion = defaultCurrentVersion});

  static final AppUpdateService instance = AppUpdateService();

  /// Mirrors the semantic version in `pubspec.yaml` (`version: 1.0.0+1`).
  static const String defaultCurrentVersion = '1.0.0';
  static const String githubLatestReleaseApiUrl =
      'https://api.github.com/repos/pranavagrawalll/MyMoney/releases/latest';
  static const String githubReleasesPageUrl =
      'https://github.com/pranavagrawalll/MyMoney/releases';

  static const String _suppressedTagKey = 'mymoney_update_suppressed_tag_v1';

  final String currentVersion;

  AppUpdateInfo? _availableUpdate;
  bool _dismissedForSession = false;
  bool _checking = false;

  AppUpdateInfo? get availableUpdate => _availableUpdate;
  bool get isDismissedForSession => _dismissedForSession;
  bool get isChecking => _checking;
  bool get shouldShowPrompt =>
      _availableUpdate != null && !_dismissedForSession;

  /// Normalizes a version/tag string like `v1.2.3+4` -> `1.2.3`.
  static String normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1).trim();
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx >= 0) v = v.substring(0, plusIdx);
    final dashIdx = v.indexOf('-');
    if (dashIdx >= 0) v = v.substring(0, dashIdx);
    return v.trim();
  }

  /// Parses up to 3 numeric semver parts (`major.minor.patch`).
  static List<int> _parseParts(String raw) {
    final cleaned = normalizeVersion(raw);
    if (cleaned.isEmpty) return const [0, 0, 0];
    final segments = cleaned.split('.');
    return List<int>.generate(3, (i) {
      if (i >= segments.length) return 0;
      final digits = RegExp(r'\d+').stringMatch(segments[i]);
      return int.tryParse(digits ?? '0') ?? 0;
    });
  }

  /// Returns `true` when [latest] is strictly greater than [current].
  static bool isNewerVersion(String latest, String current) {
    final l = _parseParts(latest);
    final c = _parseParts(current);
    for (var i = 0; i < 3; i++) {
      if (l[i] > c[i]) return true;
      if (l[i] < c[i]) return false;
    }
    return false;
  }

  /// Returns `true` if the user previously chose **Don't Show Again** for
  /// [tagName].
  Future<bool> isSuppressed(String tagName) async {
    final normalized = normalizeVersion(tagName);
    if (normalized.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final suppressed = prefs.getString(_suppressedTagKey);
    if (suppressed == null || suppressed.trim().isEmpty) return false;
    return normalizeVersion(suppressed) == normalized;
  }

  /// Queries GitHub Releases API and returns [AppUpdateInfo] if a newer,
  /// non-suppressed version is available. Safely returns `null` when offline,
  /// rate-limited, or on any error.
  Future<AppUpdateInfo?> checkForUpdate({
    http.Client? client,
    String? currentVersionOverride,
    Duration timeout = const Duration(seconds: 5),
    bool ignoreSuppression = false,
  }) async {
    if (_checking) return _availableUpdate;
    _checking = true;
    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      final response = await httpClient
          .get(
            Uri.parse(githubLatestReleaseApiUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'MyMoney-App',
            },
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final tagName = (decoded['tag_name'] as String?)?.trim() ?? '';
      if (tagName.isEmpty) return null;

      final running = currentVersionOverride ?? currentVersion;
      if (!isNewerVersion(tagName, running)) {
        _availableUpdate = null;
        notifyListeners();
        return null;
      }

      if (!ignoreSuppression && await isSuppressed(tagName)) {
        _availableUpdate = null;
        notifyListeners();
        return null;
      }

      final htmlUrl = (decoded['html_url'] as String?)?.trim();
      final releaseName = (decoded['name'] as String?)?.trim();
      final body = (decoded['body'] as String?)?.trim() ?? '';

      final info = AppUpdateInfo(
        currentVersion: normalizeVersion(running),
        latestVersion: normalizeVersion(tagName),
        tagName: tagName,
        releaseName: (releaseName != null && releaseName.isNotEmpty)
            ? releaseName
            : tagName,
        releaseNotes: body,
        releaseUrl: (htmlUrl != null && htmlUrl.isNotEmpty)
            ? htmlUrl
            : githubReleasesPageUrl,
      );

      _availableUpdate = info;
      _dismissedForSession = false;
      notifyListeners();
      return info;
    } catch (_) {
      // Offline, timeout, or invalid payload — never crash or block startup.
      return null;
    } finally {
      _checking = false;
      if (ownsClient) httpClient.close();
    }
  }

  /// Dismisses the notification/popup for the current app session (**Later**).
  void dismissTemporarily() {
    _dismissedForSession = true;
    notifyListeners();
  }

  /// Permanently suppresses the update prompt for [tagName] (**Don't Show
  /// Again**) until a newer release tag is published.
  Future<void> dontShowAgain(String tagName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_suppressedTagKey, tagName.trim());
    _dismissedForSession = true;
    _availableUpdate = null;
    notifyListeners();
  }

  /// Opens the GitHub release page (falling back to the main releases page).
  Future<bool> openReleasesPage({
    String? url,
    UpdateUrlLauncher? launcher,
  }) async {
    final target = (url != null && url.trim().isNotEmpty)
        ? url.trim()
        : (_availableUpdate?.releaseUrl ?? githubReleasesPageUrl);
    final uri = Uri.tryParse(target) ?? Uri.parse(githubReleasesPageUrl);
    if (launcher != null) {
      return launcher(uri);
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void resetForTest({AppUpdateInfo? availableUpdate}) {
    _availableUpdate = availableUpdate;
    _dismissedForSession = false;
    _checking = false;
    notifyListeners();
  }
}
