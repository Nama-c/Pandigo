import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pandigo/app/router/sheet_page.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

/// Écran d'origine : ouvre la feuille, reçoit son résultat, affiche le toast
/// (ADR-0003). Textes de démonstration propres au test.
class _Origin extends StatelessWidget {
  const _Origin();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.pdg.bg,
    child: Center(
      child: PdgButton(
        label: 'Ouvrir',
        onPressed: () async {
          final result = await context.push<String>('/sheet');
          if (result != null && context.mounted) {
            PdgToast.show(context, result);
          }
        },
      ),
    ),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.pdg.surface,
    child: Center(
      child: PdgButton(
        label: 'Valider',
        onPressed: () => context.pop('Budget créé'),
      ),
    ),
  );
}

void main() {
  late GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const _Origin()),
        GoRoute(
          path: '/sheet',
          pageBuilder: (_, state) =>
              PdgSheetPage<String>(key: state.pageKey, child: const _Sheet()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: PandigoTheme.dark(),
        builder: (context, child) =>
            DefaultTextStyle(style: context.pdgText.body, child: child!),
      ),
    );
  }

  testWidgets('entrée de la feuille : fondu et montée de 48 dp en 340 ms', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Ouvrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final start = tester.getTopLeft(find.byType(_Sheet));
    expect(start.dy, closeTo(PdgMotion.sheetEnterOffsetY, 2));
    await tester.pump(PdgMotion.sheetEnter);
    expect(tester.getTopLeft(find.byType(_Sheet)).dy, 0);
    await tester.pumpAndSettle();
  });

  testWidgets('la feuille rend un résultat, l\'origine affiche le toast', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valider'));
    await tester.pump();
    await tester.pump(PdgMotion.sheetEnter);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(_Sheet), findsNothing);
    expect(find.text('Budget créé'), findsOneWidget);
    await tester.pump(PdgMotion.toastVisible);
    await tester.pumpAndSettle();
    expect(find.text('Budget créé'), findsNothing);
  });
}
