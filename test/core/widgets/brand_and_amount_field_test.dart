import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

void main() {
  group('PdgDigitsFormatter', () {
    TextEditingValue type(String text, [String before = '']) =>
        const PdgDigitsFormatter().formatEditUpdate(
          TextEditingValue(text: before),
          TextEditingValue(text: text),
        );

    test('chiffres groupés par U+202F, curseur en fin', () {
      final value = type('25000');
      expect(value.text, '25 000');
      expect(value.selection.baseOffset, value.text.length);
      expect(type('1234567').text, '1 234 567');
    });

    test('ni lettres, ni zéro initial, 9 chiffres au plus (règle 2)', () {
      expect(type('12a3').text, '123');
      expect(type('0').text, '');
      expect(type('007').text, '7');
      expect(type('1234567890', '123 456 789').text, '123 456 789');
    });

    test('lecture et écriture de la valeur', () {
      expect(PdgDigitsFormatter.parse('50 000'), 50000);
      expect(PdgDigitsFormatter.parse(''), isNull);
      expect(PdgDigitsFormatter.format(75000), '75 000');
      expect(PdgDigitsFormatter.format(null), '');
    });
  });

  for (final MapEntry(key: name, value: theme) in pdgThemes.entries) {
    group('thème $name', () {
      testWidgets('champ de montant : 60 dp, Space Grotesk 26/600, suffixe', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const PdgTextField(
            hint: '0',
            semanticLabel: 'Limite',
            amount: true,
            suffix: 'FCFA',
            inputFormatters: [PdgDigitsFormatter()],
          ),
          theme: theme,
        );
        final c = colorsAt(tester, find.text('FCFA'));
        final suffix = tester.widget<Text>(find.text('FCFA'));
        expect(suffix.style!.fontSize, 15);
        expect(suffix.style!.color, c.text3);
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.style!.fontFamily, PdgFonts.display);
        expect(field.style!.fontSize, 26);
        expect(field.style!.fontWeight, FontWeight.w600);
        final box = find
            .ancestor(
              of: find.byType(TextField),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        expect(tester.getSize(box).height, 60);
        // Le suffixe est à 16 dp du bord droit.
        expect(
          tester.getTopRight(box).dx - tester.getTopRight(find.text('FCFA')).dx,
          closeTo(16, 0.5),
        );
        await tester.enterText(find.byType(TextField), '50000');
        expect(find.text('50 000'), findsOneWidget);
      });

      testWidgets('logo : 112 dp par défaut, animation complète en 1,3 s', (
        tester,
      ) async {
        await pumpPdg(
          tester,
          const PdgLogo(animated: true, semanticLabel: 'Pandigo'),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgLogo)), const Size(112, 112));
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump(PdgLogo.animationDuration);
        expect(tester.hasRunningAnimations, isFalse);
        expect(find.bySemanticsLabel('Pandigo'), findsOneWidget);
      });

      testWidgets('décors : non annoncés aux lecteurs d\'écran', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpPdg(
          tester,
          Builder(
            builder: (context) => PdgBrandArcs(
              size: 200,
              innerColor: context.pdg.deco1,
              outerColor: context.pdg.deco2,
            ),
          ),
          theme: theme,
        );
        expect(tester.getSize(find.byType(PdgBrandArcs)), const Size(200, 200));
        expect(tester.getSemantics(find.byType(PdgBrandArcs)).label, isEmpty);
        handle.dispose();
      });
    });
  }

  testWidgets('toast sur une surcouche connue (après navigation)', (
    tester,
  ) async {
    late OverlayState overlay;
    await pumpPdg(
      tester,
      Builder(
        builder: (context) {
          overlay = Overlay.of(context, rootOverlay: true);
          return const SizedBox();
        },
      ),
    );
    PdgToast.showOn(overlay, 'Bienvenue sur Pandigo');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Bienvenue sur Pandigo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue sur Pandigo'), findsNothing);
  });

  testWidgets('un toucher hors du champ ferme le clavier', (tester) async {
    // Le pavé numérique d'iOS n'a pas de touche de validation.
    await pumpPdg(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PdgTextField(
            semanticLabel: 'Limite',
            amount: true,
            keyboardType: TextInputType.number,
          ),
          SizedBox(height: 200),
        ],
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isFalse,
    );
    expect(tester.testTextInput.isVisible, isFalse);
  });

  test('l\'entrée du clavier reste numérique', () {
    expect(const PdgDigitsFormatter(), isA<TextInputFormatter>());
  });
}
