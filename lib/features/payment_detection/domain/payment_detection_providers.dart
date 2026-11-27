import 'package:riverpod/riverpod.dart';

import '../../../core/error/diagnostics_log.dart';
import '../../../core/error/diagnostics_providers.dart';
import '../../settings/domain/settings_providers.dart';
import 'payment_detection_repository.dart';
import 'payment_notification.dart';
import 'payment_suggestion.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019).
final paymentDetectionRepositoryProvider = Provider<PaymentDetectionRepository>(
  (ref) => throw UnimplementedError(
    'paymentDetectionRepositoryProvider non branché',
  ),
);

/// Branché sur le service Android au démarrage ; remplacé dans les tests.
final paymentNotificationSourceProvider = Provider<PaymentNotificationSource>(
  (ref) =>
      throw UnimplementedError('paymentNotificationSourceProvider non branché'),
);

/// La détection existe sur cet appareil (Android seulement, §3.20).
final paymentDetectionSupportedProvider = Provider<bool>(
  (ref) => ref.watch(paymentNotificationSourceProvider).supported,
);

/// Détection activée (E15, E24, carte du tableau de bord).
final paymentDetectionEnabledProvider = StreamProvider<bool>(
  (ref) => ref.watch(paymentDetectionRepositoryProvider).watchEnabled(),
);

/// Suggestions en attente, la plus récente d'abord ; aucune quand la
/// détection est désactivée.
final pendingSuggestionsProvider = StreamProvider<List<PaymentSuggestion>>((
  ref,
) {
  final enabled = ref.watch(paymentDetectionEnabledProvider).value ?? false;
  if (!enabled) return Stream.value(const []);
  return ref.watch(paymentDetectionRepositoryProvider).watchPending();
});

/// Relève les notifications mises de côté par le service et en tire les
/// suggestions (au démarrage et à chaque retour au premier plan). Une
/// détection désactivée, ou dont l'accès a été retiré dans le système, ne
/// relève rien et vide la file.
final paymentDetectionSyncProvider = Provider<PaymentDetectionSync>(
  PaymentDetectionSync.new,
);

final class PaymentDetectionSync {
  PaymentDetectionSync(this._ref);

  final Ref _ref;
  Future<int>? _running;

  Future<int> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<int> _run() async {
    final source = _ref.read(paymentNotificationSourceProvider);
    if (!source.supported) return 0;
    final repository = _ref.read(paymentDetectionRepositoryProvider);
    try {
      final enabled = await repository.watchEnabled().first;
      if (!enabled) {
        await source.drain();
        return 0;
      }
      if (!await source.hasAccess()) {
        // Accès retiré dans les réglages du système : la détection s'arrête.
        await repository.setEnabled(enabled: false);
        await source.setListening(listening: false);
        return 0;
      }
      final notifications = await source.drain();
      if (notifications.isEmpty) return 0;
      final currency = await _ref
          .read(settingsRepositoryProvider)
          .watchMainCurrency()
          .first;
      final payments = [
        for (final n in notifications)
          ?detectPayment(n, mainCurrency: currency),
      ];
      return await repository.addDetected(payments);
    } on Object catch (error, stack) {
      // Le texte des notifications n'est jamais journalisé (§3.20).
      _ref
          .read(diagnosticsLogProvider)
          .record(
            DiagnosticEvent(
              'payment_detection.sync_failed',
              level: DiagnosticSeverity.warning,
              error: error,
              stackTrace: stack,
            ),
          );
      return 0;
    }
  }
}
