import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/security.dart';
import '../domain/security_providers.dart';
import 'security_labels.dart';

/// Parcours de E20.
enum PinFlowMode {
  /// Choisir → confirmer.
  setup,

  /// Code actuel → nouveau code → confirmer.
  change,

  /// Code actuel.
  disable,

  /// Code oublié, après l'authentification de l'appareil (D-46) : nouveau
  /// code → confirmer.
  recover,
}

/// Ce que E20 a fait ; `null` si l'utilisateur est revenu en arrière.
enum PinFlowResult { created, changed, disabled }

enum _Stage { verify, choose, confirm }

/// Code d'accès (E20) : en-tête (retour, étape), titre, texte, 4 ou 6
/// points, message d'erreur, lien de longueur et pavé rond. Validation
/// automatique 160 ms après le dernier chiffre.
class PinFlowPage extends ConsumerStatefulWidget {
  const PinFlowPage({required this.mode, super.key});

  final PinFlowMode mode;

  @override
  ConsumerState<PinFlowPage> createState() => _PinFlowPageState();
}

class _PinFlowPageState extends ConsumerState<PinFlowPage> {
  late _Stage _stage;
  late PinLength _length;
  String _entry = '';
  String _draft = '';
  String? _error;
  int _errorCount = 0;
  bool _busy = false;
  DateTime? _lockedUntil;
  Timer? _unlockTimer;

  bool get _verifying => _stage == _Stage.verify;

  @override
  void initState() {
    super.initState();
    _stage = switch (widget.mode) {
      PinFlowMode.change || PinFlowMode.disable => _Stage.verify,
      PinFlowMode.setup || PinFlowMode.recover => _Stage.choose,
    };
    _length = PinLength.four;
    final current = ref.read(securityStateProvider).value?.pinLength;
    if (current != null && widget.mode != PinFlowMode.setup) {
      _length = current;
    }
    if (_verifying) _restoreLockout();
  }

  @override
  void dispose() {
    _unlockTimer?.cancel();
    super.dispose();
  }

  /// Un blocage en cours survit au redémarrage (D-43).
  Future<void> _restoreLockout() async {
    final attempts = await ref.read(securityRepositoryProvider).readAttempts();
    final until = attempts.lockedUntil;
    if (until != null && mounted) _lockUntil(until);
  }

  /// Pavé inactif jusqu'à [until] ; le message se met à jour chaque
  /// seconde.
  void _lockUntil(DateTime until) {
    final clock = ref.read(clockProvider);
    if (!clock.now().isBefore(until)) return;
    _unlockTimer?.cancel();
    _unlockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (!clock.now().isBefore(until)) {
        timer.cancel();
        setState(() => _lockedUntil = null);
      } else {
        setState(() {});
      }
    });
    setState(() {
      _lockedUntil = until;
      _entry = '';
    });
  }

  int get _digits => _verifying
      ? (ref.read(securityStateProvider).value?.pinLength ?? _length).digits
      : _length.digits;

  void _digit(String d) {
    if (_busy || _lockedUntil != null || _entry.length >= _digits) return;
    setState(() {
      _entry += d;
      _error = null;
    });
    if (_entry.length == _digits) {
      _busy = true;
      Future<void>.delayed(const Duration(milliseconds: 160), _complete);
    }
  }

  void _backspace() {
    if (_busy || _entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _complete() async {
    final entry = _entry;
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(securityRepositoryProvider);
    try {
      switch (_stage) {
        case _Stage.verify:
          switch (await repository.verify(entry)) {
            case PinAccepted():
              if (widget.mode == PinFlowMode.disable) {
                await repository.disablePin();
                if (mounted) Navigator.of(context).pop(PinFlowResult.disabled);
                return;
              }
              _next(_Stage.choose);
            case PinRejected(:final attemptsLeft):
              _fail(l10n.pinWrong(attemptsLeft));
            case PinLockedOut(:final until):
              _fail(null);
              _lockUntil(until);
          }
        case _Stage.choose:
          _draft = entry;
          _next(_Stage.confirm);
        case _Stage.confirm:
          if (entry != _draft) {
            _draft = '';
            _stage = _Stage.choose;
            _fail(l10n.pinMismatch);
            return;
          }
          await repository.setPin(entry);
          if (!mounted) return;
          Navigator.of(context).pop(
            widget.mode == PinFlowMode.setup
                ? PinFlowResult.created
                : PinFlowResult.changed,
          );
      }
    } finally {
      _busy = false;
    }
  }

  void _next(_Stage stage) {
    if (!mounted) return;
    setState(() {
      _stage = stage;
      _entry = '';
      _error = null;
    });
  }

  void _fail(String? message) {
    if (!mounted) return;
    setState(() {
      _entry = '';
      _error = message;
      _errorCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final now = ref.watch(clockProvider).now();
    final lockedUntil = _lockedUntil;
    final error = lockedUntil != null
        ? lockoutMessage(l10n, lockedUntil.difference(now))
        : _error;

    final step = switch (widget.mode) {
      PinFlowMode.setup => l10n.pinStepNew,
      PinFlowMode.change => l10n.pinStepChange,
      PinFlowMode.disable => l10n.pinStepDisable,
      PinFlowMode.recover => l10n.pinStepRecover,
    };
    final (title, body) = switch (_stage) {
      _Stage.verify => (
        l10n.pinCurrentTitle,
        widget.mode == PinFlowMode.disable
            ? l10n.pinCurrentBodyDisable
            : l10n.pinCurrentBodyChange,
      ),
      _Stage.choose => (
        widget.mode == PinFlowMode.setup
            ? l10n.pinChooseTitle
            : l10n.pinChooseNewTitle,
        l10n.pinChooseBody(_length.digits),
      ),
      _Stage.confirm => (l10n.pinConfirmTitle, l10n.pinConfirmBody),
    };

    return ColoredBox(
      color: c.bg,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          insets.top + 10,
          24,
          insets.bottom + 24,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  PdgIconButton(
                    icon: PdgUiIcon.chevronLeft,
                    semanticLabel: l10n.pinCancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Text(step, style: t.subtle),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 28),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: t
                            .display(PdgDisplaySize.s26, weight: 600)
                            .copyWith(height: 32 / 26),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 290),
                      child: Text(
                        body,
                        textAlign: TextAlign.center,
                        style: t.text(
                          PdgTextSize.s15,
                          height: 1.5,
                          color: c.text3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    PdgPinDots(
                      length: _digits,
                      filled: _entry.length,
                      error: error != null,
                      errorCount: _errorCount,
                      semanticLabel: l10n.pinField,
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      liveRegion: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 18),
                        child: Text(
                          error ?? '',
                          textAlign: TextAlign.center,
                          style: t.text(
                            PdgTextSize.s13,
                            color: c.statusOverText,
                          ),
                        ),
                      ),
                    ),
                    if (_stage == _Stage.choose)
                      PdgPressable(
                        semanticLabel: _length == PinLength.four
                            ? l10n.pinUseSix
                            : l10n.pinUseFour,
                        onPressed: () => setState(() {
                          _length = _length == PinLength.four
                              ? PinLength.six
                              : PinLength.four;
                          _entry = '';
                          _error = null;
                        }),
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              _length == PinLength.four
                                  ? l10n.pinUseSix
                                  : l10n.pinUseFour,
                              style: t.text(
                                PdgTextSize.s14,
                                weight: 600,
                                color: c.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            PdgPinPad(
              enabled: lockedUntil == null,
              onDigit: _digit,
              onBackspace: _backspace,
            ),
          ],
        ),
      ),
    );
  }
}
