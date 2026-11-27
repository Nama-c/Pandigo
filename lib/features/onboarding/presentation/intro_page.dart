import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import 'intro_illustrations.dart';

/// Présentation (E02) : exactement 3 pages **[V]**, aucune question, aucune
/// permission. Le bouton principal avance ; « Passer » (pages 1 et 2) et le
/// bouton de la page 3 ouvrent la configuration ([onFinished]). Le retour du
/// système revient à la page précédente.
class IntroPage extends StatefulWidget {
  const IntroPage({required this.onFinished, this.onRestore, super.key});

  final VoidCallback onFinished;

  /// « Restaurer une sauvegarde » : retrouver ses données sur un nouveau
  /// téléphone sans refaire la configuration (D-48).
  final VoidCallback? onRestore;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  int _page = 0;

  void _next() {
    if (_page < 2) {
      setState(() => _page++);
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final (title, body, cta) = switch (_page) {
      0 => (l10n.intro1Title, l10n.intro1Body, l10n.intro1Cta),
      1 => (l10n.intro2Title, l10n.intro2Body, l10n.intro2Cta),
      _ => (l10n.intro3Title, l10n.intro3Body, l10n.intro3Cta),
    };

    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page > 0) setState(() => _page--);
      },
      child: ColoredBox(
        color: c.bg,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              insets.top + 10,
              24,
              insets.bottom + 36,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    constraints.maxHeight - insets.top - insets.bottom - 46,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            Expanded(
                              child: PdgStepProgress(
                                current: _page + 1,
                                semanticLabel: l10n.introProgress,
                              ),
                            ),
                            if (_page < 2) ...[
                              const SizedBox(width: 16),
                              PdgPressable(
                                onPressed: widget.onFinished,
                                semanticLabel: l10n.introSkip,
                                child: SizedBox(
                                  height: 44,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Center(
                                      child: Text(
                                        l10n.introSkip,
                                        style: t.text(
                                          PdgTextSize.s15,
                                          weight: 500,
                                          color: c.text3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 372,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: IntroIllustration(page: _page),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        header: true,
                        child: Text(title, style: t.titleOnboarding),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        body,
                        style: t.text(
                          PdgTextSize.s15,
                          height: 1.5,
                          color: c.text3,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: PdgButton(label: cta, onPressed: _next),
                  ),
                  if (widget.onRestore != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: PdgButton(
                        variant: PdgButtonVariant.text,
                        label: l10n.introRestore,
                        onPressed: widget.onRestore,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
