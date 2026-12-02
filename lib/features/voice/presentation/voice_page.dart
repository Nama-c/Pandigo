import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/platform_channel.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction_prefill.dart';
import '../domain/voice_parser.dart';
import '../domain/voice_session.dart';
import 'voice_controller.dart';
import 'voice_display.dart';
import 'voice_review.dart';
import 'voice_widgets.dart';

/// Issue de la saisie vocale, pour le flux qui l'a ouverte.
sealed class VoiceResult {
  const VoiceResult();
}

/// Transaction confirmée et enregistrée : le toast à afficher.
final class VoiceSaved extends VoiceResult {
  const VoiceSaved(this.message);
  final PdgToastMessage message;
}

/// « Modifier », « Saisir » ou « Saisir à la main » : le formulaire E09,
/// prérempli ou vide.
final class VoiceToForm extends VoiceResult {
  const VoiceToForm(this.prefill);
  final TransactionPrefill? prefill;
}

/// Fermée après une vérification ou une précision : « Saisie vocale annulée ·
/// rien n'a été enregistré ».
final class VoiceCancelled extends VoiceResult {
  const VoiceCancelled();
}

/// Saisie vocale (E10, §4) : prêt, écoute, terminé, analyse, précision,
/// erreur, micro refusé (D-53), vérification. Rien n'est enregistré sans
/// confirmation explicite.
class VoicePage extends ConsumerStatefulWidget {
  const VoicePage({required this.pickCategory, super.key});

  final VoicePickCategory pickCategory;

  @override
  ConsumerState<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends ConsumerState<VoicePage> {
  VoiceController get _controller => ref.read(voiceControllerProvider.notifier);

  /// Choix entre l'écran d'exemples et l'écoute directe (D-69) : rien n'est
  /// montré d'ici là, pour ne pas faire clignoter les exemples.
  bool _opening = true;

  @override
  void initState() {
    super.initState();
    // En cas d'échec de lecture, l'écran d'exemples reste le repli.
    _controller.open().catchError((Object _) {}).whenComplete(() {
      if (mounted) setState(() => _opening = false);
    });
  }

  Future<void> _close() async {
    final hadContent = _controller.hadContent;
    await _controller.cancel();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pop<VoiceResult>(hadContent ? const VoiceCancelled() : null);
  }

  Future<void> _toForm(TransactionPrefill? prefill) async {
    await _controller.cancel();
    if (!mounted) return;
    Navigator.of(context).pop<VoiceResult>(VoiceToForm(prefill));
  }

  TransactionPrefill _prefillFrom(VoiceParse parse) => TransactionPrefill(
    type: parse.type,
    date: parse.date,
    amount: parse.amount,
    categoryId: parse.categoryId,
    description: parse.description,
    fromVoice: true,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final state = ref.watch(voiceControllerProvider);
    final level = _controller.level;

    if (state is VoiceReview) {
      return VoiceReviewView(
        review: state,
        onClose: _close,
        onRestart: _controller.restart,
        onEdit: (draft) => _toForm(
          TransactionPrefill(
            type: draft.type,
            date: draft.date,
            amount: draft.amount,
            categoryId: draft.categoryId,
            description: draft.description,
            fromVoice: true,
          ),
        ),
        onChange: _controller.edit,
        pickCategory: widget.pickCategory,
        onSaved: (message) {
          if (mounted) {
            Navigator.of(context).pop<VoiceResult>(VoiceSaved(message));
          }
        },
      );
    }

    final recording = state is VoiceListening;
    String elapsed(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

    final topBar = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.close,
            iconSize: 18,
            strokeWidth: 2.2,
            semanticLabel: l10n.voiceCancelA11y,
            onPressed: _close,
          ),
          Expanded(
            child: Center(
              child: state is VoiceListening
                  ? _ListeningBadge(
                      text: l10n.voiceListeningBadge(elapsed(state.elapsed)),
                    )
                  : Semantics(
                      header: true,
                      child: Text(
                        state is VoicePermissionDenied
                            ? l10n.voicePermTitle
                            : l10n.voiceTitle,
                        style: t.text(PdgTextSize.s15, weight: 600),
                      ),
                    ),
            ),
          ),
          PdgIconButton(
            icon: PdgUiIcon.keyboard,
            semanticLabel: l10n.voiceToManualA11y,
            iconColor: c.text2,
            onPressed: () => _toForm(null),
          ),
        ],
      ),
    );

    final Widget body;
    final Widget bottom;
    switch (state) {
      case VoiceError(:final kind, :final text):
        body = _ErrorBody(kind: kind, text: text);
        bottom = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (kind != VoiceErrorKind.unavailable) ...[
              PdgButton(
                icon: PdgUiIcon.mic,
                label: l10n.voiceRetry,
                onPressed: _controller.listen,
              ),
              const SizedBox(height: 10),
            ],
            PdgButton(
              variant: PdgButtonVariant.secondary,
              label: l10n.voiceManual,
              onPressed: () => _toForm(null),
            ),
          ],
        );
      case VoicePermissionDenied():
        body = _Notice(
          title: l10n.voicePermTitle,
          body: l10n.voicePermBody,
          icon: PdgUiIcon.mic,
        );
        bottom = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PdgButton(
              label: l10n.voiceOpenSettings,
              onPressed: () => ref
                  .read(systemScreenGuardProvider)
                  .run(PandigoPlatform.openAppSettings),
            ),
            const SizedBox(height: 10),
            PdgButton(
              variant: PdgButtonVariant.secondary,
              label: l10n.voiceManual,
              onPressed: () => _toForm(null),
            ),
          ],
        );
      case VoiceClarify(:final parse, :final answer, :final missedAmount):
        body = _ClarifyBody(parse: parse, answer: answer, missed: missedAmount);
        bottom = _Controls(
          level: level,
          recording: false,
          button: VoiceButton(
            kind: VoiceButtonKind.mic,
            semanticLabel: l10n.voiceAnswerA11y,
            onPressed: () => _controller.listen(clarifying: parse),
          ),
          caption: '',
          onCancel: _close,
          trailing: l10n.voiceClarifyType,
          onTrailing: () => _toForm(_prefillFrom(parse)),
        );
      default:
        final clarifying = switch (state) {
          VoiceListening(:final clarifying) => clarifying,
          VoiceFinished(:final clarifying) => clarifying,
          _ => null,
        };
        body = clarifying != null
            ? _ClarifyBody(
                parse: clarifying,
                answer: switch (state) {
                  VoiceListening(:final text) => text,
                  VoiceFinished(:final text) => text,
                  _ => '',
                },
                missed: false,
                listening: recording,
              )
            : _opening && state is VoiceReady
            ? const SizedBox.shrink()
            : _ListenBody(state: state, onExample: _controller.listen);
        bottom = _Controls(
          level: level,
          recording: recording,
          button: switch (state) {
            VoiceReady() when _opening => VoiceButton(
              kind: VoiceButtonKind.busy,
              semanticLabel: l10n.voiceStartA11y,
            ),
            VoiceReady() => VoiceButton(
              kind: VoiceButtonKind.mic,
              semanticLabel: l10n.voiceStartA11y,
              onPressed: _controller.listen,
            ),
            VoiceListening() => VoiceButton(
              kind: VoiceButtonKind.stop,
              semanticLabel: l10n.voiceStopA11y,
              onPressed: _controller.stop,
            ),
            _ => VoiceButton(
              kind: VoiceButtonKind.busy,
              semanticLabel: l10n.voiceAnalyzing,
            ),
          },
          caption: switch (state) {
            VoiceReady() when _opening => '',
            VoiceReady() => l10n.voiceTapToSpeak,
            VoiceListening() => l10n.voiceTapToStop,
            _ => '',
          },
          onCancel: _close,
        );
    }

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.pdgGutter,
            insets.top + 10,
            context.pdgGutter,
            insets.bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              topBar,
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.5,
                    ),
                    child: Center(child: body),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              bottom,
            ],
          ),
        ),
      ),
    );
  }
}

/// « ● Écoute · 0:03 » : point corail clignotant, minuteur.
class _ListeningBadge extends StatefulWidget {
  const _ListeningBadge({required this.text});

  final String text;

  @override
  State<_ListeningBadge> createState() => _ListeningBadgeState();
}

class _ListeningBadgeState extends State<_ListeningBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      liveRegion: true,
      label: widget.text,
      excludeSemantics: true,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _blink,
              builder: (context, _) => Opacity(
                opacity: _blink.value < 0.5 ? 1 : 0.25,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.statusOver,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              widget.text,
              style: t.text(PdgTextSize.s13, weight: 600, tabular: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prêt, écoute, terminé et analyse.
class _ListenBody extends StatelessWidget {
  const _ListenBody({required this.state, required this.onExample});

  final VoiceState state;
  final VoidCallback onExample;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final large = t
        .text(PdgTextSize.s26, weight: 500, height: 1.35)
        .copyWith(letterSpacing: -0.26);
    final children = <Widget>[];
    switch (state) {
      case VoiceReady():
        children.addAll([
          Text(l10n.voicePrompt, style: large.copyWith(color: c.text3)),
          const SizedBox(height: 28),
          Text(l10n.voiceExamples.toUpperCase(), style: t.overline),
          const SizedBox(height: 4),
          for (final example in [
            l10n.voiceExample1,
            l10n.voiceExample2,
            l10n.voiceExample3,
            l10n.voiceExample4,
          ])
            PdgPressable(
              onPressed: onExample,
              semanticLabel: l10n.voiceExampleQuoted(example),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: PdgSize.touchMin),
                child: Row(
                  children: [
                    PdgIcon(
                      PdgUiIcon.chevronRight,
                      size: 14,
                      color: c.accent,
                      strokeWidth: 2.4,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.voiceExampleQuoted(example),
                        style: t.text(
                          PdgTextSize.s15,
                          height: 1.4,
                          color: c.text2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ]);
      case VoiceListening(:final text):
        children.add(
          text.isEmpty
              ? Text(
                  l10n.voiceListeningEmpty,
                  style: large.copyWith(color: c.text4),
                )
              : VoiceTranscript(text: text, provisionalLast: true),
        );
      case VoiceFinished(:final text):
        children.addAll([
          VoiceTranscript(text: text),
          const SizedBox(height: 20),
          Text(l10n.voiceFinished, style: t.subtle),
        ]);
      case VoiceAnalyzing(:final parse):
        children.addAll([
          VoiceTranscript(text: parse.text, spans: parse.spans),
          const SizedBox(height: 20),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                const PdgSpinner(size: 16),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.voiceAnalyzing,
                    style: t.text(PdgTextSize.s14, color: c.text3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const ExcludeSemantics(
            child: Row(
              children: [
                PdgSkeleton(width: 92, height: 30, radius: 10),
                SizedBox(width: 8),
                PdgSkeleton(width: 118, height: 30, radius: 10),
                SizedBox(width: 8),
                PdgSkeleton(width: 70, height: 30, radius: 10),
              ],
            ),
          ),
        ]);
      default:
        break;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

/// Précision : phrase d'origine en petit, contexte (catégorie,
/// description), question en grand, réponse entendue.
class _ClarifyBody extends ConsumerWidget {
  const _ClarifyBody({
    required this.parse,
    required this.answer,
    required this.missed,
    this.listening = false,
  });

  final VoiceParse parse;
  final String answer;
  final bool missed;
  final bool listening;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final category = ref
        .watch(voiceCategoriesProvider)
        .value
        ?.where((cat) => cat.id == parse.categoryId)
        .firstOrNull;
    Widget chip(Widget child) => Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(widthFactor: 1, child: child),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        VoiceTranscript(
          text: parse.text,
          spans: parse.spans,
          size: 16,
          color: c.text3,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (category != null)
              chip(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: voiceCategoryColor(c, category),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      voiceCategoryLabel(l10n, category),
                      style: t.text(PdgTextSize.s13, weight: 500),
                    ),
                  ],
                ),
              ),
            if (parse.description.isNotEmpty)
              chip(
                Text(
                  parse.description,
                  style: t.text(PdgTextSize.s13, weight: 500),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(
            parse.type == FlowType.income
                ? l10n.voiceClarifyIncome
                : l10n.voiceClarifyExpense,
            style: t
                .display(PdgDisplaySize.s30, weight: 600)
                .copyWith(letterSpacing: -0.6, height: 1.2),
          ),
        ),
        if (answer.isNotEmpty) ...[
          const SizedBox(height: 18),
          VoiceTranscript(text: answer, provisionalLast: listening),
        ],
        if (missed) ...[
          const SizedBox(height: 18),
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.voiceClarifyMissed,
              style: t.text(PdgTextSize.s14, color: c.statusOverText),
            ),
          ),
        ],
      ],
    );
  }
}

/// Erreur : ancienne transcription grisée et carte ambre.
class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.kind, required this.text});

  final VoiceErrorKind kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (kind) {
      VoiceErrorKind.nothingHeard => (
        l10n.voiceErrNothingTitle,
        l10n.voiceErrNothingBody,
      ),
      VoiceErrorKind.notTransaction => (
        l10n.voiceErrNotTxTitle,
        l10n.voiceErrNotTxBody,
      ),
      VoiceErrorKind.unavailable => (
        l10n.voiceErrUnavailableTitle,
        l10n.voiceErrUnavailableBody,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (text.isNotEmpty) ...[
          VoiceTranscript(text: text, size: 22, color: c.text4),
          const SizedBox(height: 16),
        ],
        _Notice(title: title, body: body, icon: PdgUiIcon.info, warning: true),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.title,
    required this.body,
    required this.icon,
    this.warning = false,
  });

  final String title;
  final String body;
  final PdgUiIcon icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: warning ? c.statusWarnBg : c.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: PdgIcon(
                icon,
                size: 20,
                color: warning ? c.statusWarn : c.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.text(PdgTextSize.s15, weight: 600)),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: t.text(
                      PdgTextSize.s14,
                      height: 1.45,
                      color: c.text2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bas de l'écran : onde, « Annuler » à gauche, bouton central, action
/// facultative à droite (« Saisir »), légende.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.level,
    required this.recording,
    required this.button,
    required this.caption,
    required this.onCancel,
    this.trailing,
    this.onTrailing,
  });

  final ValueNotifier<double> level;
  final bool recording;
  final Widget button;
  final String caption;
  final VoidCallback onCancel;
  final String? trailing;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    Widget textButton(
      String label,
      VoidCallback onPressed, {
      bool accent = false,
    }) => PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: SizedBox(
        height: PdgSize.touchMin,
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              style: t.text(
                PdgTextSize.s15,
                weight: accent ? 600 : 500,
                color: accent ? c.accent : c.text3,
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      children: [
        VoiceWave(active: recording, level: level),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: textButton(l10n.voiceCancel, onCancel),
              ),
            ),
            SizedBox(width: 84, child: Center(child: button)),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: trailing == null
                    ? const SizedBox.shrink()
                    : textButton(trailing!, onTrailing!, accent: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(height: 18, child: Text(caption, style: t.subtle)),
      ],
    );
  }
}
