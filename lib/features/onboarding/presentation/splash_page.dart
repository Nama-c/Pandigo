import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Splash (E01) : logo dont l'arc se dessine, mot-symbole, slogan, barre de
/// chargement et anneaux décoratifs. Toucher l'écran passe ; sinon il passe
/// seul après [PdgMotion.splashAutoAdvance] (2,2 s, comme le prototype).
///
/// [onDone] est appelé une seule fois ; l'écran ne décide pas de la suite.
class SplashPage extends StatefulWidget {
  const SplashPage({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  // Mot-symbole (`pdg-rise`, 1,4 s) et barre (`pdg-load`, 1,9 s) suivent la
  // même horloge.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _loadBar,
  )..forward();
  late final Timer _timer;
  bool _done = false;

  static const _wordRise = Duration(milliseconds: 1400);
  static const _loadBar = Duration(milliseconds: 1900);

  @override
  void initState() {
    super.initState();
    _timer = Timer(PdgMotion.splashAutoAdvance, _finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final rise = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        0.4 * _wordRise.inMilliseconds / _loadBar.inMilliseconds,
        _wordRise.inMilliseconds / _loadBar.inMilliseconds,
        curve: Curves.easeOut,
      ),
    );
    final load = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    // Tout l'écran est un bouton, sans retour visuel d'appui (le prototype
    // n'en montre pas).
    return Semantics(
      button: true,
      label: l10n.splashOpen,
      onTap: _finish,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: ColoredBox(
          color: c.bg,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: -115,
                top: 112,
                child: PdgBrandArcs(
                  size: 620,
                  innerColor: c.deco1,
                  outerColor: c.deco2,
                ),
              ),
              Center(
                child: Padding(
                  // `margin-top: -40px` du prototype dans une colonne centrée.
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PdgLogo(animated: true),
                      const SizedBox(height: 22),
                      AnimatedBuilder(
                        animation: rise,
                        builder: (context, child) => Opacity(
                          opacity: rise.value,
                          child: Transform.translate(
                            offset: Offset(0, 8 * (1 - rise.value)),
                            child: child,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              l10n.splashWordmark,
                              style: t.wordmark.copyWith(color: c.text),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.splashTagline,
                              style: t.text(PdgTextSize.s15, color: c.text3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 64,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      width: 40,
                      height: 4,
                      child: ColoredBox(
                        color: c.surface2,
                        child: AnimatedBuilder(
                          animation: load,
                          builder: (context, _) => FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: load.value,
                            child: ColoredBox(color: c.primary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
