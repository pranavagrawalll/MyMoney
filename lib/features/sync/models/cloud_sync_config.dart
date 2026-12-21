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
  final String whatsAppBusinessNumber;
  final bool autoSyncEnabled;
  final bool profileSettingsSyncEnabled;

  const CloudSyncConfig({
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
    this.otpWebhookUrl = '',
    this.whatsAppBusinessNumber = '',
    this.autoSyncEnabled = true,
    this.profileSettingsSyncEnabled = false,
  });

  static const String defaultSupabaseUrl =
      'https://sqfmybmrgkjygxnvwwyo.supabase.co';
  static const String defaultSupabaseAnonKey =
      'sb_publishable_f9tNCW-xh3MKtZyzZPBR7g_TNXAwiKp';

  static const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String _envOtpWebhookUrl = String.fromEnvironment(
    'OTP_WEBHOOK_URL',
  );
  static const String _envWhatsAppBusinessNumber = String.fromEnvironment(
    'WHATSAPP_BUSINESS_NUMBER',
  );

  static String get resolvedDefaultSupabaseUrl =>
      _envSupabaseUrl.isNotEmpty ? _envSupabaseUrl : defaultSupabaseUrl;

  static String get resolvedDefaultSupabaseAnonKey =>
      _envSupabaseAnonKey.isNotEmpty
      ? _envSupabaseAnonKey
      : defaultSupabaseAnonKey;

  static const String _prefKey = 'mymoney_cloud_sync_config_v1';

  bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  bool get hasWebhookOtp => otpWebhookUrl.trim().isNotEmpty;

  bool get hasWhatsAppReverseOtp => whatsAppBusinessNumber.trim().isNotEmpty;

  bool get hasLiveOtpProvider => hasSupabase || hasWebhookOtp;

  String get normalizedSupabaseUrl {
    final u = supabaseUrl.trim();
    return u.endsWith('/') ? u.substring(0, u.length - 1) : u;
  }

  CloudSyncConfig copyWith({
    String? supabaseUrl,
    String? supabaseAnonKey,
    String? otpWebhookUrl,
    String? whatsAppBusinessNumber,
    bool? autoSyncEnabled,
    bool? profileSettingsSyncEnabled,
  }) {
    return CloudSyncConfig(
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabaseAnonKey: supabaseAnonKey ?? this.supabaseAnonKey,
      otpWebhookUrl: otpWebhookUrl ?? this.otpWebhookUrl,
      whatsAppBusinessNumber:
          whatsAppBusinessNumber ?? this.whatsAppBusinessNumber,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      profileSettingsSyncEnabled:
          profileSettingsSyncEnabled ?? this.profileSettingsSyncEnabled,
    );
  }

  Map<String, dynamic> toMap() => {
    'supabaseUrl': supabaseUrl.trim(),
    'supabaseAnonKey': supabaseAnonKey.trim(),
    'otpWebhookUrl': otpWebhookUrl.trim(),
    'whatsAppBusinessNumber': whatsAppBusinessNumber.trim(),
    'autoSyncEnabled': autoSyncEnabled,
    'profileSettingsSyncEnabled': profileSettingsSyncEnabled,
  };

  factory CloudSyncConfig.fromMap(Map<String, dynamic> map) {
    final storedUrl = (map['supabaseUrl'] as String? ?? '').trim();
    final storedKey = (map['supabaseAnonKey'] as String? ?? '').trim();
    final storedWebhook = (map['otpWebhookUrl'] as String? ?? '').trim();
    final storedWhatsApp = (map['whatsAppBusinessNumber'] as String? ?? '')
        .trim();
    return CloudSyncConfig(
      supabaseUrl: storedUrl.isNotEmpty
          ? storedUrl
          : resolvedDefaultSupabaseUrl,
      supabaseAnonKey: storedKey.isNotEmpty
          ? storedKey
          : resolvedDefaultSupabaseAnonKey,
      otpWebhookUrl: storedWebhook.isNotEmpty
          ? storedWebhook
          : _envOtpWebhookUrl,
      whatsAppBusinessNumber: storedWhatsApp.isNotEmpty
          ? storedWhatsApp
          : _envWhatsAppBusinessNumber,
      autoSyncEnabled: map['autoSyncEnabled'] as bool? ?? true,
      profileSettingsSyncEnabled:
          map['profileSettingsSyncEnabled'] as bool? ?? false,
    );
  }

  static Future<CloudSyncConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw == null || raw.isEmpty) {
      return CloudSyncConfig(
        supabaseUrl: resolvedDefaultSupabaseUrl,
        supabaseAnonKey: resolvedDefaultSupabaseAnonKey,
        otpWebhookUrl: _envOtpWebhookUrl,
        whatsAppBusinessNumber: _envWhatsAppBusinessNumber,
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CloudSyncConfig.fromMap(decoded);
    } catch (_) {
      return CloudSyncConfig(
        supabaseUrl: resolvedDefaultSupabaseUrl,
        supabaseAnonKey: resolvedDefaultSupabaseAnonKey,
        otpWebhookUrl: _envOtpWebhookUrl,
        whatsAppBusinessNumber: _envWhatsAppBusinessNumber,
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
