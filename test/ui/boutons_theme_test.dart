/// Test de non-régression du bug du 29/12/2026 (T-84).
///
/// Défaut d'origine : le thème des boutons imposait
/// `minimumSize: Size(double.infinity, 64)`. Un bouton placé dans un
/// `ListTile.trailing` héritait de cette largeur infinie → assertion
/// « Trailing widget consumes the entire tile width » → carte invisible,
/// d'autant plus que le CrashHandler masquait l'erreur.
///
/// Ce test reproduit la situation exacte (carte + ListTile + bouton
/// « Connecter » dans trailing, avec le thème IFREMMONT) et vérifie :
/// - aucune exception de layout ;
/// - le bouton est bien présent et dans les limites de l'écran.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/core/theme/ifremmont_theme.dart';

void main() {
  testWidgets('bouton dans ListTile.trailing : pas de largeur infinie',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: IfremmontTheme.clair(),
        home: Scaffold(
          body: ListView(
            children: <Widget>[
              Card(
                child: ListTile(
                  title: const Text('Polar H10 12345678'),
                  subtitle: const Text('Série 12345678 · RSSI -50 dBm'),
                  trailing: OutlinedButton(
                    onPressed: () {},
                    child: const Text('Connecter'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'Le layout ne doit lever aucune exception (régression 29/12)');
    expect(find.text('Connecter'), findsOneWidget);

    // Surface de test par défaut : 800 × 600. On mesure le BOUTON (pas son
    // texte) : avant le correctif, il réclamait une largeur infinie.
    final Rect rectangle = tester.getRect(find.byType(OutlinedButton));
    expect(rectangle.right, lessThanOrEqualTo(800));
    expect(rectangle.width, lessThan(800));
  });

  testWidgets('bouton pleine largeur explicite reste pleine largeur',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: IfremmontTheme.clair(),
        home: Scaffold(
          body: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              child: const Text('Rechercher les H10'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // On mesure le BOUTON (ElevatedButton), pas son texte.
    final Rect rectangle = tester.getRect(find.byType(ElevatedButton));
    // Pleine largeur demandée explicitement : le bouton occupe la largeur.
    expect(rectangle.width, greaterThan(700));
  });
}
