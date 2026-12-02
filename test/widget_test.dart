import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cerbere/main.dart';

/// Test d'interface : au premier lancement, Cerbère affiche l'écran vide.
void main() {
  testWidgets('Premier lancement : aucun compte protégé', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const CerbereApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Cerbère'), findsOneWidget);
    expect(find.text('Aucun compte protégé'), findsOneWidget);
    expect(find.text('Ajouter'), findsOneWidget);
  });
}
