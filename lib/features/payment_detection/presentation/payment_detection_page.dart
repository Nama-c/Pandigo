import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/payment_detection_providers.dart';

/// Détection des paiements (E24, Android uniquement, §3.20). « Autoriser
/// l'accès aux notifications » ouvre le réglage du système ; au retour, la
/// détection est activée si l'accès a été accordé. Une fois activée :
/// « Désactiver la détection ». Renvoie le toast à afficher à l'origine.
///
/// [systemScreen] entoure l'ouverture du réglage du système pour qu'il ne
/// verrouille pas Pandigo au retour (§3.17).
class PaymentDetectionPage extends ConsumerStatefulWidget {
  const PaymentDetectionPage({required this.systemScreen, super.key});

  final Future<bool> Function(Future<bool> Function() body) systemScreen;

  @override
  ConsumerState<PaymentDetectionPage> createState() =>
      _PaymentDetectionPageState();
}

class _PaymentDetectionPageState extends ConsumerState<PaymentDetectionPage> {
  bool _busy = false;
  bool _denied = false;

  Future<void> _enable() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final source = ref.read(paymentNotificationSourceProvider);
    setState(() => _busy = true);
    final granted =
        await source.hasAccess() ||
        await widget.systemScreen(source.requestAccess);
    if (!mounted) return;
    if (!granted) {
      setState(() {
        _busy = false;
        _denied = true;
      });
      return;
    }
    await ref
        .read(paymentDetectionRepositoryProvider)
        .setEnabled(enabled: true);
    await source.setListening(listening: true);
    if (!mounted) return;
    navigator.pop<PdgToastMessage>((
      text: l10n.detectionEnabledToast,
      tone: PdgToastTone.ok,
    ));
  }

  Future<void> _disable() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    await ref
        .read(paymentDetectionRepositoryProvider)
        .setEnabled(enabled: false);
    await ref
        .read(paymentNotificationSourceProvider)
        .setListening(listening: false);
    if (!mounted) return;
    navigator.pop<PdgToastMessage>((
      text: l10n.detectionDisabledToast,
      tone: PdgToastTone.neutral,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final enabled = ref.watch(paymentDetectionEnabledProvider).value;

    Widget promise(PdgUiIcon icon, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PdgIcon(icon, size: 20, color: c.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: t.text(PdgTextSize.s14, height: 1.45, color: c.text2),
          ),
        ),
      ],
    );

    return ColoredBox(
      color: c.bg,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.pdgGutter,
          insets.top + 10,
          context.pdgGutter,
          insets.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PdgIconButton(
                  icon: PdgUiIcon.chevronLeft,
                  strokeWidth: 2.2,
                  semanticLabel: l10n.detectionBack,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l10n.detectionBadge,
                    style: t.text(PdgTextSize.s12, weight: 600, color: c.text2),
                  ),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 20, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ExcludeSemantics(child: _Illustration()),
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.detectionTitle,
                        style: t
                            .display(PdgDisplaySize.s26, weight: 700)
                            .copyWith(letterSpacing: -0.52, height: 1.2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.detectionBody,
                      style: t.text(
                        PdgTextSize.s15,
                        height: 1.5,
                        color: c.text3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    promise(PdgUiIcon.check, l10n.detectionPromiseConfirm),
                    const SizedBox(height: 14),
                    promise(PdgUiIcon.lock, l10n.detectionPromiseLocal),
                    const SizedBox(height: 14),
                    promise(PdgUiIcon.rotateCcw, l10n.detectionPromiseOff),
                    if (_denied) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.detectionDeniedToast,
                        style: t.text(PdgTextSize.s13, color: c.statusWarn),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (enabled == true)
              PdgButton(
                variant: PdgButtonVariant.secondary,
                label: l10n.detectionDisable,
                loading: _busy,
                onPressed: _disable,
              )
            else ...[
              PdgButton(
                label: l10n.detectionAllow,
                loading: _busy,
                onPressed: enabled == null ? null : _enable,
              ),
              const SizedBox(height: 6),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.detectionLater,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Notification générique, sans marque (§2, E24) : une notification
/// estompée, la notification de paiement avec le montant surligné, la
/// pastille « Dépense proposée · à confirmer ».
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);

    Widget bar(double widthFactor) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: c.track,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );

    Widget appIcon({Widget? child}) => Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.track,
        borderRadius: BorderRadius.circular(9),
      ),
      child: child,
    );

    // 172 dp dans le prototype ; plus haut si le texte grandit.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 172),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Opacity(
            opacity: 0.45,
            child: Transform.scale(
              scale: 0.94,
              child: PdgCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    appIcon(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          bar(0.6),
                          const SizedBox(height: 6),
                          bar(0.85),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          PdgCard(
            border: Border.all(color: c.line2),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                appIcon(
                  child: PdgIcon(
                    PdgUiIcon.smartphoneBlank,
                    size: 16,
                    color: c.text3,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.detectionDemoApp,
                        style: t.text(PdgTextSize.s12, color: c.text3),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          style: t.text(PdgTextSize.s14),
                          children: [
                            TextSpan(text: l10n.detectionDemoBefore),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: c.chipBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  l10n.detectionDemoAmount,
                                  style: t.text(
                                    PdgTextSize.s14,
                                    weight: 600,
                                    color: c.chipFg,
                                  ),
                                ),
                              ),
                            ),
                            TextSpan(text: l10n.detectionDemoAfter),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.spark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.detectionDemoChip,
                style: t.text(PdgTextSize.s13, weight: 600, color: c.onSpark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
