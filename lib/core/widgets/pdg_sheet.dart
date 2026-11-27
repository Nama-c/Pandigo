import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/pandigo_theme.dart';

/// Ouvre une feuille du bas du prototype (`.sheet` sur `.scrim`) : voile
/// `scrim` qui ferme la feuille, entrée par fondu et montée de 48 dp en
/// [PdgMotion.sheetEnter].
Future<T?> showPdgSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  // Navigateur racine : la feuille et son voile passent au-dessus de la
  // barre d'onglets, masquée tant que la feuille est ouverte.
  return Navigator.of(context, rootNavigator: true).push<T>(
    RawDialogRoute<T>(
      barrierDismissible: dismissible,
      barrierLabel: AppLocalizations.of(context).sheetClose,
      barrierColor: context.pdg.scrim,
      transitionDuration: PdgMotion.sheetEnter,
      pageBuilder: (context, _, _) =>
          Align(alignment: Alignment.bottomCenter, child: builder(context)),
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: PdgMotion.sheetEnterCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: AnimatedBuilder(
            animation: curved,
            child: child,
            builder: (context, child) => Transform.translate(
              offset: Offset(
                0,
                PdgMotion.sheetEnterOffsetY * (1 - curved.value),
              ),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}

/// Contenu d'une feuille du bas : `surface`, rayon 20 en haut, ombre de
/// feuille, poignée de 36 × 5 en `line2`, marges 10 / 20 / 34 (au moins la
/// zone sûre du bas + 10), écart [gap] entre les éléments ; titre facultatif
/// en Space Grotesk 20/600. Hauteur limitée à 80 % de l'écran, contenu
/// défilant au-delà.
class PdgSheet extends StatelessWidget {
  const PdgSheet({
    super.key,
    required this.children,
    this.title,
    this.semanticLabel,
    this.gap = 18,
  });

  final List<Widget> children;
  final String? title;

  /// Nom de la boîte de dialogue ; par défaut le titre.
  final String? semanticLabel;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final media = MediaQuery.of(context);
    final bottom = (media.padding.bottom + 10).clamp(34.0, double.infinity);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: semanticLabel ?? title,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.8),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PdgRadius.sheet,
            boxShadow: c.sheetShadow,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 10, 20, bottom),
            child: DefaultTextStyle(
              style: t.body,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: c.line2,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  if (title != null) ...[
                    SizedBox(height: gap),
                    Semantics(
                      header: true,
                      child: Text(
                        title!,
                        style: t.display(PdgDisplaySize.s20, weight: 600),
                      ),
                    ),
                  ],
                  for (final child in children) ...[
                    SizedBox(height: gap),
                    child,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
