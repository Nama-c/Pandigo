import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Hash du code d'accès (ADR-0012) : PBKDF2-HMAC-SHA256, sel aléatoire de
/// 16 octets, clé de 256 bits. Avec `cryptography_flutter`, le calcul est
/// délégué au système.
final class PinHasher {
  const PinHasher({this.iterations = defaultIterations});

  static const defaultIterations = 150000;

  final int iterations;

  List<int> newSalt() {
    final random = Random.secure();
    return List<int>.generate(16, (_) => random.nextInt(256));
  }

  Future<List<int>> hash(String pin, List<int> salt, {int? iterations}) async {
    final key = await Pbkdf2.hmacSha256(
      iterations: iterations ?? this.iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }

  /// Comparaison en temps constant.
  static bool same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String encode(List<int> bytes) => base64.encode(bytes);
  static List<int> decode(String text) => base64.decode(text);
}
