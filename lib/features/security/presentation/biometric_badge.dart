import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/security_repository.dart';
import 'security_labels.dart';

enum BioBadgeState { idle, checking, done }

/// Cercle biométrique du prototype (E04 : 120, E21 : 132) : `surface` et
/// ombre de carte, visage ou empreinte `accent` (trait 1,6) ; pendant la
/// vérification, onde `primary` de 0 à 24 dp en
/// [PdgMotion.biometricScanPulse] ; en cas de succès, coche `income`.
class BiometricBadge extends StatefulWidget {
  const BiometricBadge({
    required this.kind,
    required this.state,
    required this.size,
    super.key,
  });

  final BiometricKind kind;
  final BioBadgeState state;
  final double size;

  @override
  State<BiometricBadge> createState() => _BiometricBadgeState();
}

class _BiometricBadgeState extends State<BiometricBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: PdgMotion.biometricScanPulse,
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(BiometricBadge old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.state == BioBadgeState.checking) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final done = widget.state == BioBadgeState.done;
    final iconSize = widget.size * 0.45;
    return Semantics(
      image: true,
      label: l10n.bioName(bioKey(widget.kind)),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.surface,
            shape: BoxShape.circle,
            boxShadow: [
              ...c.cardShadow,
              if (widget.state == BioBadgeState.checking)
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.45 * (1 - _pulse.value)),
                  spreadRadius: 24 * _pulse.value,
                ),
            ],
          ),
          child: child,
        ),
        child: done
            ? PdgIcon(PdgUiIcon.check, size: iconSize, color: c.income)
            : PdgIcon(
                bioIcon(widget.kind),
                size: iconSize,
                color: c.accent,
                strokeWidth: 1.6,
              ),
      ),
    );
  }
}
