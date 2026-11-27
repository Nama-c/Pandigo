import 'dart:io';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

BoxDecoration _decorationOf(WidgetTester tester, Finder f) {
  final box = tester.widget<Container>(
    find.ancestor(of: f, matching: find.byType(Container)).first,
  );
  return box.decoration! as BoxDecoration;
}

void main() {
  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('PdgPressable : opacité 0,7 à l\'appui, 0,45 désactivé', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Column(
            children: [
              PdgPressable(onPressed: () {}, child: const Text('actif')),
              const PdgPressable(onPressed: null, child: Text('inactif')),
            ],
          ),
          theme: theme,
        );
        expect(opacityOf(tester, find.text('actif')), 1);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('actif')),
        );
        await tester.pump();
        expect(opacityOf(tester, find.text('actif')), PdgState.pressedOpacity);
        await gesture.up();
        await tester.pump();
        expect(opacityOf(tester, find.text('actif')), 1);
        expect(
          opacityOf(tester, find.text('inactif')),
          PdgState.disabledOpacity,
        );
      });

      testWidgets('PdgButton : variantes, hauteurs et couleurs', (
        tester,
      ) async {
        var taps = 0;
        await pumpPdg(
          tester,
          Column(
            children: [
              PdgButton(label: 'Primaire', onPressed: () => taps++),
              PdgButton(
                label: 'Secondaire',
                variant: PdgButtonVariant.secondary,
                onPressed: () {},
              ),
              PdgButton(
                label: 'Texte',
                variant: PdgButtonVariant.text,
                onPressed: () {},
              ),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Primaire'));
        expect(tester.getSize(find.byType(PdgButton).at(0)).height, 54);
        expect(tester.getSize(find.byType(PdgButton).at(2)).height, 48);
        expect(_decorationOf(tester, find.text('Primaire')).color, c.primary);
        final secondary = _decorationOf(tester, find.text('Secondaire'));
        expect(secondary.color, c.surface);
        expect((secondary.border! as Border).top.color, c.line2);
        expect(tester.widget<Text>(find.text('Texte')).style!.color, c.text3);
        await tester.tap(find.text('Primaire'));
        expect(taps, 1);
      });

      testWidgets('PdgButton : désactivé et chargement ignorent l\'appui', (
        tester,
      ) async {
        var taps = 0;
        await pumpPdg(
          tester,
          Column(
            children: [
              const PdgButton(label: 'Désactivé', onPressed: null),
              PdgButton(
                label: 'Charge',
                loading: true,
                onPressed: () => taps++,
              ),
            ],
          ),
          theme: theme,
        );
        expect(
          opacityOf(tester, find.text('Désactivé')),
          PdgState.disabledOpacity,
        );
        expect(find.text('Charge'), findsNothing);
        expect(find.byType(PdgSpinner), findsOneWidget);
        await tester.tap(find.byType(PdgButton).last);
        expect(taps, 0);
        // Le bouton en chargement n'est pas grisé.
        expect(opacityOf(tester, find.byType(PdgSpinner)), 1);
      });

      testWidgets('PdgIconButton : 44 × 44, libellé, variante primaire', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgIconButton(
                icon: PdgUiIcon.search,
                semanticLabel: 'Rechercher',
                onPressed: () {},
              ),
              PdgIconButton(
                icon: PdgUiIcon.plus,
                semanticLabel: 'Ajouter',
                primary: true,
                onPressed: () {},
              ),
            ],
          ),
          theme: theme,
        );
        expect(
          tester.getSize(find.byType(PdgIconButton).first),
          const Size(44, 44),
        );
        expect(find.bySemanticsLabel('Rechercher'), findsOneWidget);
        final c = colorsAt(tester, find.byType(PdgIconButton).last);
        final primary = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(PdgIconButton).last,
                matching: find.byType(Container),
              )
              .first,
        );
        expect((primary.decoration! as BoxDecoration).color, c.primary);
      });

      testWidgets('PdgChip : couleurs par défaut et active', (tester) async {
        await pumpPdg(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgChip(label: 'Tout', selected: true, onPressed: () {}),
              PdgChip(label: 'Revenus', onPressed: () {}),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Tout'));
        final active = tester.widget<Text>(find.text('Tout')).style!;
        expect(active.color, c.chipFg);
        expect(active.fontWeight, FontWeight.w600);
        final idle = tester.widget<Text>(find.text('Revenus')).style!;
        expect(idle.color, c.text2);
        expect(idle.fontWeight, FontWeight.w500);
        expect(tester.getSize(find.byType(PdgChip).first).height, 44);
      });

      testWidgets('PdgSegmented : sélection et état sémantique', (
        tester,
      ) async {
        var value = 'mois';
        await pumpPdg(
          tester,
          StatefulBuilder(
            builder: (context, set) => PdgSegmented<String>(
              semanticLabel: 'Période',
              segments: const [
                PdgSegment(value: 'semaine', label: 'Semaine'),
                PdgSegment(value: 'mois', label: 'Mois'),
              ],
              selected: value,
              onChanged: (v) => set(() => value = v),
            ),
          ),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgSegmented<String>)).height, 44);
        await tester.tap(find.text('Semaine'));
        await tester.pumpAndSettle();
        expect(value, 'semaine');
        final c = colorsAt(tester, find.text('Semaine'));
        expect(
          tester
              .widget<AnimatedDefaultTextStyle>(
                find.ancestor(
                  of: find.text('Semaine'),
                  matching: find.byType(AnimatedDefaultTextStyle),
                ),
              )
              .style
              .color,
          c.segOnFg,
        );
        expect(
          tester.getSemantics(find.text('Semaine')),
          matchesSemantics(
            label: 'Semaine',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('PdgSwitch : bascule, 46 × 28, état sémantique', (
        tester,
      ) async {
        var on = false;
        await pumpPdg(
          tester,
          StatefulBuilder(
            builder: (context, set) => PdgSwitch(
              value: on,
              semanticLabel: 'Alertes',
              onChanged: (v) => set(() => on = v),
            ),
          ),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgSwitchTrack)), const Size(46, 28));
        await tester.tap(find.byType(PdgSwitch));
        await tester.pumpAndSettle();
        expect(on, isTrue);
        expect(
          tester.getSemantics(find.byType(PdgSwitch)),
          matchesSemantics(
            label: 'Alertes',
            hasToggledState: true,
            isToggled: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        final thumb = tester.getTopLeft(
          find
              .descendant(
                of: find.byType(PdgSwitchTrack),
                matching: find.byType(Container),
              )
              .last,
        );
        expect(
          thumb.dx - tester.getTopLeft(find.byType(PdgSwitchTrack)).dx,
          21,
        );
      });

      testWidgets('PdgSettingsRow : valeur, chevron, bascule, désactivée', (
        tester,
      ) async {
        var on = false;
        await pumpPdg(
          tester,
          StatefulBuilder(
            builder: (context, set) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PdgSettingsRow(
                  label: 'Délai',
                  subtitle: 'Quand vous quittez Pandigo',
                  value: 'Immédiat',
                  onPressed: () {},
                ),
                PdgSettingsRow.toggle(
                  label: 'Alertes',
                  value: on,
                  onChanged: (v) => set(() => on = v),
                ),
                PdgSettingsRow.toggle(
                  label: 'Biométrie',
                  value: false,
                  onChanged: null,
                ),
              ],
            ),
          ),
          theme: theme,
        );
        expect(find.text('Immédiat'), findsOneWidget);
        expect(find.byType(PdgIcon), findsOneWidget);
        expect(
          tester.getSize(find.byType(PdgSettingsRow).first).height,
          greaterThanOrEqualTo(54),
        );
        await tester.tap(find.text('Alertes'));
        await tester.pumpAndSettle();
        expect(on, isTrue);
        expect(
          opacityOf(tester, find.text('Biométrie')),
          PdgState.disabledOpacity,
        );
        expect(
          find.bySemanticsLabel('Délai, Quand vous quittez Pandigo, Immédiat'),
          findsOneWidget,
        );
      });

      testWidgets('PdgRadioList : choix unique', (tester) async {
        var value = 'XOF';
        await pumpPdg(
          tester,
          StatefulBuilder(
            builder: (context, set) => PdgRadioList<String>(
              semanticLabel: 'Devise',
              selected: value,
              onChanged: (v) => set(() => value = v),
              options: const [
                PdgRadioOption(value: 'XOF', label: 'Franc CFA'),
                PdgRadioOption(value: 'EUR', label: 'Euro', subtitle: 'EUR'),
              ],
            ),
          ),
          theme: theme,
        );
        await tester.tap(find.text('Euro'));
        await tester.pumpAndSettle();
        expect(value, 'EUR');
        final marks = tester.widgetList<PdgRadioMark>(
          find.byType(PdgRadioMark),
        );
        expect(marks.map((m) => m.selected), [false, true]);
        expect(
          tester.getSize(find.byType(PdgRadioMark).first),
          const Size(22, 22),
        );
      });

      testWidgets('PdgTextField : bordure au focus et en erreur', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgTextField(hint: 'Description', semanticLabel: 'Description'),
              SizedBox(height: 12),
              PdgTextField(
                label: 'Nom',
                hint: 'Nom',
                errorText: 'Le nom est obligatoire.',
              ),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgTextField).first);
        BoxDecoration deco(int i) =>
            tester
                    .widget<AnimatedContainer>(
                      find
                          .descendant(
                            of: find.byType(PdgTextField).at(i),
                            matching: find.byType(AnimatedContainer),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect((deco(0).border! as Border).top.color, c.line2);
        expect((deco(1).border! as Border).top.color, c.statusOver);
        expect(find.text('Le nom est obligatoire.'), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .style!
              .letterSpacing,
          0,
        );
        expect(find.text('NOM'), findsOneWidget);
        expect(
          tester.getSize(find.byType(AnimatedContainer).first).height,
          PdgSize.fieldHeight,
        );

        await tester.tap(find.byType(TextField).first);
        await tester.pumpAndSettle();
        expect((deco(0).border! as Border).top.color, c.primary);
      });

      testWidgets('PdgCard et PdgLargeTitle', (tester) async {
        await pumpPdg(
          tester,
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgLargeTitle(eyebrow: 'Bonjour', title: 'Tableau de bord'),
              PdgCard(child: Text('Contenu')),
            ],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('Contenu'));
        final card = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text('Contenu'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final deco = card.decoration as BoxDecoration;
        expect(deco.color, c.surface);
        expect(deco.borderRadius, PdgRadius.card);
        expect(deco.boxShadow, c.cardShadow);
        expect(
          tester.getSemantics(find.text('Tableau de bord')),
          matchesSemantics(label: 'Tableau de bord', isHeader: true),
        );
      });
    });
  }

  testWidgets('PdgScaffold : marges du prototype', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PandigoTheme.dark(),
        home: const PdgScaffold(withTabBar: true, children: [Text('Haut')]),
      ),
    );
    final dpr = tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.text('Haut')).dy, 141 / dpr + 10);
    expect(tester.getTopLeft(find.text('Haut')).dx, 20);
  });

  testWidgets('cibles tactiles d\'au moins 44 dp (Android)', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPdg(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PdgButton(label: 'Valider', onPressed: () {}),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PdgIconButton(
                icon: PdgUiIcon.close,
                semanticLabel: 'Fermer',
                onPressed: () {},
              ),
              PdgChip(label: 'Tout', onPressed: () {}),
              PdgSwitch(value: true, semanticLabel: 'A', onChanged: (_) {}),
            ],
          ),
        ],
      ),
    );
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  test('aucun widget Material visible dans les composants (ADR-0016)', () {
    final forbidden = RegExp(
      r'\b(InkWell|InkResponse|ElevatedButton|TextButton|OutlinedButton|'
      r'IconButton|Switch|Checkbox|Radio|Chip|Card|AppBar|Scaffold|'
      r'SnackBar|CircularProgressIndicator)\(',
    );
    for (final f in Directory(
      'lib/core/widgets',
    ).listSync().whereType<File>()) {
      final source = f.readAsStringSync();
      final hits = forbidden.allMatches(source).map((m) => m[0]);
      expect(hits, isEmpty, reason: f.path);
      // Seul un Material transparent est admis (support de TextField).
      final all = RegExp(r'\bMaterial\(').allMatches(source).length;
      final transparent = RegExp(
        r'\bMaterial\(\s*type: MaterialType\.transparency',
      ).allMatches(source).length;
      expect(all, transparent, reason: f.path);
    }
  });
}
