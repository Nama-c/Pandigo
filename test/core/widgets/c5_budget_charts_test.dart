import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

/// Charge Inter et Space Grotesk réelles (le moteur de test utilise sinon une
/// police de substitution) pour les images de référence.
Future<void> _loadFonts() async {
  for (final (family, files) in [
    (
      PdgFonts.text,
      ['inter/Inter-Regular', 'inter/Inter-Medium', 'inter/Inter-SemiBold'],
    ),
    (
      PdgFonts.display,
      [
        'space_grotesk/SpaceGrotesk-Medium',
        'space_grotesk/SpaceGrotesk-SemiBold',
        'space_grotesk/SpaceGrotesk-Bold',
      ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Planche de référence des composants dessinés du groupe C5.
Widget _board() => Builder(
  builder: (context) {
    final c = context.pdg;
    return Container(
      width: 360,
      color: c.bg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PdgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PdgBudgetBar(
                  ratio: 0.4,
                  status: PdgBudgetStatus.ok,
                  todayFraction: 0.467,
                ),
                SizedBox(height: 12),
                PdgBudgetBar(ratio: 0.82, status: PdgBudgetStatus.warn),
                SizedBox(height: 12),
                PdgBudgetBar(ratio: 1.325, status: PdgBudgetStatus.over),
                SizedBox(height: 12),
                PdgBudgetBar(
                  ratio: 0.62,
                  status: PdgBudgetStatus.ok,
                  todayFraction: 0.467,
                  summary: true,
                ),
                SizedBox(height: 12),
                PdgBudgetBar(
                  ratio: 0.7,
                  priorRatio: 0.55,
                  status: PdgBudgetStatus.ok,
                  height: 6,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              PdgRingGauge(
                ratio: 0.62,
                status: PdgBudgetStatus.ok,
                label: '62%',
              ),
              PdgRingGauge(
                ratio: 0.86,
                status: PdgBudgetStatus.warn,
                label: '86%',
              ),
              PdgRingGauge(
                ratio: 1.2,
                status: PdgBudgetStatus.over,
                label: '120%',
              ),
            ],
          ),
          const SizedBox(height: 12),
          PdgStackedBar(
            segments: [
              (41000, c.category(PdgCategoryColor.orange)),
              (26500, c.category(PdgCategoryColor.pink)),
              (12000, c.category(PdgCategoryColor.blue)),
              (6000, c.categoryRest),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: PdgDonut(
              title: 'Total',
              value: '85 500',
              unit: 'FCFA',
              segments: [
                (41000, c.category(PdgCategoryColor.orange)),
                (26500, c.category(PdgCategoryColor.pink)),
                (12000, c.category(PdgCategoryColor.blue)),
                (6000, c.category(PdgCategoryColor.slate)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const PdgBarPairChart(
            semanticLabel: 'Revenus et dépenses',
            pairs: [
              PdgBarPair(label: 'juin', income: 240000, expense: 198000),
              PdgBarPair(label: 'juil.', income: 240000, expense: 221000),
              PdgBarPair(label: 'août', income: 255000, expense: 176000),
              PdgBarPair(label: 'sept.', income: 240000, expense: 205000),
              PdgBarPair(label: 'oct.', income: 265000, expense: 189000),
              PdgBarPair(
                label: 'nov.',
                income: 250000,
                expense: 94500,
                current: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const PdgTrendChart(
            semanticLabel: 'Cumul',
            days: 30,
            maxValue: 200000,
            current: [
              3000,
              9500,
              12000,
              20500,
              26000,
              31000,
              38500,
              44000,
              52000,
              58500,
              66000,
              74500,
              86000,
              94500,
            ],
            previous: [
              (1, 8000),
              (5, 50000),
              (10, 88000),
              (15, 112000),
              (20, 140000),
              (25, 165000),
              (30, 189000),
            ],
          ),
        ],
      ),
    );
  },
);

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('image de référence des graphiques et barres', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 1100) * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: Builder(
              builder: (context) => DefaultTextStyle(
                style: context.pdgText.body,
                child: Align(alignment: Alignment.topLeft, child: _board()),
              ),
            ),
          ),
        );
        await expectLater(
          find.byType(Container).first,
          matchesGoldenFile('goldens/c5_board_$name.png'),
        );
      }, skip: !Platform.isMacOS);

      testWidgets('carte de budget : couleurs par statut, bordure dépassée', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (s, label) in [
                  (PdgBudgetStatus.ok, 'Ok'),
                  (PdgBudgetStatus.warn, 'Warn'),
                  (PdgBudgetStatus.over, 'Over'),
                ])
                  PdgBudgetCard(
                    icon: PdgCategoryIcon.food,
                    color: context.pdg.category(PdgCategoryColor.orange),
                    label: label,
                    amounts: 'a',
                    percent: '$label %',
                    status: s,
                    ratio: s == PdgBudgetStatus.over ? 1.2 : 0.5,
                    statusLine: '$label ligne',
                    todayFraction: 0.5,
                  ),
              ],
            ),
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        final c = colorsAt(tester, find.text('Ok'));
        Color colorOf(String text) =>
            tester.widget<Text>(find.text(text)).style!.color!;
        expect(colorOf('Ok %'), c.text2);
        expect(colorOf('Warn %'), c.statusWarn);
        expect(colorOf('Over %'), c.statusOver);
        expect(colorOf('Ok ligne'), c.text3);
        expect(colorOf('Warn ligne'), c.statusWarn);
        expect(colorOf('Over ligne'), c.statusOverText);
        final overCard = tester.widget<Container>(
          find
              .ancestor(of: find.text('Over'), matching: find.byType(Container))
              .last,
        );
        expect(
          ((overCard.decoration! as BoxDecoration).border! as Border).top.color,
          c.statusOverLine,
        );
        // Pas de repère « aujourd'hui » en dépassement.
        final bars = tester
            .widgetList<PdgBudgetBar>(find.byType(PdgBudgetBar))
            .toList();
        expect(bars.map((b) => b.todayFraction), [0.5, 0.5, null]);
      });

      testWidgets('barre de budget : hauteurs et repère du jour', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PdgBudgetBar(ratio: 0.3, status: PdgBudgetStatus.ok),
                PdgBudgetBar(
                  ratio: 0.3,
                  status: PdgBudgetStatus.ok,
                  todayFraction: 0.5,
                ),
                PdgBudgetBar(
                  ratio: 0.3,
                  status: PdgBudgetStatus.ok,
                  todayFraction: 0.5,
                  summary: true,
                ),
              ],
            ),
          ),
          theme: theme,
        );
        final sizes = tester
            .widgetList<SizedBox>(
              find.descendant(
                of: find.byType(PdgBudgetBar),
                matching: find.byType(SizedBox),
              ),
            )
            .map((s) => s.height)
            .toList();
        // 8 sans repère ; 8 + 2 × 3 ; 10 + 2 × 4.
        expect(sizes, [8, 14, 18]);
      });

      testWidgets('barre de budget de largeur nulle : aucun plantage', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const SizedBox(
            width: 0,
            child: PdgBudgetBar(
              ratio: 1.4,
              status: PdgBudgetStatus.over,
              todayFraction: 0.5,
            ),
          ),
          theme: theme,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('anneau de consommation : 46 dp, libellé centré', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const PdgRingGauge(
            ratio: 0.62,
            status: PdgBudgetStatus.ok,
            label: '62%',
          ),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgRingGauge)), const Size(46, 46));
        expect(
          tester.getCenter(find.text('62%')),
          tester.getCenter(find.byType(PdgRingGauge)),
        );
      });

      testWidgets('barre empilée vide : piste seule', (tester) async {
        await pumpPdg(
          tester,
          const SizedBox(width: 300, child: PdgStackedBar(segments: [])),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgStackedBar));
        expect(
          tester
              .widget<ColoredBox>(
                find.descendant(
                  of: find.byType(PdgStackedBar),
                  matching: find.byType(ColoredBox),
                ),
              )
              .color,
          c.track,
        );
        expect(tester.getSize(find.byType(PdgStackedBar)).height, 14);
      });

      testWidgets('barre empilée : segments proportionnels, écart de 2', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const SizedBox(
            width: 302,
            child: PdgStackedBar(
              segments: [(3, Color(0xFFFF0000)), (1, Color(0xFF00FF00))],
            ),
          ),
          theme: theme,
        );
        final boxes = find.descendant(
          of: find.byType(PdgStackedBar),
          matching: find.byType(ColoredBox),
        );
        expect(tester.getSize(boxes.at(0)), const Size(225, 14));
        expect(tester.getSize(boxes.at(1)), const Size(75, 14));
      });

      testWidgets('anneau de répartition : 168 dp, total annoncé', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const PdgDonut(
            title: 'Total',
            value: '94 500',
            unit: 'FCFA',
            segments: [(1, Color(0xFFFF0000))],
          ),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgDonut)), const Size(168, 168));
        expect(find.text('TOTAL'), findsOneWidget);
        expect(find.bySemanticsLabel('Total 94 500 FCFA'), findsOneWidget);
      });

      testWidgets('barres appariées : échelle sur la plus grande valeur', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const SizedBox(
            width: 330,
            child: PdgBarPairChart(
              semanticLabel: 'Revenus et dépenses',
              pairs: [
                PdgBarPair(label: 'oct.', income: 200, expense: 100),
                PdgBarPair(
                  label: 'nov.',
                  income: 50,
                  expense: 0,
                  current: true,
                ),
              ],
            ),
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgBarPairChart));
        final heights = tester
            .widgetList<Container>(
              find.descendant(
                of: find.byType(PdgBarPairChart),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.constraints?.maxWidth == 16,
                ),
              ),
            )
            .map((b) => b.constraints!.maxHeight)
            .toList();
        expect(heights, [140, 70, 35, 0]);
        expect(tester.widget<Text>(find.text('nov.')).style!.color, c.text);
        expect(tester.widget<Text>(find.text('oct.')).style!.color, c.text3);
        expect(find.bySemanticsLabel('Revenus et dépenses'), findsOneWidget);
      });

      testWidgets('ligne d\'alerte : point et sous-titre selon le statut', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgAlertRow(
                divider: false,
                status: PdgBudgetStatus.over,
                title: 'Loisirs',
                subtitle: 'Dépassé',
                onPressed: () {},
              ),
              PdgAlertRow(
                status: PdgBudgetStatus.warn,
                title: 'Alimentation',
                subtitle: '82 %',
                onPressed: () {},
              ),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Loisirs'));
        expect(
          tester.widget<Text>(find.text('Dépassé')).style!.color,
          c.statusOverText,
        );
        expect(
          tester.widget<Text>(find.text('82 %')).style!.color,
          c.statusWarn,
        );
        expect(
          tester.getSize(find.byType(PdgAlertRow).first).height,
          greaterThanOrEqualTo(58),
        );
        expect(find.bySemanticsLabel('Loisirs, Dépassé'), findsOneWidget);
      });
    });
  }
}
