import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:cerbere/models/account.dart';
import 'package:cerbere/services/totp.dart';

/// Tests unitaires : on vérifie Cerbère avec les valeurs officielles
/// de la norme RFC 6238 (annexe B). Lance-les avec : flutter test
void main() {
  // Clé de test officielle : "12345678901234567890" en ASCII.
  final key = ascii.encode('12345678901234567890');

  DateTime t(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);

  group('TOTP - vecteurs officiels RFC 6238 (SHA1, 8 chiffres)', () {
    final cas = {
      59: '94287082',
      1111111109: '07081804',
      1111111111: '14050471',
      1234567890: '89005924',
      2000000000: '69279037',
    };
    cas.forEach((seconds, attendu) {
      test('t = $seconds -> $attendu', () {
        expect(
          Totp.generateFromBytes(key, time: t(seconds), digits: 8),
          attendu,
        );
      });
    });
  });

  test('Base32 : "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ" = la clé de test', () {
    expect(Totp.base32Decode('GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ'), key);
  });

  test('Base32 : une clé invalide est refusée', () {
    expect(Totp.isValidSecret('ABC!!'), isFalse);
    expect(Totp.isValidSecret(''), isFalse);
    expect(Totp.isValidSecret('JBSWY3DPEHPK3PXP'), isTrue);
  });

  test('Lien otpauth:// correctement lu', () {
    final a = Account.fromOtpAuthUri(
      'otpauth://totp/Discord:laszlo%40mail.com?secret=JBSWY3DPEHPK3PXP&issuer=Discord',
    );
    expect(a.issuer, 'Discord');
    expect(a.name, 'laszlo@mail.com');
    expect(a.secret, 'JBSWY3DPEHPK3PXP');
    expect(a.digits, 6);
  });
}
