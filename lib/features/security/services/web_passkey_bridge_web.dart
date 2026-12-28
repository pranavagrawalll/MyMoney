import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'web_passkey_bridge.dart';

@JS('window')
external JSObject get _window;

@JS('navigator')
external JSObject get _navigator;

@JS('location')
external JSObject get _location;

class _BrowserWebPasskeyBridge implements WebPasskeyBridge {
  Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
  }

  String _base64UrlEncode(Uint8List bytes) {
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  Uint8List _base64UrlDecode(String input) {
    final normalized = base64Url.normalize(input);
    return Uint8List.fromList(base64Url.decode(normalized));
  }

  JSObject? get _credentials {
    try {
      final creds = _navigator.getProperty<JSAny?>('credentials'.toJS);
      if (creds == null || !creds.isA<JSObject>()) return null;
      return creds as JSObject;
    } catch (_) {
      return null;
    }
  }

  String? get _rpId {
    try {
      final host = _location.getProperty<JSAny?>('hostname'.toJS);
      if (host != null && host.isA<JSString>()) {
        final value = (host as JSString).toDart.trim();
        if (value.isNotEmpty) return value;
      }
    } catch (_) {
      // Ignore unavailable location.
    }
    return null;
  }

  @override
  Future<bool> isSupported() async {
    try {
      final hasPkc = _window.hasProperty('PublicKeyCredential'.toJS).toDart;
      return hasPkc && _credentials != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> createCredential({
    required String accountId,
    required String displayName,
  }) async {
    if (!await isSupported()) return null;
    final creds = _credentials;
    if (creds == null) return null;
    try {
      final challenge = _randomBytes(32);
      final userIdBytes = Uint8List.fromList(
        utf8.encode(accountId.trim().isEmpty ? 'mymoney-user' : accountId.trim()),
      );
      final rp = JSObject()..setProperty('name'.toJS, 'MyMoney'.toJS);
      final rpId = _rpId;
      if (rpId != null) {
        rp.setProperty('id'.toJS, rpId.toJS);
      }

      final user = JSObject()
        ..setProperty('id'.toJS, userIdBytes.toJS)
        ..setProperty('name'.toJS, displayName.trim().isEmpty ? accountId.toJS : displayName.trim().toJS)
        ..setProperty('displayName'.toJS, displayName.trim().isEmpty ? 'MyMoney User'.toJS : displayName.trim().toJS);

      final es256 = JSObject()
        ..setProperty('type'.toJS, 'public-key'.toJS)
        ..setProperty('alg'.toJS, (-7).toJS);
      final rs256 = JSObject()
        ..setProperty('type'.toJS, 'public-key'.toJS)
        ..setProperty('alg'.toJS, (-257).toJS);

      final selection = JSObject()
        ..setProperty('authenticatorAttachment'.toJS, 'platform'.toJS)
        ..setProperty('userVerification'.toJS, 'preferred'.toJS);

      final publicKey = JSObject()
        ..setProperty('challenge'.toJS, challenge.toJS)
        ..setProperty('rp'.toJS, rp)
        ..setProperty('user'.toJS, user)
        ..setProperty('pubKeyCredParams'.toJS, <JSObject>[es256, rs256].toJS)
        ..setProperty('authenticatorSelection'.toJS, selection)
        ..setProperty('timeout'.toJS, 60000.toJS)
        ..setProperty('attestation'.toJS, 'none'.toJS);

      final options = JSObject()..setProperty('publicKey'.toJS, publicKey);
      final promise = creds.callMethod<JSPromise<JSAny?>>('create'.toJS, options);
      final result = await promise.toDart;
      if (result == null || !result.isA<JSObject>()) return null;

      final credential = result as JSObject;
      final rawId = credential.getProperty<JSAny?>('rawId'.toJS);
      if (rawId != null && rawId.isA<JSArrayBuffer>()) {
        final bytes = (rawId as JSArrayBuffer).toDart.asUint8List();
        if (bytes.isNotEmpty) return _base64UrlEncode(bytes);
      }
      final idProp = credential.getProperty<JSAny?>('id'.toJS);
      if (idProp != null && idProp.isA<JSString>()) {
        final value = (idProp as JSString).toDart.trim();
        if (value.isNotEmpty) return value;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> verifyCredential({required String credentialId}) async {
    if (!await isSupported()) return false;
    final creds = _credentials;
    if (creds == null || credentialId.trim().isEmpty) return false;
    try {
      final challenge = _randomBytes(32);
      final idBytes = _base64UrlDecode(credentialId.trim());
      final descriptor = JSObject()
        ..setProperty('type'.toJS, 'public-key'.toJS)
        ..setProperty('id'.toJS, idBytes.toJS);

      final publicKey = JSObject()
        ..setProperty('challenge'.toJS, challenge.toJS)
        ..setProperty('allowCredentials'.toJS, <JSObject>[descriptor].toJS)
        ..setProperty('userVerification'.toJS, 'preferred'.toJS)
        ..setProperty('timeout'.toJS, 60000.toJS);
      final rpId = _rpId;
      if (rpId != null) {
        publicKey.setProperty('rpId'.toJS, rpId.toJS);
      }

      final options = JSObject()..setProperty('publicKey'.toJS, publicKey);
      final promise = creds.callMethod<JSPromise<JSAny?>>('get'.toJS, options);
      final result = await promise.toDart;
      return result != null;
    } catch (_) {
      return false;
    }
  }
}

WebPasskeyBridge createWebPasskeyBridgeImpl() => _BrowserWebPasskeyBridge();
