import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef AppLockVerifier = Future<bool> Function(String reason);
typedef AppLockCapabilityChecker = Future<bool> Function();

class AppLockService extends ChangeNotifier {
  AppLockService({
    this._localAuth,
    this._verifier,
    this._capabilityChecker,
  });

  static final AppLockService instance = AppLockService();

  static const String _prefPrefix = 'mymoney_app_lock_enabled_v1_';
  static const String _pinPrefix = 'mymoney_app_lock_pin_hash_v1_';

  final LocalAuthentication? _localAuth;
  final AppLockVerifier? _verifier;
  final AppLockCapabilityChecker? _capabilityChecker;

  bool _enabled = false;
  bool _isLocked = false;
  bool _supported = false;
  bool _hasFallbackPin = false;
  bool _loaded = false;
  String? _accountId;

  bool get isEnabled => _enabled;
  bool get isLocked => _enabled && _isLocked;
  bool get isSupported => _supported;
  bool get hasFallbackPin => _hasFallbackPin;
  bool get isLoaded => _loaded;

  LocalAuthentication get _auth => _localAuth ?? LocalAuthentication();

  String _prefKey(String? accountId) =>
      '$_prefPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _pinKey(String? accountId) =>
      '$_pinPrefix${(accountId ?? _accountId ?? 'default').trim()}';

  String _hashPin(String pin, String? accountId) {
    final salt = (accountId ?? _accountId ?? 'default').trim();
    return sha256.convert(utf8.encode('mymoney_pin:$salt:$pin')).toString();
  }

  Future<void> load({String? accountId}) async {
    _accountId = accountId;
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefKey(accountId)) ?? false;
    final savedPin = prefs.getString(_pinKey(accountId));
    _hasFallbackPin = savedPin != null && savedPin.isNotEmpty;
    _supported = await _checkSupport();
    _loaded = true;
    // Lock on fresh launch if enabled and device supports biometrics or has a fallback PIN.
    if (_enabled && (_supported || _hasFallbackPin)) {
      _isLocked = true;
    } else if (_enabled && !_supported && !_hasFallbackPin) {
      _isLocked = false;
    }
    notifyListeners();
  }

  Future<bool> _checkSupport() async {
    if (_capabilityChecker != null) return _capabilityChecker();
    if (kIsWeb) {
      // On Web, standard local_auth biometric APIs are not universally available.
      // Return false gracefully so browsers never crash or lock users out.
      return false;
    }
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _verify(String reason) async {
    if (_verifier != null) return _verifier(reason);
    if (kIsWeb) return false;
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

  /// Prompts device authentication before turning ON App Lock.
  Future<({bool success, String? message})> enable({String? accountId}) async {
    if (accountId != null) _accountId = accountId;
    final supported = await _checkSupport();
    _supported = supported;
    if (!supported) {
      notifyListeners();
      return (
        success: false,
        message: kIsWeb
            ? 'Passkey / biometric lock is supported on Android and macOS. This browser session does not expose device lock.'
            : 'No biometric or device screen lock is configured on this device.',
      );
    }
    final ok = await _verify('Verify to enable MyMoney App Lock');
    if (!ok) {
      return (success: false, message: 'Verification cancelled.');
    }
    final prefs = await SharedPreferences.getInstance();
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
      final ok = await _verify('Verify to disable MyMoney App Lock');
      if (!ok) {
        return (success: false, message: 'Verification cancelled.');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey(accountId), false);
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
  /// on this device for [accountId] and supported by the current platform.
  Future<bool> isEnrolledForAccount(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final enrolled = prefs.getBool(_prefKey(accountId)) ?? false;
    if (!enrolled) return false;
    final supported = await _checkSupport();
    _supported = supported;
    return supported;
  }

  /// Triggers the real platform Passkey / biometric prompt for login fallback.
  /// Clears `_isLocked` on success so the user is not prompted twice after login.
  Future<bool> authenticateForSignIn({
    required String accountId,
    String reason = 'Sign in to MyMoney with Passkey',
  }) async {
    final enrolled = await isEnrolledForAccount(accountId);
    if (!enrolled) return false;
    final ok = await _verify(reason);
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

  /// Stores a hashed fallback PIN (4–6 digits) for unlocking when biometrics
  /// are unavailable or declined.
  Future<void> setFallbackPin(String pin, {String? accountId}) async {
    final clean = pin.trim();
    if (clean.length < 4) {
      throw ArgumentError('PIN must be at least 4 digits.');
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

  void lockNow() {
    if (_enabled && (_supported || _hasFallbackPin) && !_isLocked) {
      _isLocked = true;
      notifyListeners();
    }
  }

  void resetForTest({bool enabled = false, bool supported = true}) {
    _enabled = enabled;
    _supported = supported;
    _isLocked = enabled;
    _loaded = true;
    notifyListeners();
  }
}
