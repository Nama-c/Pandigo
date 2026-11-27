import 'package:riverpod/riverpod.dart';

import 'voice_session.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019) ; remplacé dans les
/// tests.
final speechRecognizerProvider = Provider<SpeechRecognizer>(
  (ref) => throw UnimplementedError('speechRecognizerProvider non branché'),
);

/// « Dicter » n'apparaît que si la reconnaissance du français sur
/// l'appareil est confirmée (D-52).
final voiceAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(speechRecognizerProvider).available(),
);
