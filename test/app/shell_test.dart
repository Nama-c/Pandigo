import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/router/app_router.dart';

import 'app_test_harness.dart';

void main() {
  testWidgets('quatre onglets et le bouton d\'ajout (C01)', (tester) async {
    await pumpPandigoApp(tester);
    for (final label in ['Accueil', 'Historique', 'Budgets', 'Statistiques']) {
      expect(find.bySemanticsLabel(label), findsWidgets, reason: label);
    }
    expect(find.bySemanticsLabel('Ajouter une transaction'), findsOneWidget);
    expect(find.bySemanticsLabel('Navigation principale'), findsOneWidget);
  });

  testWidgets('passer d\'un onglet à l\'autre', (tester) async {
    await pumpPandigoApp(tester);
    Future<void> tap(String tab) async {
      await tester.tap(find.bySemanticsLabel(tab).last);
      await tester.pumpAndSettle();
    }

    await tap('Historique');
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Tableau de bord'), findsNothing);
    await tap('Statistiques');
    expect(find.text('Statistiques'), findsWidgets);
    await tap('Budgets');
    expect(find.text('Budgets'), findsWidgets);
    await tap('Accueil');
    expect(find.text('Tableau de bord'), findsOneWidget);
  });

  testWidgets('l\'onglet actif est annoncé comme sélectionné', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPandigoApp(tester, initialLocation: AppRoutes.budgets);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Budgets').last),
      isSemantics(label: 'Budgets', isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Accueil').last),
      isSemantics(label: 'Accueil', isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('la barre d\'onglets reste visible sur chaque onglet', (
    tester,
  ) async {
    for (final route in [
      AppRoutes.home,
      AppRoutes.transactions,
      AppRoutes.budgets,
      AppRoutes.stats,
    ]) {
      await pumpPandigoApp(tester, initialLocation: route);
      expect(find.bySemanticsLabel('Navigation principale'), findsOneWidget);
    }
  });
}
