import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cerbere/models/account.dart';
import 'package:cerbere/models/security_event.dart';
import 'package:cerbere/services/device_security.dart';
import 'package:cerbere/services/vault.dart';

/// Faux téléphone : pas de vraie empreinte dans les tests.
class FakeDevice extends DeviceSecurity {
  FakeDevice({this.disponible = false, this.reussite = true});
  final bool disponible;
  bool reussite;

  @override
  Future<bool> biometrieDisponible() async => disponible;
  @override
  Future<bool> authentifier() async => reussite;
  @override
  Future<void> setEcranProtege(bool actif) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime maintenant;

  Vault nouveauCoffre({FakeDevice? device}) => Vault(
        device: device ?? FakeDevice(),
        clock: () => maintenant,
        pinIterations: 50, // rapide pour les tests
        useIsolate: false,
      );

  Account compte(String nom) => Account(
        id: nom,
        issuer: nom,
        name: '$nom@mail.com',
        secret: 'JBSWY3DPEHPK3PXP',
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    maintenant = DateTime(2026, 12, 7, 18, 0);
  });

  test('Premier lancement : pas de PIN, app verrouillée', () async {
    final v = nouveauCoffre();
    await v.charger();
    expect(v.aUnPin, isFalse);
    expect(v.deverrouille, isFalse);
  });

  test('Création du PIN puis déverrouillage', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    expect(v.deverrouille, isTrue);

    v.verrouiller();
    expect(v.deverrouille, isFalse);
    expect(await v.deverrouillerAvecPin('000000'), UnlockResult.mauvaisCode);
    expect(await v.deverrouillerAvecPin('482915'), UnlockResult.ok);
    expect(v.deverrouille, isTrue);
  });

  test('Les comptes sont sauvegardés et rechargés', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    await v.ajouterCompte(compte('Discord'));
    await v.ajouterCompte(compte('GitHub'));

    final v2 = nouveauCoffre();
    await v2.charger();
    await v2.deverrouillerAvecPin('482915');
    expect(v2.comptes.map((c) => c.issuer), ['Discord', 'GitHub']);
  });

  test('Blocage après 5 essais ratés, puis déblocage après 30 s', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    v.verrouiller();

    for (var i = 0; i < 4; i++) {
      expect(await v.deverrouillerAvecPin('111111'), UnlockResult.mauvaisCode);
    }
    expect(await v.deverrouillerAvecPin('111111'), UnlockResult.bloque);
    // Même le bon code est refusé pendant le blocage.
    expect(await v.deverrouillerAvecPin('482915'), UnlockResult.bloque);
    expect(v.blocageRestant, const Duration(seconds: 30));

    maintenant = maintenant.add(const Duration(seconds: 31));
    expect(await v.deverrouillerAvecPin('482915'), UnlockResult.ok);
    expect(v.essaisRates, 0);
  });

  test('Le blocage survit à un redémarrage de l\'app', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    v.verrouiller();
    for (var i = 0; i < 5; i++) {
      await v.deverrouillerAvecPin('111111');
    }

    final redemarre = nouveauCoffre();
    await redemarre.charger();
    expect(redemarre.blocageRestant, isNotNull);
    expect(await redemarre.deverrouillerAvecPin('482915'), UnlockResult.bloque);
  });

  test('Le code piège ouvre un faux coffre vide', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    await v.ajouterCompte(compte('Banque'));
    expect(await v.definirCodePiege('730264'), isTrue);
    v.verrouiller();

    expect(await v.deverrouillerAvecPin('730264'), UnlockResult.ok);
    expect(v.modePiege, isTrue);
    expect(v.comptes, isEmpty); // les vrais comptes sont cachés
    expect(v.journal, isEmpty); // et le vrai journal aussi

    // Ce qu'on ajoute dans le faux coffre n'atterrit pas dans le vrai.
    await v.ajouterCompte(compte('Leurre'));
    v.verrouiller();
    await v.deverrouillerAvecPin('482915');
    expect(v.modePiege, isFalse);
    expect(v.comptes.map((c) => c.issuer), ['Banque']);
    // Le vrai propriétaire voit que le code piège a été utilisé.
    expect(v.journal.any((e) => e.detail.contains('code piège')), isTrue);
  });

  test('Le code piège doit être différent du vrai code', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    expect(await v.definirCodePiege('482915'), isFalse);
    expect(v.aUnCodePiege, isFalse);
  });

  test('Changer le PIN demande l\'ancien', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    expect(await v.changerPin('000000', '591736'), isFalse);
    expect(await v.changerPin('482915', '591736'), isTrue);
    v.verrouiller();
    expect(await v.deverrouillerAvecPin('482915'), UnlockResult.mauvaisCode);
    expect(await v.deverrouillerAvecPin('591736'), UnlockResult.ok);
  });

  test('Déverrouillage par empreinte (si activée)', () async {
    final device = FakeDevice(disponible: true);
    final v = nouveauCoffre(device: device);
    await v.charger();
    await v.creerPin('482915');
    await v.modifierParametres(v.settings.copyWith(biometrie: true));
    v.verrouiller();

    device.reussite = false;
    expect(await v.deverrouillerAvecBiometrie(), isFalse);
    expect(v.deverrouille, isFalse);

    device.reussite = true;
    expect(await v.deverrouillerAvecBiometrie(), isTrue);
    expect(v.deverrouille, isTrue);
  });

  test('Journal : les échecs sont enregistrés comme alertes', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    v.verrouiller();
    await v.deverrouillerAvecPin('111111');
    await v.deverrouillerAvecPin('482915');
    expect(v.journal.where((e) => e.estAlerte).length, 1);
    expect(v.journal.first.type, SecurityEventType.deverrouillagePin);
  });

  test('Migration V1 : les anciens comptes non chiffrés sont récupérés', () async {
    final ancien = jsonEncode([compte('Discord').toJson()]);
    SharedPreferences.setMockInitialValues({'cerbere_accounts': ancien});

    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    expect(v.comptes.map((c) => c.issuer), ['Discord']);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cerbere_accounts'), isNull); // effacé en clair
  });

  test('Réorganiser les comptes', () async {
    final v = nouveauCoffre();
    await v.charger();
    await v.creerPin('482915');
    for (final n in ['A', 'B', 'C']) {
      await v.ajouterCompte(compte(n));
    }
    await v.deplacerCompte(0, 2); // A va en dernier
    expect(v.comptes.map((c) => c.issuer), ['B', 'C', 'A']);
  });
}
