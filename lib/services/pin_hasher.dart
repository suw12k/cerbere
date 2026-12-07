import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Empreinte d'un code PIN, telle qu'elle est enregistrée sur l'appareil.
///
/// On ne stocke JAMAIS le code PIN lui-même : seulement un "sel" aléatoire
/// et le résultat de PBKDF2(PIN, sel). Impossible de retrouver le PIN
/// à partir de ces valeurs, mais on peut vérifier qu'un PIN tapé est le bon.
class PinRecord {
  final String salt; // Base64
  final String hash; // Base64
  final int iterations;

  const PinRecord({
    required this.salt,
    required this.hash,
    required this.iterations,
  });

  Map<String, dynamic> toJson() => {
        'salt': salt,
        'hash': hash,
        'iterations': iterations,
      };

  factory PinRecord.fromJson(Map<String, dynamic> json) => PinRecord(
        salt: json['salt'] as String,
        hash: json['hash'] as String,
        iterations: json['iterations'] as int,
      );
}

/// Hachage des codes PIN avec PBKDF2-HMAC-SHA256 (norme RFC 8018).
class PinHasher {
  /// Nombre de tours de calcul : ralentit les tentatives de force brute.
  static const int defaultIterations = 20000;

  /// PBKDF2-HMAC-SHA256, avec une sortie de 32 octets (un seul bloc).
  static Uint8List pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
  ) {
    final hmac = Hmac(sha256, password);
    // U1 = HMAC(mot de passe, sel || numéro de bloc 1)
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(u);
    // Ui = HMAC(mot de passe, Ui-1), et on combine tout avec un XOR.
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  /// Crée l'empreinte d'un nouveau PIN (avec un sel aléatoire).
  static PinRecord create(String pin, {int iterations = defaultIterations}) {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = pbkdf2(utf8.encode(pin), salt, iterations);
    return PinRecord(
      salt: base64Encode(salt),
      hash: base64Encode(hash),
      iterations: iterations,
    );
  }

  /// Vérifie un PIN tapé par l'utilisateur.
  static bool verify(String pin, PinRecord record) {
    final computed = pbkdf2(
      utf8.encode(pin),
      base64Decode(record.salt),
      record.iterations,
    );
    return constantTimeEquals(computed, base64Decode(record.hash));
  }

  /// Comparaison en temps constant : on compare toujours tous les octets,
  /// pour qu'un attaquant ne puisse rien déduire du temps de réponse.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
