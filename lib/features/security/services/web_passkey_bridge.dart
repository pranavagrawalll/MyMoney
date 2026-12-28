import 'web_passkey_bridge_stub.dart'
    if (dart.library.js_interop) 'web_passkey_bridge_web.dart';

/// Platform-agnostic interface for WebAuthn / browser passkey enrollment and
/// verification on Flutter Web. On native platforms and VM tests this returns
/// unsupported safely.
abstract class WebPasskeyBridge {
  Future<bool> isSupported();

  /// Registers a platform passkey credential for [accountId] / [displayName]
  /// on the current browser origin and returns its base64url credential ID, or
  /// `null` if cancelled/unsupported.
  Future<String?> createCredential({
    required String accountId,
    required String displayName,
  });

  /// Requests a WebAuthn assertion for the stored [credentialId] on the
  /// current browser origin. Returns `true` only when the user completes the
  /// browser/platform authenticator prompt.
  Future<bool> verifyCredential({required String credentialId});
}

WebPasskeyBridge createDefaultWebPasskeyBridge() => createWebPasskeyBridgeImpl();
