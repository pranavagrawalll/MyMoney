import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/services/android_tx_detector_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum OnboardingPermission {
  notifications,
  smsListener,
  overlay,
  camera,
  location,
}

enum PermissionDecision { pending, granted, denied, dontAskAgain }

class PermissionItemSpec {
  final OnboardingPermission id;
  final String title;
  final String rationale;
  final bool androidOnly;

  const PermissionItemSpec({
    required this.id,
    required this.title,
    required this.rationale,
    this.androidOnly = false,
  });
}

/// Manages first-run sequential permission onboarding state.
/// - SMS/Notification Listener and Overlay are strictly Android-only.
/// - Re-prompts only if a permission is neither `granted` nor `dontAskAgain`.
class PermissionOnboardingService {
  PermissionOnboardingService._();

  static final PermissionOnboardingService instance =
      PermissionOnboardingService._();

  static const String _prefPrefix = 'mymoney_perm_decision_v1_';
  static const String _prefCompletedOnce = 'mymoney_perm_onboarding_seen_v1';
  static const MethodChannel _platformChannel =
      MethodChannel('mymoney/permissions');

  @visibleForTesting
  bool? isWebOverride;

  bool get _isWeb => isWebOverride ?? kIsWeb;

  final ValueNotifier<bool> _promptActive = ValueNotifier<bool>(false);
  int _activePromptDepth = 0;

  /// Emits `true` while a sequential permission onboarding flow is checking or
  /// displaying a permission dialog so page tutorials never overlap it.
  ValueListenable<bool> get promptActiveListenable => _promptActive;

  bool get isPromptActive => _promptActive.value;

  void beginPromptFlow() {
    if (_isWeb) return;
    _activePromptDepth++;
    if (!_promptActive.value) {
      _promptActive.value = true;
    }
  }

  void endPromptFlow() {
    if (_isWeb) return;
    if (_activePromptDepth > 0) {
      _activePromptDepth--;
    }
    if (_activePromptDepth == 0 && _promptActive.value) {
      _promptActive.value = false;
    }
  }

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static const List<PermissionItemSpec> allSpecs = [
    PermissionItemSpec(
      id: OnboardingPermission.notifications,
      title: 'Notifications',
      rationale:
          'Get timely alerts for budget limits, autopay debits, and Lent/Borrowed due-date reminders.',
    ),
    PermissionItemSpec(
      id: OnboardingPermission.smsListener,
      title: 'SMS / Notification Listener',
      rationale:
          'Automatically detect UPI and bank transaction alerts on Android so you never miss logging an expense. Strictly on-device.',
      androidOnly: true,
    ),
    PermissionItemSpec(
      id: OnboardingPermission.overlay,
      title: 'Display Over Other Apps',
      rationale:
          'Show a lightweight quick-add prompt right after completing a payment on Android.',
      androidOnly: true,
    ),
    PermissionItemSpec(
      id: OnboardingPermission.camera,
      title: 'Camera (Bill Scan OCR)',
      rationale:
          'Scan paper receipts and invoices directly to extract merchant, total, and line items.',
    ),
    PermissionItemSpec(
      id: OnboardingPermission.location,
      title: 'Location (Regional Defaults)',
      rationale:
          'Used solely to suggest your preferred regional language (English, Hindi, Marathi) and default currency. Never shared.',
    ),
  ];

  static List<PermissionItemSpec> specsForCurrentPlatform() {
    // Web browsers must never show mobile-only permission onboarding prompts.
    if (kIsWeb) return const [];
    return allSpecs
        .where((spec) => !spec.androidOnly || isAndroid)
        .toList();
  }

  Future<PermissionDecision> getDecision(OnboardingPermission perm) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefPrefix${perm.name}');
    return switch (raw) {
      'granted' => PermissionDecision.granted,
      'denied' => PermissionDecision.denied,
      'dontAskAgain' => PermissionDecision.dontAskAgain,
      _ => PermissionDecision.pending,
    };
  }

  Future<void> setDecision(
    OnboardingPermission perm,
    PermissionDecision decision,
  ) async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefPrefix${perm.name}', decision.name);
  }

  Future<List<PermissionItemSpec>> pendingPrompts() async {
    if (_isWeb) return const [];
    final specs = specsForCurrentPlatform();
    final pending = <PermissionItemSpec>[];
    for (final spec in specs) {
      final d = await getDecision(spec.id);
      if (d != PermissionDecision.granted &&
          d != PermissionDecision.dontAskAgain) {
        pending.add(spec);
      }
    }
    return pending;
  }

  Future<bool> hasCompletedInitialRun() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefCompletedOnce) ?? false;
  }

  Future<void> markInitialRunSeen() async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefCompletedOnce, true);
  }

  Future<bool> requestPermission(OnboardingPermission perm) async {
    if (_isWeb) return false;
    bool granted = false;
    try {
      switch (perm) {
        case OnboardingPermission.smsListener:
          if (!isAndroid) return false;
          granted = await AndroidTxDetectorService.instance
              .requestSmsPermission();
          if (!granted) {
            await AndroidTxDetectorService.instance
                .openNotificationListenerSettings();
          }
          break;
        case OnboardingPermission.overlay:
          if (!isAndroid) return false;
          granted =
              await _platformChannel.invokeMethod<bool>('requestOverlay') ??
              false;
          break;
        case OnboardingPermission.notifications:
        case OnboardingPermission.camera:
        case OnboardingPermission.location:
          granted =
              await _platformChannel.invokeMethod<bool>(
                'request',
                {'permission': perm.name},
              ) ??
              false;
          break;
      }
    } catch (_) {
      // Safe fallback when native handler isn't registered on desktop/tests.
      granted = false;
    }

    await setDecision(
      perm,
      granted ? PermissionDecision.granted : PermissionDecision.denied,
    );
    return granted;
  }

  Future<void> resetAll() async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    for (final spec in allSpecs) {
      await prefs.remove('$_prefPrefix${spec.id.name}');
    }
    await prefs.remove(_prefCompletedOnce);
  }
}
