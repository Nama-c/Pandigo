import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/dev/catalog_main.dart';

void main() {
  testWidgets('le catalogue s\'affiche en sombre puis en clair sans erreur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8125;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const CatalogApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('Catalogue'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Catalogue'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Clair'));
    // Une image pour lancer l'animation de thème, puis sa durée.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(
      Theme.of(tester.element(find.text('Catalogue'))).brightness,
      Brightness.light,
    );
    expect(find.byType(PdgButton), findsWidgets);
  });
}
