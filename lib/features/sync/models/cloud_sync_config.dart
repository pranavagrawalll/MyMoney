import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Free-tier cloud backend configuration for Supabase Auth + Postgres RLS Sync
/// and optional custom SMTP/SMS OTP webhook relay.
///
/// Supports compile-time `--dart-define` values (`SUPABASE_URL`,
/// `SUPABASE_ANON_KEY`, `OTP_WEBHOOK_URL`) as well as runtime configuration
/// persisted per installation.
class CloudSyncConfig {
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String otpWebhookUrl;
  final bool autoSyncEnabled;

  const CloudSyncConfig({
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
    this.otpWebhookUrl = '',
    this.autoSyncEnabled = true,
  });

  static const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String _envOtpWebhookUrl = String.fromEnvironment(
    'OTP_WEBHOOK_URL',
  );

  static const String _prefKey = 'mymoney_cloud_sync_config_v1';

  bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  bool get hasWebhookOtp => otpWebhookUrl.trim().isNotEmpty;

  bool get hasLiveOtpProvider => hasSupabase || hasWebhookOtp;

  String get normalizedSupabaseUrl {
    final u = supabaseUrl.trim();
    return u.endsWith('/') ? u.substring(0, u.length - 1) : u;
  }

  CloudSyncConfig copyWith({
    String? supabaseUrl,
    String? supabaseAnonKey,
    String? otpWebhookUrl,
    bool? autoSyncEnabled,
  }) {
    return CloudSyncConfig(
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabaseAnonKey: supabaseAnonKey ?? this.supabaseAnonKey,
      otpWebhookUrl: otpWebhookUrl ?? this.otpWebhookUrl,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
    );
  }

  Map<String, dynamic> toMap() => {
    'supabaseUrl': supabaseUrl.trim(),
    'supabaseAnonKey': supabaseAnonKey.trim(),
    'otpWebhookUrl': otpWebhookUrl.trim(),
    'autoSyncEnabled': autoSyncEnabled,
  };

  factory CloudSyncConfig.fromMap(Map<String, dynamic> map) {
    return CloudSyncConfig(
      supabaseUrl: map['supabaseUrl'] as String? ?? _envSupabaseUrl,
      supabaseAnonKey: map['supabaseAnonKey'] as String? ?? _envSupabaseAnonKey,
      otpWebhookUrl: map['otpWebhookUrl'] as String? ?? _envOtpWebhookUrl,
      autoSyncEnabled: map['autoSyncEnabled'] as bool? ?? true,
    );
  }

  static Future<CloudSyncConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw == null || raw.isEmpty) {
      return const CloudSyncConfig(
        supabaseUrl: _envSupabaseUrl,
        supabaseAnonKey: _envSupabaseAnonKey,
        otpWebhookUrl: _envOtpWebhookUrl,
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = CloudSyncConfig.fromMap(decoded);
      return CloudSyncConfig(
        supabaseUrl: loaded.supabaseUrl.isNotEmpty
            ? loaded.supabaseUrl
            : _envSupabaseUrl,
        supabaseAnonKey: loaded.supabaseAnonKey.isNotEmpty
            ? loaded.supabaseAnonKey
            : _envSupabaseAnonKey,
        otpWebhookUrl: loaded.otpWebhookUrl.isNotEmpty
            ? loaded.otpWebhookUrl
            : _envOtpWebhookUrl,
        autoSyncEnabled: loaded.autoSyncEnabled,
      );
    } catch (_) {
      return const CloudSyncConfig(
        supabaseUrl: _envSupabaseUrl,
        supabaseAnonKey: _envSupabaseAnonKey,
        otpWebhookUrl: _envOtpWebhookUrl,
      );
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(toMap()));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}
