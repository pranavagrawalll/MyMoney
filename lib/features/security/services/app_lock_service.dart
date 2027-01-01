import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mymoney/features/security/services/web_passkey_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef AppLockVerifier = Future<bool> Function(String reason);
typedef AppLockCapabilityChecker = Future<bool> Function();

class AppLockService extends ChangeNotifier {
  AppLockService({
    this._localAuth,
    this._verifier,
    this._capabilityChecker,
    WebPasskeyBridge? webPasskeyBridge,
    this._isWebOverride,
  }) : _webPasskeyBridge = webPasskeyBridge ?? createDefaultWebPasskeyBridge();

  static final AppLockService instance = AppLockService();

  static const String _prefPrefix = 'mymoney_app_lock_enabled_v1_';
  static const String _pinPrefix = 'mymoney_app_lock_pin_hash_v1_';
  static const String _webCredPrefix = 'mymoney_web_passkey_cred_v1_';
  static const String _promptedSetupPrefix = 'mymoney_app_pwd_prompted_v1_';

  final LocalAuthentication? _localAuth;
  final AppLockVerifier? _verifier;
  final AppLockCapabilityChecker? _capabilityChecker;
  final WebPasskeyBridge _webPasskeyBridge;
  final bool? _isWebOverride;

  bool get _isWeb => _isWebOverride ?? kIsWeb;

  bool _enabled = false;
  bool _isLocked = false;
  bool _supported = false;
  bool _hasFallbackPin = false;
  bool _loaded = false;
  bool _needsMandatorySetup = false;
  bool _needsOptionalSetupPrompt = false;
  int _externalPickerSuppressionDepth = 0;
  String? _accountId;

  bool get isEnabled => _enabled;
  bool get isLocked =>
      (_enabled && _isLocked) ||
      _needsMandatorySetup ||
      _needsOptionalSetupPrompt;
  bool get needsMandatorySetup => _needsMandatorySetup;
  bool get needsOptionalSetupPrompt => _needsOptionalSetupPrompt;
  bool get needsSetupPrompt =>
      _needsMandatorySetup || _needsOptionalSetupPrompt;
  bool get isSupported => _supported;
  bool get hasFallbackPin => _hasFallbackPin;
  bool get hasAppPassword => _hasFallbackPin;
  bool get isLoaded => _loaded;
  bool get isSuppressedForExternalPicker =>
      _externalPickerSuppressionDepth > 0;

  /// Suppresses lifecycle-triggered locking while an external system UI
  /// (file picker, camera/gallery, save dialog, or share sheet) is open.
  void setSuppressAppLockForExternalPicker(bool suppress) {
    if (suppress) {
      _externalPickerSuppressionDepth++;
    } else if (_externalPickerSuppressionDepth > 0) {
      _externalPickerSuppressionDepth--;
    }
  }

  /// Runs [action] while suppressing lifecycle-triggered app locking,
  /// restoring normal locking safely once [action] completes or throws.
  Future<T> runWithExternalPickerGuard<T>(Future<T> Function() action) async {
    setSuppressAppLockForExternalPicker(true);
    try {
      return await action();
    } finally {
      setSuppressAppLockForExternalPicker(false);
    }
  }

  LocalAuthentication get _auth => _localAuth ?? LocalAuthentication();

  String _prefKey(String? accountId) =>
      '$_prefPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _pinKey(String? accountId) =>
      '$_pinPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _webCredKey(String? accountId) =>
      '$_webCredPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _promptedSetupKey(String? accountId) =>
      '$_promptedSetupPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _hashPin(String pin, String? accountId) {
    final salt = (accountId ?? _accountId ?? 'default').trim();
    return sha256.convert(utf8.encode('mymoney_pin:$salt:$pin')).toString();
  }

  Future<void> load({
    String? accountId,
    bool requireLockWhenConfigured = false,
  }) async {
    _accountId = accountId;
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefKey(accountId)) ?? false;
    final savedPin = prefs.getString(_pinKey(accountId));
    _hasFallbackPin = savedPin != null && savedPin.isNotEmpty;
    _supported = await _checkSupport();
    _loaded = true;
    // Lock on fresh launch if enabled and device supports biometrics or has a fallback PIN.
    if ((_enabled && (_supported || _hasFallbackPin)) ||
        (requireLockWhenConfigured && _hasFallbackPin)) {
      _enabled = true;
      _isLocked = true;
      _needsMandatorySetup = false;
    } else if (_enabled && !_supported && !_hasFallbackPin) {
      _isLocked = false;
      _needsMandatorySetup = false;
    }
    notifyListeners();
  }

  /// Ensures a separate App Lock PIN / App Password or Passkey is configured
  /// on persistent launches so returning users never bypass device lock.
  void requireMandatoryLockSetupIfUnconfigured() {
    if (_enabled && (_supported || _hasFallbackPin)) {
      _isLocked = true;
      _needsMandatorySetup = false;
      _needsOptionalSetupPrompt = false;
    } else if (_hasFallbackPin) {
      _enabled = true;
      _isLocked = true;
      _needsMandatorySetup = false;
      _needsOptionalSetupPrompt = false;
    } else {
      _needsMandatorySetup = true;
      _needsOptionalSetupPrompt = false;
    }
    notifyListeners();
  }

  /// Prompts first-time / new-device users (once per device+account) to set
  /// up an App Password (and optionally Passkey/Biometrics) so they never have
  /// to re-enter their account login password on every open/lock cycle.
  Future<void> promptAppPasswordSetupIfUnconfigured({
    String? accountId,
  }) async {
    final resolvedId = (accountId ?? _accountId)?.trim();
    if (resolvedId == null || resolvedId.isEmpty) return;
    if (_enabled || _hasFallbackPin) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_promptedSetupKey(resolvedId)) ?? false) return;
    _needsOptionalSetupPrompt = true;
    notifyListeners();
  }

  /// Allows users to skip the optional first-time App Password prompt for now.
  Future<void> dismissOptionalSetupPrompt({String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_promptedSetupKey(accountId), true);
    _needsOptionalSetupPrompt = false;
    _isLocked = false;
    notifyListeners();
  }

  /// Completes separate App Password / PIN setup (enabling lock immediately
  /// without forcing the user to sign in with their account password again).
  Future<void> completeMandatoryPinSetup(
    String pin, {
    String? accountId,
  }) async {
    await setAppPassword(pin, accountId: accountId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey(accountId), true);
    await prefs.setBool(_promptedSetupKey(accountId), true);
    _enabled = true;
    _needsMandatorySetup = false;
    _needsOptionalSetupPrompt = false;
    _isLocked = false;
    notifyListeners();
  }

  /// Stores a hashed App Password (4+ chars, numeric PIN or alphanumeric) used
  /// for fast local app unlocks and unhiding masked widget balances.
  Future<void> setAppPassword(String password, {String? accountId}) =>
      setFallbackPin(password, accountId: accountId);

  /// Verifies the stored App Password / PIN without unlocking the main app
  /// (useful for widget privacy unhide checks).
  Future<bool> checkAppPassword(String password, {String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    final savedHash = prefs.getString(_pinKey(accountId));
    if (savedHash == null || savedHash.isEmpty) return false;
    return savedHash == _hashPin(password.trim(), accountId);
  }

  /// Verifies device biometric / passkey without mutating lock state (useful
  /// for sensitive actions like unhiding masked widget amounts).
  Future<bool> verifyDevicePasskey({
    String reason = 'Verify to reveal MyMoney amounts',
    String? accountId,
  }) async {
    final supported = await _checkSupport();
    _supported = supported;
    if (!supported) return false;
    return _verify(reason, accountId: accountId);
  }

  Future<bool> _checkSupport() async {
    if (_capabilityChecker != null) return _capabilityChecker();
    if (_isWeb) {
      return _webPasskeyBridge.isSupported();
    }
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _verify(String reason, {String? accountId}) async {
    if (_verifier != null) return _verifier(reason);
    if (_isWeb) {
      final prefs = await SharedPreferences.getInstance();
      final credId = prefs.getString(_webCredKey(accountId));
      if (credId == null || credId.isEmpty) return false;
      return _webPasskeyBridge.verifyCredential(credentialId: credId);
    }
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Prompts device authentication (or WebAuthn passkey enrollment on Web)
  /// before turning ON App Lock / Passkey.
  Future<({bool success, String? message})> enable({
    String? accountId,
    String? displayName,
  }) async {
    if (accountId != null) _accountId = accountId;
    final supported = await _checkSupport();
    _supported = supported;
    if (!supported) {
      notifyListeners();
      return (
        success: false,
        message: _isWeb
            ? 'Passkey is not available in this browser session. You can continue signing in with your password or OTP.'
            : 'No biometric or device screen lock is configured on this device.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (_isWeb && _verifier == null) {
      final resolvedId = (accountId ?? _accountId ?? 'default').trim();
      final credId = await _webPasskeyBridge.createCredential(
        accountId: resolvedId,
        displayName: displayName ?? resolvedId,
      );
      if (credId == null || credId.isEmpty) {
        return (success: false, message: 'Passkey setup cancelled.');
      }
      await prefs.setString(_webCredKey(accountId), credId);
    } else {
      final ok = await _verify(
        'Verify to enable MyMoney App Lock',
        accountId: accountId,
      );
      if (!ok) {
        return (success: false, message: 'Verification cancelled.');
      }
    }
    await prefs.setBool(_prefKey(accountId), true);
    _enabled = true;
    _isLocked = false;
    notifyListeners();
    return (success: true, message: null);
  }

  /// Prompts device authentication before turning OFF App Lock.
  Future<({bool success, String? message})> disable({
    String? accountId,
  }) async {
    if (accountId != null) _accountId = accountId;
    if (_supported) {
      final ok = await _verify(
        'Verify to disable MyMoney App Lock',
        accountId: accountId,
      );
      if (!ok) {
        return (success: false, message: 'Verification cancelled.');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey(accountId), false);
    if (_isWeb) {
      await prefs.remove(_webCredKey(accountId));
    }
    _enabled = false;
    _isLocked = false;
    notifyListeners();
    return (success: true, message: null);
  }

  Future<bool> unlock() async {
    if (!_enabled) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    final ok = await _verify('Unlock MyMoney');
    if (ok) {
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Returns true only when Passkey / biometric lock is actually enrolled
  /// on this device or browser origin for [accountId] and supported by the
  /// current platform.
  Future<bool> isEnrolledForAccount(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final enrolled = prefs.getBool(_prefKey(accountId)) ?? false;
    if (!enrolled) return false;
    if (_isWeb && _verifier == null) {
      final credId = prefs.getString(_webCredKey(accountId));
      if (credId == null || credId.isEmpty) return false;
    }
    final supported = await _checkSupport();
    _supported = supported;
    return supported;
  }

  /// Triggers the real platform Passkey / biometric (or WebAuthn) prompt for
  /// sign-in. Clears `_isLocked` on success so the user is not prompted twice
  /// after login.
  Future<bool> authenticateForSignIn({
    required String accountId,
    String reason = 'Sign in to MyMoney with Passkey',
  }) async {
    final enrolled = await isEnrolledForAccount(accountId);
    if (!enrolled) return false;
    final ok = await _verify(reason, accountId: accountId);
    if (ok) {
      _accountId = accountId;
      _enabled = true;
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Unlocks without prompting when the user chooses to sign in with password.
  void unlockAfterPasswordAuth() {
    if (_isLocked) {
      _isLocked = false;
      notifyListeners();
    }
  }

  /// Stores a hashed App Password or PIN (4+ chars) for unlocking when
  /// biometrics are unavailable or declined.
  Future<void> setFallbackPin(String pin, {String? accountId}) async {
    final clean = pin.trim();
    if (clean.length < 4) {
      throw ArgumentError('App Password / PIN must be at least 4 characters.');
    }
    if (accountId != null) _accountId = accountId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey(accountId), _hashPin(clean, accountId));
    _hasFallbackPin = true;
    notifyListeners();
  }

  Future<void> clearFallbackPin({String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinKey(accountId));
    _hasFallbackPin = false;
    notifyListeners();
  }

  Future<bool> verifyFallbackPin(String pin, {String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    final savedHash = prefs.getString(_pinKey(accountId));
    if (savedHash == null || savedHash.isEmpty) return false;
    final candidateHash = _hashPin(pin.trim(), accountId);
    if (savedHash == candidateHash) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockNow({bool force = false}) {
    if (!force && _externalPickerSuppressionDepth > 0) return;
    if (_enabled && (_supported || _hasFallbackPin) && !_isLocked) {
      _isLocked = true;
      notifyListeners();
    }
  }

  void resetForTest({bool enabled = false, bool supported = true}) {
    _enabled = enabled;
    _supported = supported;
    _isLocked = enabled;
    _needsMandatorySetup = false;
    _needsOptionalSetupPrompt = false;
    _loaded = true;
    _externalPickerSuppressionDepth = 0;
    notifyListeners();
  }
}
