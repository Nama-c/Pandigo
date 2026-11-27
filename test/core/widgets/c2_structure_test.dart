import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

const _tabs = [
  PdgTab(icon: PdgUiIcon.home, label: 'Accueil'),
  PdgTab(icon: PdgUiIcon.list, label: 'Historique'),
  PdgTab(icon: PdgUiIcon.pieChart, label: 'Budgets'),
  PdgTab(icon: PdgUiIcon.barChart, label: 'Statistiques'),
];

void main() {
  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('feuille du bas : voile, poignée, titre, fermeture', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => PdgButton(
              label: 'Ouvrir',
              onPressed: () => showPdgSheet<void>(
                context,
                builder: (_) => const PdgSheet(
                  title: 'Nouvelle transaction',
                  children: [Text('Contenu')],
                ),
              ),
            ),
          ),
          theme: theme,
        );
        await tester.tap(find.text('Ouvrir'));
        await tester.pumpAndSettle();
        expect(find.text('Nouvelle transaction'), findsOneWidget);
        final c = colorsAt(tester, find.text('Contenu'));
        final sheet = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('Contenu'),
                matching: find.byType(Container),
              )
              .last,
        );
        final deco = sheet.decoration! as BoxDecoration;
        expect(deco.color, c.surface);
        expect(deco.borderRadius, PdgRadius.sheet);
        expect(deco.boxShadow, c.sheetShadow);
        // Feuille collée en bas de l'écran.
        expect(
          tester.getBottomLeft(find.byWidget(sheet)).dy,
          tester.view.physicalSize.height / tester.view.devicePixelRatio,
        );
        // Le voile ferme la feuille.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Contenu'), findsNothing);
      });

      testWidgets('toast : couleurs, point du ton, disparition après 2,8 s', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => PdgButton(
              label: 'Toast',
              onPressed: () => PdgToast.show(
                context,
                'Budget dépassé',
                tone: PdgToastTone.over,
              ),
            ),
          ),
          theme: theme,
        );
        await tester.tap(find.text('Toast'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Budget dépassé'), findsOneWidget);
        final c = colorsAt(tester, find.text('Budget dépassé'));
        expect(
          tester.widget<Text>(find.text('Budget dépassé')).style!.color,
          c.toastFg,
        );
        final dot = tester.widgetList<Container>(
          find.descendant(
            of: find.byType(PdgToastCard),
            matching: find.byType(Container),
          ),
        );
        expect(
          dot.map((d) => (d.decoration as BoxDecoration?)?.color),
          containsAll([c.toastBg, c.statusOver]),
        );
        await tester.pump(PdgMotion.toastVisible);
        await tester.pump();
        expect(find.text('Budget dépassé'), findsNothing);
      });

      testWidgets('barre d\'onglets : actif en accent, bouton + lime', (
        tester,
      ) async {
        var tab = 0;
        var added = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: StatefulBuilder(
              builder: (context, set) => PdgScaffold(
                withTabBar: true,
                overlay: PdgTabBar(
                  semanticLabel: 'Navigation principale',
                  addLabel: 'Ajouter une transaction',
                  currentIndex: tab,
                  onSelected: (i) => set(() => tab = i),
                  onAdd: () => added++,
                  tabs: _tabs,
                ),
                children: const [SizedBox(height: 10)],
              ),
            ),
          ),
        );
        final c = colorsAt(tester, find.text('Accueil'));
        expect(
          tester.widget<Text>(find.text('Accueil')).style!.color,
          c.accent,
        );
        expect(tester.widget<Text>(find.text('Budgets')).style!.color, c.text4);
        await tester.tap(find.text('Budgets'));
        await tester.pump();
        expect(tab, 2);
        expect(
          tester.widget<Text>(find.text('Budgets')).style!.fontWeight,
          FontWeight.w600,
        );
        await tester.tap(find.bySemanticsLabel('Ajouter une transaction'));
        expect(added, 1);
        final bar = find.byType(PdgTabBar);
        expect(tester.getSize(bar).height, 66);
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(tester.getBottomLeft(bar).dy, screen.height - 26);
        expect(tester.getTopLeft(bar).dx, 16);
      });

      testWidgets(
        'barre d\'onglets sur iOS : plus basse et plus grande (D-29)',
        (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          tester.view.padding = const FakeViewPadding(bottom: 34 * 3);
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: PdgScaffold(
                withTabBar: true,
                overlay: PdgTabBar(
                  semanticLabel: 'Navigation principale',
                  addLabel: 'Ajouter une transaction',
                  currentIndex: 0,
                  onSelected: (_) {},
                  onAdd: () {},
                  tabs: _tabs,
                ),
                children: const [SizedBox(height: 10)],
              ),
            ),
          );
          final bar = find.byType(PdgTabBar);
          final screen =
              tester.view.physicalSize / tester.view.devicePixelRatio;
          expect(tester.getSize(bar).height, 72);
          // Zone sûre de l'iPhone 11 (34) + 10.
          expect(tester.getBottomLeft(bar).dy, screen.height - 44);
          expect(tester.getTopLeft(bar).dx, 12);
          debugDefaultTargetPlatformOverride = null;
        },
      );

      testWidgets('progression à étapes : couleurs et valeur', (tester) async {
        await pumpPdg(
          tester,
          const SizedBox(
            width: 300,
            child: PdgStepProgress(current: 2, semanticLabel: 'Configuration'),
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgStepProgress));
        final segments = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .map((a) => (a.decoration! as BoxDecoration).color)
            .toList();
        expect(segments, [c.primary, c.primary, c.line2]);
        expect(
          tester.getSemantics(find.byType(PdgStepProgress)),
          matchesSemantics(label: 'Configuration', value: 'Étape 2 sur 3'),
        );
      });

      testWidgets('états vide et erreur', (tester) async {
        var retried = 0;
        await pumpPdg(
          tester,
          SingleChildScrollView(
            child: Column(
              children: [
                PdgEmptyState(
                  icon: PdgUiIcon.list,
                  title: 'Votre historique est vide',
                  body: 'Texte',
                  actionLabel: 'Ajouter',
                  onAction: () {},
                ),
                PdgEmptyState(
                  compact: true,
                  icon: PdgUiIcon.plus,
                  title: 'Aucune catégorie',
                  body: 'Texte',
                  actionLabel: 'Créer',
                  onAction: () {},
                ),
                PdgErrorState(
                  title: 'Impossible de charger',
                  body: 'Texte',
                  retryLabel: 'Réessayer',
                  onRetry: () => retried++,
                ),
              ],
            ),
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Réessayer'));
        // Variante compacte : bordure pointillée au premier plan, bouton
        // ajusté à son libellé.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                '${w.foregroundPainter.runtimeType}' == '_DashedBorderPainter',
          ),
          findsOneWidget,
        );
        final createWidth = tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Créer'),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .width;
        expect(createWidth, lessThan(200));
        expect(
          tester
              .widget<Text>(find.text('Votre historique est vide'))
              .style!
              .fontFamily,
          PdgFonts.display,
        );
        expect(
          tester.widget<Text>(find.text('Aucune catégorie')).style!.fontFamily,
          PdgFonts.text,
        );
        final badge = tester.widget<Container>(
          find
              .ancestor(
                of: find.byType(PdgIcon).last,
                matching: find.byType(Container),
              )
              .first,
        );
        expect((badge.decoration! as BoxDecoration).color, c.statusOverBg);
        await tester.ensureVisible(find.text('Réessayer'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Réessayer'));
        expect(retried, 1);
        expect(
          tester.getSemantics(find.text('Impossible de charger')),
          matchesSemantics(label: 'Impossible de charger', isHeader: true),
        );
      });

      testWidgets('squelette : animé, exclu de l\'accessibilité', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const PdgSkeleton(width: 120, height: 12),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgSkeleton)), const Size(120, 12));
        await tester.pump(const Duration(milliseconds: 650));
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(PdgSkeleton),
            matching: find.byType(ExcludeSemantics),
          ),
          findsOneWidget,
        );
      });
    });
  }

  testWidgets('squelette immobile si les animations sont réduites', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PandigoTheme.dark(),
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Center(child: PdgSkeleton(width: 100, height: 10)),
        ),
      ),
    );
    // pumpAndSettle aboutit : aucune animation en cours.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
