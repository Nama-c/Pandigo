import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/security.dart';
import '../domain/security_providers.dart';
import '../domain/security_repository.dart';
import 'lock_controller.dart';
import 'pin_flow_page.dart';
import 'security_labels.dart';

/// Confidentialité et sécurité (E19) : carte d'invitation sans code,
/// Verrouillage (code, modification, biométrie, verrouillage automatique),
/// « Verrouiller maintenant », Vos données. [openPin] ouvre E20,
/// [openBiometric] ouvre E21 ; les feuilles E22 et E23 sont ici.
class SecurityPage extends ConsumerWidget {
  const SecurityPage({
    required this.openPin,
    required this.openBiometric,
    super.key,
  });

  final Future<PinFlowResult?> Function(PinFlowMode mode) openPin;
  final Future<bool?> Function({required bool afterSetup}) openBiometric;

  Future<void> _enablePin(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final created = await openPin(PinFlowMode.setup);
    if (created != PinFlowResult.created || !context.mounted) return;
    // E21 juste après la création, si le téléphone a une biométrie (§3.16).
    final device = await ref.read(deviceAuthProvider).capabilities();
    final kind = device.biometric;
    if (kind != null && context.mounted) {
      final enabled = await openBiometric(afterSetup: true);
      if (!context.mounted) return;
      PdgToast.show(
        context,
        enabled == true
            ? l10n.bioEnabledToast(bioKey(kind))
            : l10n.pinEnabledToast,
      );
      return;
    }
    if (context.mounted) PdgToast.show(context, l10n.pinEnabledToast);
  }

  Future<void> _disablePin(
    BuildContext context,
    SecurityState state,
    BiometricKind? kind,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPdgSheet<bool>(
      context,
      builder: (context) => _DisablePinSheet(
        biometric: state.biometricEnabled && kind != null ? kind : null,
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final done = await openPin(PinFlowMode.disable);
    if (done == PinFlowResult.disabled && context.mounted) {
      PdgToast.show(context, l10n.pinDisabledToast, tone: PdgToastTone.neutral);
    }
  }

  Future<void> _changePin(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final done = await openPin(PinFlowMode.change);
    if (done == PinFlowResult.changed && context.mounted) {
      PdgToast.show(context, l10n.pinChangedToast);
    }
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    BiometricKind kind, {
    required bool enable,
  }) async {
    final l10n = AppLocalizations.of(context);
    if (enable) {
      final enabled = await openBiometric(afterSetup: false);
      if (enabled == true && context.mounted) {
        PdgToast.show(context, l10n.bioEnabledToast(bioKey(kind)));
      }
      return;
    }
    await ref
        .read(securityRepositoryProvider)
        .setBiometricEnabled(enabled: false);
    if (context.mounted) {
      PdgToast.show(
        context,
        l10n.bioDisabledToast(bioKey(kind)),
        tone: PdgToastTone.neutral,
      );
    }
  }

  Future<void> _chooseAutoLock(
    BuildContext context,
    WidgetRef ref,
    AutoLockDelay current,
  ) async {
    final l10n = AppLocalizations.of(context);
    final delay = await showPdgSheet<AutoLockDelay>(
      context,
      builder: (context) => _AutoLockSheet(selected: current),
    );
    if (delay == null || !context.mounted) return;
    await ref.read(securityRepositoryProvider).setAutoLock(delay);
    if (context.mounted) {
      PdgToast.show(context, l10n.autoLockToast(delayKey(delay)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final state = ref.watch(securityStateProvider).value;
    final device = ref.watch(deviceSecurityProvider).value;
    final kind = device?.biometric;
    final pinOn = state?.pinEnabled ?? false;

    Widget overline(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
      child: Text(text.toUpperCase(), style: t.overline),
    );
    Widget card(List<Widget> rows) => PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: rows),
    );
    Widget info(PdgUiIcon icon, String title, String body) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: PdgIcon(icon, size: 20, color: c.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.text(PdgTextSize.s15, weight: 500)),
              const SizedBox(height: 3),
              Text(
                body,
                style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
              ),
            ],
          ),
        ),
      ],
    );

    final bioLabel = kind == null
        ? l10n.bioName(
            defaultTargetPlatform == TargetPlatform.iOS
                ? 'face'
                : 'fingerprint',
          )
        : l10n.bioName(bioKey(kind));
    final bioSub = kind == null
        ? l10n.securityBioUnavailable
        : !pinOn
        ? l10n.securityBioNeedsPin
        : l10n.securityBioSub;

    final items = <Widget>[
      SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.detailBack,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
      Semantics(
        header: true,
        child: Text(l10n.securityTitle, style: t.titleLarge),
      ),
      if (state != null && !pinOn)
        PdgCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.chipBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: PdgIcon(PdgUiIcon.lock, size: 24, color: c.chipFg),
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(l10n.securityPromoTitle, style: t.titleMedium),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.securityPromoBody,
                style: t.text(PdgTextSize.s14, height: 1.5, color: c.text3),
              ),
              const SizedBox(height: 16),
              PdgButton(
                label: l10n.securityPromoAction,
                height: 48,
                onPressed: () => _enablePin(context, ref),
              ),
            ],
          ),
        ),
      overline(l10n.securityLockSection),
      card([
        PdgSettingsRow.toggle(
          label: l10n.securityPin,
          subtitle: pinOn
              ? l10n.securityPinOn(state!.pinLength!.digits)
              : l10n.securityPinOff,
          value: pinOn,
          onChanged: state == null
              ? null
              : (on) => on
                    ? _enablePin(context, ref)
                    : _disablePin(context, state, kind),
        ),
        if (pinOn)
          PdgSettingsRow(
            label: l10n.securityChangePin,
            onPressed: () => _changePin(context),
          ),
        PdgSettingsRow.toggle(
          label: bioLabel,
          subtitle: bioSub,
          value: pinOn && (state?.biometricEnabled ?? false) && kind != null,
          onChanged: !pinOn || kind == null
              ? null
              : (on) => _toggleBiometric(context, ref, kind, enable: on),
        ),
        PdgSettingsRow(
          label: l10n.securityAutoLock,
          subtitle: l10n.securityAutoLockSub,
          value: pinOn
              ? l10n.autoLockLabel(delayKey(state!.autoLock))
              : l10n.securityAutoLockNone,
          divider: false,
          onPressed: pinOn
              ? () => _chooseAutoLock(context, ref, state!.autoLock)
              : null,
        ),
      ]),
      if (pinOn)
        card([
          PdgSettingsRow(
            label: l10n.securityLockNow,
            trailingIcon: PdgUiIcon.lock,
            divider: false,
            onPressed: () => ref.read(lockControllerProvider.notifier).lock(),
          ),
        ]),
      overline(l10n.securityDataSection),
      PdgCard(
        child: Column(
          children: [
            info(
              PdgUiIcon.smartphone,
              l10n.securityStoredTitle,
              l10n.securityStoredBody,
            ),
            const SizedBox(height: 16),
            info(
              PdgUiIcon.info,
              l10n.securityProtectsTitle,
              l10n.securityProtectsBody,
            ),
          ],
        ),
      ),
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            context.pdgGutter,
            insets.top + 10,
            context.pdgGutter,
            insets.bottom + 40,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => items[i],
        ),
      ),
    );
  }
}

/// Verrouillage automatique (E22) : texte, cinq délais ; choisir ferme la
/// feuille et renvoie le délai.
class _AutoLockSheet extends StatelessWidget {
  const _AutoLockSheet({required this.selected});

  final AutoLockDelay selected;

  @override
  Widget build(BuildContext context) {
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return PdgSheet(
      title: l10n.autoLockTitle,
      gap: 12,
      children: [
        Text(l10n.autoLockBody, style: t.subtle),
        PdgRadioList<AutoLockDelay>(
          semanticLabel: l10n.autoLockTitle,
          selected: selected,
          onChanged: (delay) => Navigator.of(context).pop(delay),
          options: [
            for (final delay in AutoLockDelay.values)
              PdgRadioOption(
                value: delay,
                label: l10n.autoLockLabel(delayKey(delay)),
                subtitle: switch (delay) {
                  AutoLockDelay.immediate => l10n.autoLockImmediateSub,
                  AutoLockDelay.never => l10n.autoLockNeverSub,
                  _ => null,
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Confirmation de désactivation du code (E23) : `true` pour continuer.
class _DisablePinSheet extends StatelessWidget {
  const _DisablePinSheet({required this.biometric});

  /// Biométrie activée, désactivée avec le code.
  final BiometricKind? biometric;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final bio = biometric;
    return PdgSheet(
      semanticLabel: l10n.disablePinTitle,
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
            child: PdgIcon(PdgUiIcon.unlock, size: 22, color: c.text2),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            l10n.disablePinTitle,
            style: t.display(PdgDisplaySize.s20, weight: 600),
          ),
        ),
        Text(
          bio == null
              ? l10n.disablePinBody
              : l10n.disablePinBodyBio(bioKey(bio)),
          style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                variant: PdgButtonVariant.secondary,
                label: l10n.disablePinContinue,
                onPressed: () => navigator.pop(true),
              ),
              const SizedBox(height: 4),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.disablePinKeep,
                onPressed: () => navigator.pop(false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
