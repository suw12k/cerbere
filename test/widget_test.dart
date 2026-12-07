import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cerbere/main.dart';
import 'package:cerbere/services/vault.dart';

import 'vault_test.dart' show FakeDevice;

/// Tests d'interface : on "joue" l'app comme un utilisateur.
void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  /// Écran de la taille d'un téléphone (1080 x 2340 pixels).
  void tailleTelephone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> taper(WidgetTester tester, String pin) async {
    for (final c in pin.split('')) {
      await tester.tap(find.text(c).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Vault coffre() => Vault(
        device: FakeDevice(),
        pinIterations: 50,
        useIsolate: false,
      );

  testWidgets('Premier lancement : création du code PIN', (tester) async {
    tailleTelephone(tester);
    await tester.pumpWidget(CerbereApp(vault: coffre()));
    await tester.pumpAndSettle();
    expect(find.text('Crée ton code PIN'), findsOneWidget);

    // Un code trop simple est refusé
    await taper(tester, '123456');
    expect(find.text('Code trop simple, choisis-en un autre.'), findsOneWidget);

    await taper(tester, '482915');
    expect(find.text('Confirme ton code'), findsOneWidget);
    await taper(tester, '482915');

    // On arrive sur l'écran principal, vide
    expect(find.text('Aucun compte protégé'), findsOneWidget);
    expect(find.text('Ajouter'), findsOneWidget);
  });

  testWidgets('Verrouiller puis déverrouiller', (tester) async {
    tailleTelephone(tester);
    final vault = coffre();
    await tester.pumpWidget(CerbereApp(vault: vault));
    await tester.pumpAndSettle();
    await vault.creerPin('482915');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Verrouiller'));
    await tester.pumpAndSettle();
    expect(find.text('Cerbère est verrouillé'), findsOneWidget);

    await taper(tester, '000000');
    expect(find.textContaining('Code incorrect'), findsOneWidget);

    await taper(tester, '482915');
    expect(find.text('Aucun compte protégé'), findsOneWidget);
  });
}
