import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';

/// Valeurs relevées dans design/canvas/Prototype.dc.html (ADR-0016).
void main() {
  test('écarts I-3 et I-4 corrigés d\'après le prototype', () {
    expect(PdgSize.ringGauge, 46);
    final s = const PdgTextStyles(PdgColors.dark).amountXL;
    expect(s.fontSize, 40);
    expect(s.letterSpacing, closeTo(-0.8, 1e-9));
    expect(s.height, 1.05);
  });

  test('les 22 tailles de texte du prototype sont disponibles (D-09)', () {
    final sizes = {
      for (final s in PdgTextSize.values) s.value,
      for (final s in PdgDisplaySize.values) s.value,
    };
    expect(sizes, hasLength(22));
    expect(PdgTextSize.values.map((s) => s.value), [
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      20,
      22,
      26,
    ]);
    expect(PdgDisplaySize.values.map((s) => s.value), [
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      22,
      24,
      26,
      28,
      30,
      32,
      40,
      44,
      48,
      56,
    ]);
  });

  test('la palette des catégories compte 11 couleurs dans chaque thème', () {
    expect(PdgCategoryColor.values, hasLength(11));
    for (final c in [PdgColors.dark, PdgColors.light]) {
      expect(c.palette.keys.toSet(), PdgCategoryColor.values.toSet());
    }
    expect(
      PdgColors.dark.category(PdgCategoryColor.orange),
      const Color(0xFFF59E5B),
    );
    expect(
      PdgColors.light.category(PdgCategoryColor.orange),
      const Color(0xFFE0782A),
    );
  });

  test('couleurs décoratives et voile ajoutés (I-11)', () {
    expect(PdgColors.dark.deco1, const Color(0xFF14141E));
    expect(PdgColors.dark.deco2, const Color(0xFF111119));
    expect(PdgColors.light.deco1, const Color(0xFFE9E9F0));
    expect(PdgColors.light.deco2, const Color(0xFFEEEEF3));
    expect(PdgColors.dark.scrim, const Color(0x8C05050A));
  });

  test(
    'ombres : aucune ombre de carte en sombre, ombres du prototype en clair',
    () {
      expect(PdgColors.dark.cardShadow, isEmpty);
      expect(PdgColors.light.cardShadow, const [
        BoxShadow(
          color: Color(0x0D0E0E14),
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
      ]);
      expect(PdgColors.dark.toastShadow, PdgColors.light.toastShadow);
      expect(PdgColors.dark.sheetShadow.single.offset, const Offset(0, -8));
    },
  );

  test('les styles nommés n\'utilisent que des graisses embarquées', () {
    const t = PdgTextStyles(PdgColors.dark);
    final styles = [
      t.amountHero,
      t.amountXL,
      t.wordmark,
      t.titleLarge,
      t.titleOnboarding,
      t.titleScreen,
      t.titleMedium,
      t.amountMedium,
      t.pinKey,
      t.keypad,
      t.body,
      t.bodyRegular,
      t.subtle,
      t.button,
      t.segment,
      t.chip,
      t.overline,
      t.tabLabel,
    ];
    for (final s in styles) {
      final weight = s.fontWeight!.value;
      final allowed = s.fontFamily == PdgFonts.display
          ? PdgFonts.displayWeights
          : PdgFonts.textWeights;
      expect(allowed, contains(weight), reason: '${s.fontFamily} $weight');
    }
  });

  test('text() et display() appliquent taille, graisse et espacement', () {
    const t = PdgTextStyles(PdgColors.light);
    final s = t.display(
      PdgDisplaySize.s26,
      weight: 700,
      letterSpacingEm: -0.02,
      height: 32 / 26,
    );
    expect(s.fontFamily, PdgFonts.display);
    expect(s.fontSize, 26);
    expect(s.fontWeight, FontWeight.w700);
    expect(s.letterSpacing, closeTo(-0.52, 1e-9));
    expect(s.color, PdgColors.light.text);

    final r = t.text(
      PdgTextSize.s13,
      tabular: true,
      color: PdgColors.light.text3,
    );
    expect(r.fontFamily, PdgFonts.text);
    expect(r.fontWeight, FontWeight.w400);
    expect(r.height, isNull);
    expect(r.fontFeatures, isNotEmpty);
    expect(r.color, PdgColors.light.text3);
  });
}
