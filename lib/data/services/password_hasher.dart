import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 password hashing. No plaintext password is ever stored.
class PasswordHasher {
  PasswordHasher._();

  static const int defaultIterations = 120000;
  static const int _keyLength = 32;
  static const int _saltLength = 16;

  static final Random _random = Random.secure();

  static String generateSalt([int length = _saltLength]) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return _base64Url(bytes);
  }

  static String hash(String password, String salt, {int iterations = defaultIterations}) {
    final derived = _pbkdf2(
      password: Uint8List.fromList(password.codeUnits),
      salt: Uint8List.fromList(_base64UrlDecode(salt)),
      iterations: iterations,
      length: _keyLength,
    );
    return _base64Url(derived);
  }

  static bool verify(
    String password,
    String salt,
    String expectedHash, {
    int iterations = defaultIterations,
  }) {
    final actual = hash(password, salt, iterations: iterations);
    return constantTimeEquals(actual, expectedHash);
  }

  static bool constantTimeEquals(String a, String b) {
    final left = a.codeUnits;
    final right = b.codeUnits;
    var diff = left.length ^ right.length;
    final maxLen = max(left.length, right.length);
    for (var i = 0; i < maxLen; i++) {
      diff |= (i < left.length ? left[i] : 0) ^ (i < right.length ? right[i] : 0);
    }
    return diff == 0;
  }

  /// Recovery code: 16 unambiguous characters (80 bits) shown as four groups.
  static String generateRecoveryCode() {
    const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('-');
      buffer.write(alphabet[_random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }

  static String normalizeRecoveryCode(String code) =>
      code.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');

  static String randomToken([int length = 32]) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return _base64Url(bytes);
  }

  static String? validatePassword(String password) {
    if (password.length < 8) return 'Password must be at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) return 'Password must contain a letter.';
    if (!RegExp(r'[0-9]').hasMatch(password)) return 'Password must contain a number.';
    return null;
  }

  static Uint8List _pbkdf2({
    required Uint8List password,
    required Uint8List salt,
    required int iterations,
    required int length,
  }) {
    final hmac = Hmac(sha256, password);
    const digestSize = 32;
    final blockCount = (length / digestSize).ceil();
    final output = Uint8List(blockCount * digestSize);

    for (var block = 1; block <= blockCount; block++) {
      final blockIndex = Uint8List(4);
      blockIndex[0] = (block >> 24) & 0xff;
      blockIndex[1] = (block >> 16) & 0xff;
      blockIndex[2] = (block >> 8) & 0xff;
      blockIndex[3] = block & 0xff;

      final firstInput = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..setRange(salt.length, salt.length + 4, blockIndex);

      var u = Uint8List.fromList(hmac.convert(firstInput).bytes);
      final blockResult = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < digestSize; j++) {
          blockResult[j] ^= u[j];
        }
      }

      final offset = (block - 1) * digestSize;
      output.setRange(offset, offset + digestSize, blockResult);
    }

    return Uint8List.sublistView(output, 0, length);
  }

  static String _base64Url(Uint8List bytes) {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    final buffer = StringBuffer();
    for (var i = 0; i < bytes.length; i += 3) {
      final b0 = bytes[i];
      final b1 = i + 1 < bytes.length ? bytes[i + 1] : 0;
      final b2 = i + 2 < bytes.length ? bytes[i + 2] : 0;
      buffer.write(alphabet[b0 >> 2]);
      buffer.write(alphabet[((b0 & 0x03) << 4) | (b1 >> 4)]);
      if (i + 1 < bytes.length) {
        buffer.write(alphabet[((b1 & 0x0f) << 2) | (b2 >> 6)]);
      }
      if (i + 2 < bytes.length) {
        buffer.write(alphabet[b2 & 0x3f]);
      }
    }
    return buffer.toString();
  }

  static List<int> _base64UrlDecode(String value) {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    final lookup = <String, int>{
      for (var i = 0; i < alphabet.length; i++) alphabet[i]: i,
    };
    final output = <int>[];
    for (var i = 0; i < value.length; i += 4) {
      final c0 = lookup[value[i]] ?? 0;
      final c1 = i + 1 < value.length ? lookup[value[i + 1]] ?? 0 : 0;
      final c2 = i + 2 < value.length ? lookup[value[i + 2]] ?? 0 : 0;
      final c3 = i + 3 < value.length ? lookup[value[i + 3]] ?? 0 : 0;
      output.add((c0 << 2) | (c1 >> 4));
      if (i + 2 < value.length) output.add(((c1 & 0x0f) << 4) | (c2 >> 2));
      if (i + 3 < value.length) output.add(((c2 & 0x03) << 6) | c3);
    }
    return output;
  }
}
