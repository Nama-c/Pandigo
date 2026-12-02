import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/voice_parser.dart';
import '../domain/voice_providers.dart';
import '../domain/voice_session.dart';

/// Délais de E10 (handoff §15.6, proposition) : « Enregistrement terminé »
/// 0,45 s, analyse affichée au moins 600 ms.
const voiceFinishedPause = Duration(milliseconds: 450);
const voiceMinAnalysis = Duration(milliseconds: 600);

/// Saisie vocale (E10) : applique la machine d'états pure
/// (`voice_session.dart`) et pilote le micro et les délais.
final voiceControllerProvider =
    NotifierProvider.autoDispose<VoiceController, VoiceState>(
      VoiceController.new,
    );

class VoiceController extends Notifier<VoiceState> {
  /// Niveau sonore (0 à 1) pour l'onde, hors de l'état pour ne pas
  /// reconstruire tout l'écran.
  final level = ValueNotifier<double>(0);

  Timer? _ticker;
  Timer? _stopFallback;
  final _watch = Stopwatch();
  String _text = '';
  int _session = 0;

  /// Le micro a-t-il été ouvert au moins une fois (toast d'annulation) ?
  bool get hadContent => state is VoiceReview || state is VoiceClarify;

  @override
  VoiceState build() {
    // Lu ici : `ref` n'est plus utilisable pendant la libération.
    final recognizer = ref.read(speechRecognizerProvider);
    ref.onDispose(() {
      _ticker?.cancel();
      _stopFallback?.cancel();
      level.dispose();
      unawaited(recognizer.cancel());
    });
    return const VoiceReady();
  }

  Future<({List<Category> categories, Currency currency, CivilDate today})>
  _context() async => (
    // Lu dans le dépôt : un fournisseur que personne n'écoute est en pause.
    categories: [
      ...await ref
          .read(categoryRepositoryProvider)
          .watchActive(FlowType.expense)
          .first,
      ...await ref
          .read(categoryRepositoryProvider)
          .watchActive(FlowType.income)
          .first,
    ],
    currency: await ref
        .read(settingsRepositoryProvider)
        .watchMainCurrency()
        .first,
    today: CivilDate.today(ref.read(clockProvider)),
  );

  /// Ouverture de E10 : l'écran d'exemples les [voiceIntroViews] premières
  /// fois, puis l'écoute directement (D-69).
  Future<void> open() async {
    final settings = ref.read(settingsRepositoryProvider);
    final seen = await settings.readVoiceIntroViews();
    if (!ref.mounted) return;
    if (showVoiceIntro(seen)) {
      await settings.setVoiceIntroViews(seen + 1);
      return;
    }
    await listen();
  }

  /// Lance l'écoute ; [clarifying] : réponse à « Combien… ? ».
  Future<void> listen({VoiceParse? clarifying}) async {
    final session = ++_session;
    _text = '';
    level.value = 0;
    final recognizer = ref.read(speechRecognizerProvider);
    // La première écoute peut ouvrir la demande d'accès au micro : un écran
    // du système, qui ne verrouille pas Pandigo.
    final started = await ref
        .read(systemScreenGuardProvider)
        .run(
          () => recognizer.start(
            onText: (text) {
              if (session != _session) return;
              _text = text;
              final current = state;
              if (current is VoiceListening) {
                state = VoiceListening(
                  text: text,
                  elapsed: _watch.elapsed,
                  clarifying: current.clarifying,
                );
              }
            },
            onLevel: (value) {
              if (session == _session) level.value = value;
            },
            onDone: () {
              if (session == _session) unawaited(_finish(clarifying));
            },
          ),
        );
    if (!ref.mounted || session != _session) return;
    switch (started) {
      case SpeechStart.permissionDenied:
        state = const VoicePermissionDenied();
        return;
      case SpeechStart.unavailable:
        state = const VoiceError(VoiceErrorKind.unavailable);
        return;
      case SpeechStart.started:
        break;
    }
    _watch
      ..reset()
      ..start();
    state = VoiceListening(
      text: '',
      elapsed: Duration.zero,
      clarifying: clarifying,
    );
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = state;
      if (current is VoiceListening) {
        state = VoiceListening(
          text: current.text,
          elapsed: _watch.elapsed,
          clarifying: current.clarifying,
        );
      }
    });
  }

  /// « Touchez pour terminer » : le texte obtenu est analysé.
  Future<void> stop() async {
    final current = state;
    if (current is! VoiceListening) return;
    await ref.read(speechRecognizerProvider).stop();
    // Sans signal de fin du système, on termine quand même.
    _stopFallback?.cancel();
    _stopFallback = Timer(const Duration(seconds: 2), () {
      if (state is VoiceListening) unawaited(_finish(current.clarifying));
    });
  }

  Future<void> _finish(VoiceParse? clarifying) async {
    final current = state;
    if (current is! VoiceListening) return;
    final session = _session;
    _ticker?.cancel();
    _stopFallback?.cancel();
    _watch.stop();
    level.value = 0;
    state = VoiceFinished(text: _text, clarifying: clarifying);
    await Future<void>.delayed(voiceFinishedPause);
    if (!ref.mounted || session != _session) return;
    final context = await _context();
    if (!ref.mounted || session != _session) return;
    final next = afterListening(
      _text,
      clarifying: clarifying,
      categories: context.categories,
      currency: context.currency,
      today: context.today,
    );
    state = next;
    if (next is VoiceAnalyzing) {
      await Future<void>.delayed(voiceMinAnalysis);
      if (!ref.mounted || session != _session) return;
      state = afterAnalysis(next.parse, categories: context.categories);
    }
  }

  /// Abandon : l'écoute s'arrête, rien n'est gardé.
  Future<void> cancel() async {
    _session++;
    _ticker?.cancel();
    _stopFallback?.cancel();
    await ref.read(speechRecognizerProvider).cancel();
  }

  /// Corrections de l'écran de vérification.
  void edit(VoiceDraft Function(VoiceDraft draft) change) {
    final current = state;
    if (current is VoiceReview) {
      state = VoiceReview(current.parse, change(current.draft));
    }
  }

  /// Retour à « Prêt » (micro de la vérification).
  Future<void> restart() async {
    await cancel();
    state = const VoiceReady();
  }
}
