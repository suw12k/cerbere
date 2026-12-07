import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:cerbere/services/pin_hasher.dart';

String hex(List<int> octets) =>
    octets.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Tests du hachage des codes PIN (PBKDF2-HMAC-SHA256).
void main() {
  group('PBKDF2-HMAC-SHA256 - vecteurs de test officiels', () {
    // Valeurs de référence (RFC 7914, section 11 / vecteurs RFC 6070 en SHA-256)
    final cas = {
      1: '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      2: 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      4096: 'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
    };
    cas.forEach((iterations, attendu) {
      test('$iterations itération(s)', () {
        final resultat = PinHasher.pbkdf2(
          utf8.encode('password'),
          utf8.encode('salt'),
          iterations,
        );
        expect(hex(resultat), attendu);
      });
    });
  });

  test('Le bon PIN est accepté, un mauvais est refusé', () {
    final record = PinHasher.create('482915', iterations: 100);
    expect(PinHasher.verify('482915', record), isTrue);
    expect(PinHasher.verify('482916', record), isFalse);
  });

  test('Deux empreintes du même PIN sont différentes (sel aléatoire)', () {
    final a = PinHasher.create('482915', iterations: 100);
    final b = PinHasher.create('482915', iterations: 100);
    expect(a.salt, isNot(b.salt));
    expect(a.hash, isNot(b.hash));
  });

  test('Le PIN n\'apparaît jamais dans ce qui est enregistré', () {
    final record = PinHasher.create('482915', iterations: 100);
    expect(jsonEncode(record.toJson()).contains('482915'), isFalse);
  });

  test('Comparaison en temps constant', () {
    expect(PinHasher.constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
    expect(PinHasher.constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
    expect(PinHasher.constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
  });
}
