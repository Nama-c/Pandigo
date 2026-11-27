import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

TextSpan _span(WidgetTester tester, String text) {
  final rich = tester.widget<RichText>(
    find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains(text),
    ),
  );
  TextSpan? found;
  rich.text.visitChildren((s) {
    if (s is TextSpan && s.text == text) found = s;
    return found == null;
  });
  return found!;
}

void main() {
  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('affichage du montant : vide, rempli, erreur', (
        tester,
      ) async {
        Widget display({required bool empty, String? hint, int errors = 0}) =>
            PdgAmountDisplay(
              amount: empty ? '0' : '3 500',
              currency: 'FCFA',
              empty: empty,
              hint: hint,
              error: hint != null,
              errorCount: errors,
            );
        await pumpPdg(tester, display(empty: true), theme: theme);
        final c = colorsAt(tester, find.byType(PdgAmountDisplay));
        expect(_span(tester, '0').style!.color, c.placeholder);
        expect(_span(tester, '0').style!.fontSize, 56);
        expect(_span(tester, 'FCFA').style!.color, c.text3);
        expect(find.bySemanticsLabel('0 FCFA'), findsOneWidget);

        await pumpPdg(tester, display(empty: false), theme: theme);
        expect(_span(tester, '3 500').style!.color, c.text);

        await pumpPdg(
          tester,
          display(empty: true, hint: 'Saisissez un montant.', errors: 1),
          theme: theme,
        );
        expect(
          tester.widget<Text>(find.text('Saisissez un montant.')).style!.color,
          c.statusOverText,
        );
        // La secousse se joue puis revient au repos.
        await tester.pump(const Duration(milliseconds: 100));
        final mid = tester.widget<Transform>(
          find
              .descendant(
                of: find.byType(PdgShake),
                matching: find.byType(Transform),
              )
              .first,
        );
        expect(mid.transform.getTranslation().x, isNot(0));
        await tester.pump(PdgMotion.pinShake);
        final end = tester.widget<Transform>(
          find
              .descendant(
                of: find.byType(PdgShake),
                matching: find.byType(Transform),
              )
              .first,
        );
        expect(end.transform.getTranslation().x, 0);
      });

      testWidgets('curseur lime de 3 × 44 qui clignote', (tester) async {
        await pumpPdg(
          tester,
          const PdgAmountDisplay(amount: '0', currency: 'FCFA', empty: true),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgAmountDisplay));
        final caret = find.byWidgetPredicate(
          (w) => w is Container && w.color == c.spark,
        );
        expect(tester.getSize(caret), const Size(3, 44));
        double opacity() => tester
            .widget<Opacity>(
              find.ancestor(of: caret, matching: find.byType(Opacity)).first,
            )
            .opacity;
        expect(opacity(), 1);
        await tester.pump(const Duration(milliseconds: 600));
        expect(opacity(), 0);
        await tester.pump(const Duration(milliseconds: 500));
        expect(opacity(), 1);
      });

      testWidgets('pavé du montant : touches émises, tailles', (tester) async {
        final pressed = <String>[];
        await pumpPdg(
          tester,
          SizedBox(
            width: 350,
            child: PdgAmountKeypad(
              onDigits: pressed.add,
              onBackspace: () => pressed.add('⌫'),
            ),
          ),
          theme: theme,
        );
        for (final k in ['1', '000', '0', '9']) {
          await tester.tap(find.text(k));
        }
        await tester.tap(find.bySemanticsLabel('Effacer'));
        expect(pressed, ['1', '000', '0', '9', '⌫']);
        expect(
          tester
              .getSize(
                find
                    .ancestor(
                      of: find.text('5'),
                      matching: find.byType(Container),
                    )
                    .first,
              )
              .height,
          52,
        );
        expect(tester.widget<Text>(find.text('000')).style!.fontSize, 20);
        expect(tester.widget<Text>(find.text('5')).style!.fontSize, 24);
      });

      testWidgets('points du code : remplis, erreur, valeur', (tester) async {
        await pumpPdg(
          tester,
          const PdgPinDots(length: 4, filled: 2, semanticLabel: 'Code'),
          theme: theme,
        );
        final c = colorsAt(tester, find.byType(PdgPinDots));
        List<BoxDecoration> dots() => tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .map((a) => a.decoration! as BoxDecoration)
            .toList();
        await tester.pumpAndSettle();
        expect(dots().map((d) => d.color), [
          c.text,
          c.text,
          c.text.withValues(alpha: 0),
          c.text.withValues(alpha: 0),
        ]);
        expect(
          tester.getSemantics(find.byType(PdgPinDots)),
          matchesSemantics(label: 'Code', value: '2 chiffres saisis sur 4'),
        );
        await pumpPdg(
          tester,
          const PdgPinDots(
            length: 6,
            filled: 0,
            error: true,
            semanticLabel: 'Code',
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        expect(dots(), hasLength(6));
        expect(
          dots().every((d) => (d.border! as Border).top.color == c.statusOver),
          isTrue,
        );
      });

      testWidgets('pavé du code : 72 dp, biométrie, effacement', (
        tester,
      ) async {
        final pressed = <String>[];
        await pumpPdg(
          tester,
          PdgPinPad(
            onDigit: pressed.add,
            onBackspace: () => pressed.add('⌫'),
            biometric: PdgPinBiometric(
              icon: PdgUiIcon.faceId,
              label: 'Déverrouiller avec Face ID',
              onPressed: () => pressed.add('bio'),
            ),
          ),
          theme: theme,
        );
        await tester.tap(find.text('7'));
        await tester.tap(find.bySemanticsLabel('Déverrouiller avec Face ID'));
        await tester.tap(find.bySemanticsLabel('Effacer'));
        expect(pressed, ['7', 'bio', '⌫']);
        final key = find
            .ancestor(of: find.text('7'), matching: find.byType(Container))
            .first;
        expect(tester.getSize(key), const Size(72, 72));
        expect(
          tester.widget<Text>(find.text('7')).style!.fontWeight,
          FontWeight.w500,
        );
        // Écart de 28 entre colonnes, 16 entre lignes.
        expect(
          tester.getTopLeft(find.text('8')).dx -
              tester.getTopLeft(find.text('7')).dx,
          closeTo(100, 1),
        );
        expect(
          tester.getCenter(find.text('4')).dy -
              tester.getCenter(find.text('1')).dy,
          closeTo(88, 0.5),
        );
      });
    });
  }

  testWidgets('pavé du code sans biométrie : emplacement vide, non annoncé', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpPdg(tester, PdgPinPad(onDigit: (_) {}, onBackspace: () {}));
    expect(find.bySemanticsLabel(RegExp('Déverrouiller')), findsNothing);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('pavé du montant en EUR : « , » à la place de « 000 » (D-26)', (
    tester,
  ) async {
    final keys = <String>[];
    await pumpPdg(
      tester,
      PdgAmountKeypad(decimal: true, onDigits: keys.add, onBackspace: () {}),
    );
    expect(find.text('000'), findsNothing);
    await tester.tap(find.text(','));
    expect(keys, [',']);
    expect(find.bySemanticsLabel('Virgule'), findsOneWidget);
  });
}
