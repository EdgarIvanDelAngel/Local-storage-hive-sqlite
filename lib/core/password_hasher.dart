import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Derivación segura de contraseñas locales usando PBKDF2-HMAC-SHA256 con sal aleatoria.
///
/// Nota técnica: evita almacenar contraseñas en texto plano en SQLite local para
/// demostración académica. No reemplaza un sistema de autenticación en servidor
/// para entornos de producción.
class PasswordHasher {
  PasswordHasher._();

  static const String _algorithm = 'pbkdf2_sha256';
  static const int defaultIterations = 10000;
  static const int _saltLengthBytes = 16;
  static const int _keyLengthBytes = 32;

  /// Deriva un hash con sal aleatoria y formato:
  /// `pbkdf2_sha256$<iterations>$<saltBase64>$<derivedKeyBase64>`.
  static String hashPassword(
    String password, {
    int iterations = defaultIterations,
    Uint8List? customSalt,
  }) {
    final salt = customSalt ?? _generateSalt(_saltLengthBytes);
    final derived = _pbkdf2HmacSha256(
      utf8.encode(password),
      salt,
      iterations,
      _keyLengthBytes,
    );
    return '$_algorithm\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  /// Verifica una contraseña en texto claro contra un hash derivado almacenado
  /// utilizando comparación en tiempo constante.
  static bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split('\$');
    if (parts.length != 4 || parts[0] != _algorithm) {
      return false;
    }

    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0) {
      return false;
    }

    try {
      final salt = base64Decode(parts[2]);
      final expected = base64Decode(parts[3]);
      final actual = _pbkdf2HmacSha256(
        utf8.encode(password),
        salt,
        iterations,
        expected.length,
      );
      return _constantTimeEquals(actual, expected);
    } catch (_) {
      return false;
    }
  }

  static Uint8List _generateSalt(int length) {
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }

  static Uint8List _pbkdf2HmacSha256(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    const hashLen = 32;
    final blockCount = (keyLength + hashLen - 1) ~/ hashLen;
    final output = BytesBuilder(copy: false);

    for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
      final blockInput = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt);
      blockInput[salt.length] = (blockIndex >> 24) & 0xff;
      blockInput[salt.length + 1] = (blockIndex >> 16) & 0xff;
      blockInput[salt.length + 2] = (blockIndex >> 8) & 0xff;
      blockInput[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }

    return Uint8List.sublistView(output.toBytes(), 0, keyLength);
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
