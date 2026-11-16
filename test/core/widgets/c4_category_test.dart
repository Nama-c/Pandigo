import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

BoxDecoration _boxOf(WidgetTester tester, Finder child, {int depth = 0}) {
  final containers = find.ancestor(
    of: child,
    matching: find.byWidgetPredicate(
      (w) =>
          (w is Container && w.decoration is BoxDecoration) ||
          (w is AnimatedContainer && w.decoration is BoxDecoration),
    ),
  );
  final w = tester.widgetList(containers).elementAt(depth);
  return (w is Container ? w.decoration : (w as AnimatedContainer).decoration)!
      as BoxDecoration;
}

void main() {
  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('pastille de catégorie : 38, teinte à 16 %', (tester) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => PdgCategoryBadge(
              icon: PdgCategoryIcon.food,
              color: context.pdg.category(PdgCategoryColor.orange),
            ),
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgCategoryBadge));
        expect(
          tester.getSize(find.byType(PdgCategoryBadge)),
          const Size(38, 38),
        );
        final deco = _boxOf(tester, find.byType(PdgIcon));
        expect(
          deco.color,
          c.category(PdgCategoryColor.orange).withValues(alpha: 0.16),
        );
        expect(deco.borderRadius, BorderRadius.circular(11));
      });

      testWidgets('tuile : sélection, teinte à 12 %, indisponible', (
        tester,
      ) async {
        final picked = <String>[];
        await pumpPdg(
          tester,
          Builder(
            builder: (context) {
              final orange = context.pdg.category(PdgCategoryColor.orange);
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PdgCategoryTile(
                    width: 74,
                    icon: PdgCategoryIcon.food,
                    color: orange,
                    label: 'Alim.',
                    selected: true,
                    onPressed: () => picked.add('alim'),
                  ),
                  PdgCategoryTile(
                    width: 74,
                    icon: PdgCategoryIcon.home,
                    color: orange,
                    label: 'Logement',
                    variant: PdgCategoryTileVariant.budget,
                    unavailable: true,
                    note: 'déjà suivi',
                    onPressed: () => picked.add('logement'),
                  ),
                ],
              );
            },
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        final c = colorsAt(tester, find.text('Alim.'));
        final orange = c.category(PdgCategoryColor.orange);
        final selected = _boxOf(tester, find.text('Alim.'));
        expect(selected.color, orange.withValues(alpha: 0.12));
        expect((selected.border! as Border).top.color, orange);
        expect((selected.border! as Border).top.width, 2);
        expect(
          tester.widget<Text>(find.text('Alim.')).style!.fontWeight,
          FontWeight.w600,
        );
        expect(
          tester.getSize(find.byType(PdgCategoryTile).first),
          const Size(74, 72),
        );
        expect(tester.getSize(find.byType(PdgCategoryTile).last).height, 76);

        await tester.tap(find.text('Alim.'));
        await tester.tap(find.text('Logement'));
        expect(picked, ['alim']);
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: find.text('Logement'),
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0.4,
        );
        expect(find.text('déjà suivi'), findsOneWidget);
      });

      testWidgets('tuile favorite : coche visible si sélectionnée', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => SizedBox(
              width: 110,
              child: PdgCategoryTile(
                variant: PdgCategoryTileVariant.preference,
                icon: PdgCategoryIcon.car,
                color: context.pdg.category(PdgCategoryColor.blue),
                label: 'Transport',
                selected: true,
                onPressed: () {},
              ),
            ),
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(PdgCategoryTile)).height, 86);
        final check = find.byWidgetPredicate(
          (w) => w is PdgIcon && w.icon == PdgUiIcon.check,
        );
        expect(check, findsOneWidget);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: check,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          1,
        );
        // Coche à 6 dp des bords extérieurs.
        final tile = tester.getRect(find.byType(PdgCategoryTile));
        final badge = tester.getRect(
          find.ancestor(of: check, matching: find.byType(Container)).first,
        );
        expect(tile.right - badge.right, 6);
        expect(badge.top - tile.top, 6);
      });

      testWidgets('puce de catégorie : 40, teinte à 14 %', (tester) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => PdgCategoryChip(
              icon: PdgCategoryIcon.ticket,
              color: context.pdg.category(PdgCategoryColor.pink),
              label: 'Loisirs',
              selected: true,
              onPressed: () {},
            ),
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        final c = colorsAt(tester, find.text('Loisirs'));
        final deco = _boxOf(tester, find.text('Loisirs'));
        expect(
          deco.color,
          c.category(PdgCategoryColor.pink).withValues(alpha: 0.14),
        );
        expect((deco.border! as Border).top.width, 1.5);
        expect(
          tester.getSize(find.byType(PdgCategoryChip)).height,
          PdgSize.touchMin,
        );
      });

      testWidgets('ligne de transaction : revenu vert, dépense en texte', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PdgTransactionRow(
                  divider: false,
                  icon: PdgCategoryIcon.briefcase,
                  color: context.pdg.category(PdgCategoryColor.green),
                  title: 'Salaire',
                  subtitle: 'Salaire · 18:05',
                  amount: '+30 000',
                  isIncome: true,
                  onPressed: () {},
                ),
                PdgTransactionRow(
                  icon: PdgCategoryIcon.car,
                  color: context.pdg.category(PdgCategoryColor.blue),
                  title: 'Taxi',
                  subtitle: 'Transport · 08:20',
                  amount: '−4 000',
                  isIncome: false,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Taxi'));
        expect(
          tester.widget<Text>(find.text('+30 000')).style!.color,
          c.income,
        );
        expect(tester.widget<Text>(find.text('−4 000')).style!.color, c.text);
        expect(
          tester.getSize(find.byType(PdgTransactionRow).first).height,
          greaterThanOrEqualTo(62),
        );
        expect(
          find.bySemanticsLabel('Taxi, Transport · 08:20, −4 000'),
          findsOneWidget,
        );
      });

      testWidgets('en-tête de jour : solde positif en vert, sinon text3', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgDayHeader(label: 'Hier', net: '+30 000', netPositive: true),
              PdgDayHeader(
                label: 'Aujourd’hui',
                net: '−12 500',
                netPositive: false,
              ),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('HIER'));
        expect(
          tester.widget<Text>(find.text('+30 000')).style!.color,
          c.income,
        );
        expect(tester.widget<Text>(find.text('−12 500')).style!.color, c.text3);
        expect(
          tester.getSemantics(find.byType(PdgDayHeader).first),
          matchesSemantics(label: 'Hier, +30 000', isHeader: true),
        );
      });
    });
  }
}
