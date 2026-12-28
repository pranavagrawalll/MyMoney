import 'web_passkey_bridge.dart';

class _StubWebPasskeyBridge implements WebPasskeyBridge {
  @override
  Future<bool> isSupported() async => false;

  @override
  Future<String?> createCredential({
    required String accountId,
    required String displayName,
  }) async =>
      null;

  @override
  Future<bool> verifyCredential({required String credentialId}) async => false;
}

WebPasskeyBridge createWebPasskeyBridgeImpl() => _StubWebPasskeyBridge();
