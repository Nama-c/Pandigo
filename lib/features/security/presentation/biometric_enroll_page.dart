import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/security_providers.dart';
import 'biometric_badge.dart';
import 'lock_controller.dart';
import 'security_labels.dart';

/// Activation de la biométrie (E21). Après la création du code
/// ([afterSetup]), l'en-tête « ✓ Code d'accès activé ». « Activer … »
/// demande la biométrie au système, l'active et renvoie `true` ; « Plus
/// tard » renvoie `false`.
class BiometricEnrollPage extends ConsumerStatefulWidget {
  const BiometricEnrollPage({required this.afterSetup, super.key});

  final bool afterSetup;

  @override
  ConsumerState<BiometricEnrollPage> createState() =>
      _BiometricEnrollPageState();
}

class _BiometricEnrollPageState extends ConsumerState<BiometricEnrollPage> {
  BioBadgeState _state = BioBadgeState.idle;

  Future<void> _enable() async {
    if (_state != BioBadgeState.idle) return;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _state = BioBadgeState.checking);
    final ok = await ref
        .read(lockControllerProvider.notifier)
        .external(
          () => ref
              .read(deviceAuthProvider)
              .authenticateBiometric(l10n.bioPromptEnable),
        );
    if (!mounted) return;
    if (!ok) {
      setState(() => _state = BioBadgeState.idle);
      return;
    }
    await ref
        .read(securityRepositoryProvider)
        .setBiometricEnabled(enabled: true);
    if (!mounted) return;
    setState(() => _state = BioBadgeState.done);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final kind = ref.watch(deviceSecurityProvider).value?.biometric;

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: widget.afterSetup
                  ? Row(
                      children: [
                        PdgIcon(
                          PdgUiIcon.check,
                          size: 15,
                          color: c.income,
                          strokeWidth: 2.6,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.bioPinEnabled,
                          style: t.text(
                            PdgTextSize.s13,
                            weight: 600,
                            color: c.income,
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 64),
                    if (kind != null)
                      BiometricBadge(kind: kind, state: _state, size: 132),
                    const SizedBox(height: 40),
                    if (kind != null)
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.bioAskTitle(bioKey(kind)),
                          textAlign: TextAlign.center,
                          style: t
                              .display(PdgDisplaySize.s26, weight: 600)
                              .copyWith(height: 32 / 26),
                        ),
                      ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        l10n.bioAskBody,
                        textAlign: TextAlign.center,
                        style: t.text(
                          PdgTextSize.s15,
                          height: 1.5,
                          color: c.text3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (kind != null)
              PdgButton(
                label: l10n.bioEnable(bioKey(kind)),
                loading: _state == BioBadgeState.checking,
                onPressed: _state == BioBadgeState.done ? null : _enable,
              ),
            const SizedBox(height: 6),
            PdgButton(
              variant: PdgButtonVariant.text,
              label: l10n.bioLater,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
