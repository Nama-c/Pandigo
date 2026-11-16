import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_icon.dart';

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? PandigoTheme.dark(),
  home: Center(child: child),
);

void main() {
  group('épaisseur du trait', () {
    test('remplace stroke-width sur la balise svg seulement', () {
      const svg =
          '<svg viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">'
          '<path d="M6 12h.01" stroke-width="3"></path></svg>';
      final out = PdgIconLoader.applyStrokeWidth(svg, 2.4);
      expect(
        out,
        contains(
          '<svg viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.4">',
        ),
      );
      expect(out, contains('stroke-width="3"'));
    });

    test('laisse intacte une icône sans trait', () {
      const svg =
          '<svg viewBox="0 0 24 24"><rect fill="currentColor"></rect></svg>';
      expect(PdgIconLoader.applyStrokeWidth(svg, 2.4), svg);
    });

    test('deux épaisseurs donnent deux entrées de cache distinctes', () {
      const a = PdgIconLoader('x.svg', strokeWidth: 2);
      const b = PdgIconLoader('x.svg', strokeWidth: 2.4);
      expect(a == b, isFalse);
      expect(a.cacheKey(null) == b.cacheKey(null), isFalse);
      expect(a, const PdgIconLoader('x.svg', strokeWidth: 2));
    });
  });

  for (final (name, theme) in [
    ('sombre', PandigoTheme.dark()),
    ('clair', PandigoTheme.light()),
  ]) {
    testWidgets('toutes les icônes se chargent et se dessinent ($name)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          Wrap(
            children: [
              for (final i in PdgUiIcon.values) PdgIcon(i),
              for (final c in PdgCategoryIcon.values) PdgIcon.category(c),
            ],
          ),
          theme: theme,
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byType(SvgPicture),
        findsNWidgets(PdgUiIcon.values.length + PdgCategoryIcon.values.length),
      );
    });
  }

  testWidgets('taille et couleur du thème par défaut', (tester) async {
    await tester.pumpWidget(_host(const PdgIcon(PdgUiIcon.search, size: 18)));
    expect(tester.getSize(find.byType(SvgPicture)), const Size(18, 18));
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    final loader = picture.bytesLoader as PdgIconLoader;
    expect(loader.theme?.currentColor, PdgColors.dark.text);
    expect(loader.strokeWidth, 2);
  });

  testWidgets('libellé d\'accessibilité facultatif', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const PdgIcon(PdgUiIcon.search, semanticLabel: 'Rechercher')),
    );
    expect(find.bySemanticsLabel('Rechercher'), findsOneWidget);

    await tester.pumpWidget(_host(const PdgIcon(PdgUiIcon.search)));
    expect(find.bySemanticsLabel('Rechercher'), findsNothing);
    handle.dispose();
  });

  testWidgets('chaque SVG se décode en image vectorielle', (tester) async {
    await tester.runAsync(() async {
      for (final asset in [
        for (final i in PdgUiIcon.values) i.asset,
        for (final c in PdgCategoryIcon.values) c.asset,
      ]) {
        for (final width in [2.0, 2.4]) {
          final info = await vg.loadPicture(
            PdgIconLoader(
              asset,
              strokeWidth: width,
              theme: const SvgTheme(currentColor: Color(0xFFFFFFFF)),
            ),
            null,
          );
          expect(info.size, const Size(24, 24), reason: asset);
          info.picture.dispose();
        }
      }
    });
  });
}
