import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import 'payment_notification.dart';
import 'payment_suggestion.dart';

/// Suggestions de paiement et réglage de la détection, propres à l'appareil :
/// ni l'un ni l'autre n'entre dans la sauvegarde (DATA_MODEL.md §8).
abstract interface class PaymentDetectionRepository {
  /// Suggestions en attente, la plus récente d'abord.
  Stream<List<PaymentSuggestion>> watchPending();

  /// Enregistre les paiements détectés ; une notification déjà vue ne crée
  /// pas de seconde suggestion (D-59). Renvoie le nombre de suggestions
  /// créées.
  Future<int> addDetected(List<DetectedPayment> payments);

  /// « Ignorer » (§3.20).
  Future<void> ignore(String id);

  /// La suggestion a donné la transaction [transactionId].
  Future<void> accept(String id, String transactionId);

  /// Détection activée par l'utilisateur (E24), désactivée par défaut.
  Stream<bool> watchEnabled();
  Future<void> setEnabled({required bool enabled});
}

/// Le système qui lit les notifications (Android, `NotificationListenerService`).
abstract interface class PaymentNotificationSource {
  /// La détection existe sur cet appareil (Android seulement, §3.20).
  bool get supported;

  /// L'accès aux notifications est accordé à Pandigo.
  Future<bool> hasAccess();

  /// Ouvre le réglage d'accès aux notifications du système ; revient quand
  /// l'utilisateur le quitte, avec l'accès obtenu.
  Future<bool> requestAccess();

  /// Lit les notifications reçues ou ignorées par le service.
  Future<void> setListening({required bool listening});

  /// Notifications de paiement mises de côté depuis la dernière lecture ;
  /// la file du système est vidée.
  Future<List<PaymentNotification>> drain();
}

/// Doublon possible (D-59) : une transaction réalisée active de même
/// montant et même devise le même jour. Rien n'est bloqué : la carte le
/// signale.
bool isPossibleDuplicate(
  PaymentSuggestion suggestion,
  Iterable<Transaction> sameDay,
) => sameDay.any(
  (t) =>
      t.type == FlowType.expense &&
      t.amount == suggestion.amount &&
      t.occurredOn.year == suggestion.detectedAt.year &&
      t.occurredOn.month == suggestion.detectedAt.month &&
      t.occurredOn.day == suggestion.detectedAt.day,
);
