import 'dart:typed_data';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salted, iterated SHA-256 for local accounts. Supabase handles its own auth.
abstract final class PasswordHasher {
  static const _rounds = 10000;

  static String newSalt() {
    final rng = Random.secure();
    return base64Url.encode(Uint8List.fromList(List<int>.generate(16, (_) => rng.nextInt(256))));
  }

  static String hash(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < _rounds; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64Url.encode(digest);
  }

  static bool verify(String password, String salt, String expectedHash) =>
      hash(password, salt) == expectedHash;
}
