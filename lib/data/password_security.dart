import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as legacy_crypto;
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:webcrypto/webcrypto.dart';

class LocalPasswordSecurity {
  static const _algorithm = 'pbkdf2-sha256';
  static const _iterations = 600000;
  static const _saltLength = 16;
  static const _keyLength = 32;

  static String? validate(String password) {
    if (password.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'Include at least one letter and one number.';
    }
    return null;
  }

  static Future<String> hash(String password) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final derivedKey = await _deriveKey(password, salt);
    return '$_algorithm:$_iterations:'
        '${base64Url.encode(salt)}:${base64Url.encode(derivedKey)}';
  }

  static Future<bool> verify(String password, String encodedHash) async {
    final parts = encodedHash.split(':');
    if (parts.length != 4 || parts[0] != _algorithm) return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations != _iterations) {
      return false;
    }

    try {
      final salt = base64Url.decode(parts[2]);
      final expected = base64Url.decode(parts[3]);
      if (salt.length != _saltLength || expected.length != _keyLength) {
        return false;
      }
      final actual = await _deriveKey(password, salt);
      if (expected.length != actual.length) return false;
      var difference = 0;
      for (var index = 0; index < actual.length; index++) {
        difference |= expected[index] ^ actual[index];
      }
      return difference == 0;
    } on FormatException {
      return false;
    }
  }

  static Future<List<int>> _deriveKey(String password, List<int> salt) async {
    if (kIsWeb) {
      final key = await Pbkdf2SecretKey.importRawKey(utf8.encode(password));
      return key.deriveBits(_keyLength * 8, Hash.sha256, salt, _iterations);
    }
    return compute(_deriveKeyInDart, (password, salt));
  }

  static List<int> _deriveKeyInDart((String, List<int>) input) {
    final (password, salt) = input;
    final hmac = legacy_crypto.Hmac(
      legacy_crypto.sha256,
      utf8.encode(password),
    );
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final derivedKey = List<int>.from(block);

    for (var iteration = 1; iteration < _iterations; iteration++) {
      block = hmac.convert(block).bytes;
      for (var index = 0; index < _keyLength; index++) {
        derivedKey[index] ^= block[index];
      }
    }
    return derivedKey;
  }
}
