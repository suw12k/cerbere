import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Génération des codes à usage unique (TOTP, RFC 6238).
///
/// Principe : le site et l'app partagent une clé secrète.
/// Toutes les [period] secondes, chacun calcule
/// HMAC(clé, numéro de la période) et en tire un code à 6 chiffres.
/// Si les deux codes sont identiques, l'utilisateur est authentifié.
class Totp {
  static const _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  /// Décode une clé Base32 (le format utilisé par les QR codes 2FA).
  static Uint8List base32Decode(String input) {
    final clean = input.toUpperCase().replaceAll(RegExp(r'[\s=-]'), '');
    if (clean.isEmpty) {
      throw const FormatException('La clé secrète est vide.');
    }

    final bytes = <int>[];
    var buffer = 0;
    var bitsLeft = 0;

    for (final char in clean.split('')) {
      final value = _base32Alphabet.indexOf(char);
      if (value < 0) {
        throw FormatException('Caractère invalide dans la clé : "$char"');
      }
      buffer = (buffer << 5) | value;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        bytes.add((buffer >> bitsLeft) & 0xFF);
        buffer &= (1 << bitsLeft) - 1; // on garde seulement les bits restants
      }
    }
    return Uint8List.fromList(bytes);
  }

  /// Vérifie qu'une clé Base32 est valide.
  static bool isValidSecret(String secret) {
    try {
      return base32Decode(secret).isNotEmpty;
    } on FormatException {
      return false;
    }
  }

  /// Calcule le code à partir de la clé brute (octets).
  static String generateFromBytes(
    List<int> key, {
    DateTime? time,
    int digits = 6,
    int period = 30,
    String algorithm = 'SHA1',
  }) {
    final now = time ?? DateTime.now();
    var counter = now.millisecondsSinceEpoch ~/ 1000 ~/ period;

    // Le compteur est écrit sur 8 octets (big-endian).
    final message = Uint8List(8);
    for (var i = 7; i >= 0; i--) {
      message[i] = counter % 256;
      counter = counter ~/ 256;
    }

    final hash = Hmac(_hashFor(algorithm), key).convert(message).bytes;

    // "Troncature dynamique" : on choisit 4 octets dans le hash.
    final offset = hash[hash.length - 1] & 0x0F;
    final binary = ((hash[offset] & 0x7F) << 24) |
        ((hash[offset + 1] & 0xFF) << 16) |
        ((hash[offset + 2] & 0xFF) << 8) |
        (hash[offset + 3] & 0xFF);

    var modulo = 1;
    for (var i = 0; i < digits; i++) {
      modulo *= 10;
    }
    return (binary % modulo).toString().padLeft(digits, '0');
  }

  /// Calcule le code à partir d'une clé Base32 (cas normal).
  static String generate(
    String base32Secret, {
    DateTime? time,
    int digits = 6,
    int period = 30,
    String algorithm = 'SHA1',
  }) {
    return generateFromBytes(
      base32Decode(base32Secret),
      time: time,
      digits: digits,
      period: period,
      algorithm: algorithm,
    );
  }

  /// Secondes restantes avant le prochain code.
  static int secondsRemaining({int period = 30, DateTime? time}) {
    final seconds = (time ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    return period - (seconds % period);
  }

  static Hash _hashFor(String algorithm) {
    switch (algorithm.toUpperCase()) {
      case 'SHA256':
        return sha256;
      case 'SHA512':
        return sha512;
      default:
        return sha1;
    }
  }
}
