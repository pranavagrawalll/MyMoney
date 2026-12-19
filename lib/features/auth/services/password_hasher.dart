import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Cryptographic PBKDF2-HMAC-SHA256 password hasher and verifier.
///
/// Generates a fresh 16-byte CSPRNG salt per account and derives a 32-byte key
/// using iterated HMAC-SHA256 so plain-text passwords are never stored.
class PasswordHasher {
  static const int defaultIterations = 60000;
  static const int saltLengthBytes = 16;
  static const int derivedKeyLengthBytes = 32;

  static ({String hash, String salt}) hashPassword(
    String password, {
    int iterations = defaultIterations,
  }) {
    final saltBytes = _generateRandomBytes(saltLengthBytes);
    final saltBase64 = base64UrlEncode(saltBytes);
    final derived = _pbkdf2HmacSha256(
      passwordBytes: utf8.encode(password),
      saltBytes: saltBytes,
      iterations: iterations,
      keyLength: derivedKeyLengthBytes,
    );
    final hashPayload = 'pbkdf2_sha256\$$iterations\$${base64UrlEncode(derived)}';
    return (hash: hashPayload, salt: saltBase64);
  }

  static bool verifyPassword({
    required String password,
    required String storedHash,
    required String storedSalt,
  }) {
    if (password.isEmpty || storedHash.isEmpty || storedSalt.isEmpty) {
      return false;
    }
    final parts = storedHash.split('\$');
    if (parts.length != 3 || parts[0] != 'pbkdf2_sha256') {
      return false;
    }
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0) return false;

    final List<int> expectedBytes;
    final List<int> saltBytes;
    try {
      expectedBytes = base64Url.decode(parts[2]);
      saltBytes = base64Url.decode(storedSalt);
    } catch (_) {
      return false;
    }

    final actualBytes = _pbkdf2HmacSha256(
      passwordBytes: utf8.encode(password),
      saltBytes: saltBytes,
      iterations: iterations,
      keyLength: expectedBytes.length,
    );
    return _constantTimeEquals(expectedBytes, actualBytes);
  }

  static Uint8List _generateRandomBytes(int length) {
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }

  static Uint8List _pbkdf2HmacSha256({
    required List<int> passwordBytes,
    required List<int> saltBytes,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, passwordBytes);
    const hashLen = 32;
    final numBlocks = (keyLength + hashLen - 1) ~/ hashLen;
    final output = Uint8List(numBlocks * hashLen);

    for (var blockIndex = 1; blockIndex <= numBlocks; blockIndex++) {
      final blockInput = Uint8List(saltBytes.length + 4);
      blockInput.setAll(0, saltBytes);
      blockInput[saltBytes.length] = (blockIndex >> 24) & 0xff;
      blockInput[saltBytes.length + 1] = (blockIndex >> 16) & 0xff;
      blockInput[saltBytes.length + 2] = (blockIndex >> 8) & 0xff;
      blockInput[saltBytes.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.setRange((blockIndex - 1) * hashLen, blockIndex * hashLen, t);
    }

    return Uint8List.sublistView(output, 0, keyLength);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
