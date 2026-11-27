import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/platform/platform_channel.dart';
import '../domain/voice_session.dart';

/// Reconnaissance par `speech_to_text`, sur l'appareil seulement (ADR-0011,
/// D-52) : l'écoute n'est lancée que si le canal natif a confirmé la
/// reconnaissance locale du français, car sur Android le paquet se replie
/// sinon sur le moteur ordinaire, qui peut passer par le réseau. Aucun
/// fichier audio n'est créé, la transcription n'est pas conservée.
///
/// Écoute de 30 s au plus (handoff §15.6). Le silence final de 0,9 s du
/// handoff n'est pas repris : le délai du paquet compte dès le démarrage
/// (essai sur Galaxy S25) ; Android détecte seul la fin de la phrase, iOS
/// s'arrête après 3 s sans nouveau mot.
final class DeviceSpeechRecognizer implements SpeechRecognizer {
  DeviceSpeechRecognizer([SpeechToText? speech])
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool? _local;
  String? _locale;
  void Function()? _onDone;
  bool _doneSent = false;

  @override
  Future<bool> available() async =>
      _local ??= await PandigoPlatform.onDeviceSpeech();

  @override
  Future<SpeechStart> start({
    required void Function(String text) onText,
    required void Function(double level) onLevel,
    required void Function() onDone,
  }) async {
    _onDone = onDone;
    _doneSent = false;
    final bool ready;
    try {
      ready = await _speech.initialize(
        onStatus: _status,
        onError: _error,
        debugLogging: kDebugMode,
        finalTimeout: const Duration(seconds: 2),
      );
    } on Object {
      return SpeechStart.unavailable;
    }
    if (!ready) {
      return await _speech.hasPermission
          ? SpeechStart.unavailable
          : SpeechStart.permissionDenied;
    }
    // Vérifié une seule fois : sur Android, chaque vérification crée puis
    // détruit un reconnaisseur local, ce qui coupe celui du paquet
    // (`error_server_disconnected`). Après l'accord du micro seulement si la
    // première vérification a échoué (la liste des langues peut l'exiger).
    if (_local != true) _local = await PandigoPlatform.onDeviceSpeech();
    if (_local != true) return SpeechStart.unavailable;
    _locale ??= await _frenchLocale();
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult r) => onText(r.recognizedWords),
        onSoundLevelChange: (level) => onLevel(_normalize(level)),
        listenOptions: SpeechListenOptions(
          onDevice: true,
          partialResults: true,
          listenMode: ListenMode.dictation,
          localeId: _locale,
          // Android détecte seul la fin de la phrase ; un délai de silence
          // y compterait dès le démarrage et couperait l'écoute avant qu'on
          // parle. iOS n'a pas cette détection : 3 s sans nouveau mot.
          pauseFor: Platform.isIOS ? const Duration(seconds: 3) : null,
          listenFor: const Duration(seconds: 30),
          cancelOnError: true,
        ),
      );
    } on Object {
      return SpeechStart.unavailable;
    }
    return SpeechStart.started;
  }

  Future<String> _frenchLocale() async {
    final locales = await _speech.locales();
    for (final preferred in ['fr_FR', 'fr-FR']) {
      if (locales.any((l) => l.localeId == preferred)) return preferred;
    }
    return locales
            .where((l) => l.localeId.toLowerCase().startsWith('fr'))
            .map((l) => l.localeId)
            .firstOrNull ??
        (Platform.isIOS ? 'fr-FR' : 'fr_FR');
  }

  /// Android donne des décibels d'environ −2 à 10, iOS d'environ −50 à 0.
  double _normalize(double level) {
    final value = Platform.isIOS ? (level + 50) / 50 : (level + 2) / 12;
    return value.clamp(0.0, 1.0);
  }

  /// `done` arrive après le texte final (`notListening` peut le précéder).
  void _status(String status) {
    debugPrint('Pandigo voix : statut $status');
    if (status == SpeechToText.doneStatus) _done();
  }

  void _error(SpeechRecognitionError error) {
    debugPrint('Pandigo voix : erreur ${error.errorMsg} (${error.permanent})');
    _done();
  }

  void _done() {
    if (_doneSent) return;
    _doneSent = true;
    _onDone?.call();
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() async {
    _doneSent = true;
    await _speech.cancel();
  }
}
