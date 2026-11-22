import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/security.dart';
import '../domain/security_providers.dart';
import '../domain/security_repository.dart';
import 'biometric_badge.dart';
import 'lock_controller.dart';
import 'pin_flow_page.dart';
import 'security_labels.dart';

/// Écran de verrouillage (E04), posé au-dessus du routeur (ADR-0003) : il a
/// son propre navigateur pour ses feuilles et le parcours « Code oublié »
/// (D-46). [onUnlocked] reçoit le toast éventuel à afficher sur
/// l'application ; [onEraseRequested] ouvre la confirmation de D-39 et
/// renvoie `true` si tout a été effacé.
class LockScreen extends StatelessWidget {
  const LockScreen({
    required this.onUnlocked,
    required this.onEraseRequested,
    super.key,
  });

  final ValueChanged<String?> onUnlocked;
  final Future<bool> Function(BuildContext context) onEraseRequested;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateInitialRoutes: (_, _) => [
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => _LockBody(
          onUnlocked: onUnlocked,
          onEraseRequested: onEraseRequested,
        ),
      ),
    ],
  );
}

class _LockBody extends ConsumerStatefulWidget {
  const _LockBody({required this.onUnlocked, required this.onEraseRequested});

  final ValueChanged<String?> onUnlocked;
  final Future<bool> Function(BuildContext context) onEraseRequested;

  @override
  ConsumerState<_LockBody> createState() => _LockBodyState();
}

class _LockBodyState extends ConsumerState<_LockBody> {
  /// Mode biométrique : seulement si elle est activée et disponible.
  bool _bioMode = false;
  BiometricKind? _bio;
  BioBadgeState _badge = BioBadgeState.idle;
  String _entry = '';
  String? _error;
  int _errorCount = 0;
  bool _busy = false;
  DateTime? _lockedUntil;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final security = ref.read(securityStateProvider).value;
    final attempts = await ref.read(securityRepositoryProvider).readAttempts();
    final until = attempts.lockedUntil;
    if (until != null) _lockUntil(until);
    if (security?.biometricEnabled != true) return;
    final device = await ref.read(deviceAuthProvider).capabilities();
    if (!mounted || device.biometric == null) return;
    setState(() {
      _bio = device.biometric;
      _bioMode = true;
    });
    // La biométrie est lancée dès l'affichage (D-45).
    await _biometric();
  }

  Future<void> _biometric() async {
    if (_badge == BioBadgeState.checking) return;
    setState(() {
      _bioMode = true;
      _badge = BioBadgeState.checking;
    });
    final l10n = AppLocalizations.of(context);
    final lock = ref.read(lockControllerProvider.notifier);
    final ok = await lock.external(
      () => ref
          .read(deviceAuthProvider)
          .authenticateBiometric(l10n.bioPromptUnlock),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _badge = BioBadgeState.idle);
      return;
    }
    setState(() => _badge = BioBadgeState.done);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    lock.unlock();
    widget.onUnlocked(null);
  }

  void _lockUntil(DateTime until) {
    final clock = ref.read(clockProvider);
    if (!clock.now().isBefore(until)) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (!clock.now().isBefore(until)) {
        timer.cancel();
        setState(() => _lockedUntil = null);
      } else {
        setState(() {});
      }
    });
    if (mounted) {
      setState(() {
        _lockedUntil = until;
        _entry = '';
      });
    }
  }

  int get _digits =>
      (ref.read(securityStateProvider).value?.pinLength ?? PinLength.four)
          .digits;

  void _digit(String d) {
    if (_busy || _lockedUntil != null || _entry.length >= _digits) return;
    setState(() {
      _entry += d;
      _error = null;
    });
    if (_entry.length == _digits) {
      _busy = true;
      Future<void>.delayed(const Duration(milliseconds: 160), _verify);
    }
  }

  void _backspace() {
    if (_busy || _entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    try {
      final check = await ref.read(securityRepositoryProvider).verify(_entry);
      if (!mounted) return;
      switch (check) {
        case PinAccepted():
          ref.read(lockControllerProvider.notifier).unlock();
          widget.onUnlocked(null);
        case PinRejected(:final attemptsLeft):
          setState(() {
            _entry = '';
            _error = l10n.pinWrong(attemptsLeft);
            _errorCount++;
          });
        case PinLockedOut(:final until):
          setState(() {
            _error = null;
            _errorCount++;
          });
          _lockUntil(until);
      }
    } finally {
      _busy = false;
    }
  }

  /// Code oublié (D-46) : authentification de l'appareil, puis nouveau
  /// code ; sans sécurité sur le téléphone, l'effacement des données.
  Future<void> _forgot() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final result = await ref
        .read(lockControllerProvider.notifier)
        .external(
          () => ref
              .read(deviceAuthProvider)
              .authenticateDevice(l10n.devicePromptRecover),
        );
    if (!mounted) return;
    switch (result) {
      case DeviceAuthResult.success:
        final done = await navigator.push<PinFlowResult>(
          PageRouteBuilder(
            pageBuilder: (_, _, _) =>
                const PinFlowPage(mode: PinFlowMode.recover),
            transitionDuration: PdgMotion.screenEnter,
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
        if (done == null || !mounted) return;
        ref.read(lockControllerProvider.notifier).unlock();
        widget.onUnlocked(l10n.pinChangedToast);
      case DeviceAuthResult.failed:
        return;
      case DeviceAuthResult.unavailable:
        final erase = await showPdgSheet<bool>(
          context,
          builder: (context) => const _NoDeviceSecuritySheet(),
        );
        if (erase != true || !mounted) return;
        await widget.onEraseRequested(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final lock = ref.watch(lockControllerProvider);
    final security = ref.watch(securityStateProvider).value;
    final now = ref.watch(clockProvider).now();
    final lockedUntil = _lockedUntil;
    final bio = _bio;
    final bioEnabled = security?.biometricEnabled == true && bio != null;

    final subtitle = lock.reason == LockReason.auto && lock.delay != null
        ? l10n.lockSubAuto(delayKey(lock.delay!))
        : l10n.lockSub;
    final error = lockedUntil != null
        ? lockoutMessage(l10n, lockedUntil.difference(now))
        : _error;

    final header = [
      const PdgLogo(size: 64),
      const SizedBox(height: 22),
      Semantics(
        header: true,
        child: Text(
          l10n.lockTitle,
          textAlign: TextAlign.center,
          style: t
              .display(PdgDisplaySize.s26, weight: 600)
              .copyWith(height: 32 / 26),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        textAlign: TextAlign.center,
        style: t.text(PdgTextSize.s15, color: c.text3),
      ),
    ];

    final Widget content;
    if (_bioMode && bio != null) {
      content = Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                BiometricBadge(kind: bio, state: _badge, size: 120),
                const SizedBox(height: 18),
                Semantics(
                  liveRegion: true,
                  child: SizedBox(
                    height: 18,
                    child: Text(switch (_badge) {
                      BioBadgeState.checking => l10n.lockChecking,
                      BioBadgeState.done => l10n.lockUnlocked,
                      BioBadgeState.idle => '',
                    }, style: t.text(PdgTextSize.s14, color: c.text3)),
                  ),
                ),
              ],
            ),
          ),
          PdgButton(
            label: l10n.bioUnlockWith(bioKey(bio)),
            onPressed: _biometric,
          ),
          const SizedBox(height: 6),
          PdgButton(
            variant: PdgButtonVariant.text,
            label: l10n.lockUsePin,
            onPressed: () => setState(() => _bioMode = false),
          ),
        ],
      );
    } else {
      content = Column(
        children: [
          const SizedBox(height: 40),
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
                style: t.text(PdgTextSize.s13, color: c.statusOverText),
              ),
            ),
          ),
          const Spacer(),
          PdgPinPad(
            enabled: lockedUntil == null,
            onDigit: _digit,
            onBackspace: _backspace,
            biometric: bioEnabled
                ? PdgPinBiometric(
                    icon: bioIcon(bio),
                    label: l10n.bioUnlockWith(bioKey(bio)),
                    onPressed: _biometric,
                  )
                : null,
          ),
          const SizedBox(height: 22),
          PdgPressable(
            onPressed: _forgot,
            semanticLabel: bioEnabled ? l10n.lockForgotBio : l10n.lockForgot,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: PdgSize.touchMin,
                maxWidth: 290,
              ),
              child: Center(
                child: Text(
                  bioEnabled ? l10n.lockForgotBio : l10n.lockForgot,
                  textAlign: TextAlign.center,
                  style: bioEnabled
                      ? t.subtle
                      : t.text(PdgTextSize.s14, weight: 600, color: c.accent),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            insets.top + 36,
            24,
            insets.bottom + 24,
          ),
          child: Column(
            children: [
              ...header,
              Expanded(child: content),
            ],
          ),
        ),
      ),
    );
  }
}

/// Téléphone sans sécurité (D-46) : explication, « Effacer toutes les
/// données » (mène à la confirmation de D-39) et « Fermer ». `true` pour
/// effacer.
class _NoDeviceSecuritySheet extends StatelessWidget {
  const _NoDeviceSecuritySheet();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return PdgSheet(
      semanticLabel: l10n.forgotNoSecurityTitle,
      gap: 14,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.only(top: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(16),
            ),
            child: PdgIcon(PdgUiIcon.smartphone, size: 22, color: c.text2),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            l10n.forgotNoSecurityTitle,
            style: t.display(PdgDisplaySize.s20, weight: 600),
          ),
        ),
        Text(
          l10n.forgotNoSecurityBody,
          style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                variant: PdgButtonVariant.destructive,
                label: l10n.forgotErase,
                onPressed: () => navigator.pop(true),
              ),
              const SizedBox(height: 4),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.forgotClose,
                onPressed: () => navigator.pop(false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
