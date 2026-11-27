import 'notifications.dart';

/// Réglages des notifications et seuils de budget déjà signalés, dans la
/// table `settings` (réglages de l'appareil, hors sauvegarde).
abstract interface class NotificationsRepository {
  Stream<NotificationSettings> watch();
  Future<void> save(NotificationSettings settings);

  /// Seuils déjà signalés : clé (budget et période) → `warn` ou `over`.
  Future<Map<String, String>> sentBudgetAlerts();
  Future<void> markBudgetAlerts(Map<String, String> levels);
}

/// Les notifications du système (flutter_local_notifications), sans
/// texte propre : les écrans fournissent titres et textes.
abstract interface class LocalNotifier {
  /// L'autorisation est accordée (ou n'est pas nécessaire).
  Future<bool> permissionGranted();

  /// Demande l'autorisation au système ; `true` si elle est accordée.
  Future<bool> requestPermission();

  Future<void> show(
    int id, {
    required NoticeChannel channel,
    required String title,
    required String body,
  });

  /// Programme une notification à l'heure locale [at] (approximative).
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required NoticeChannel channel,
    required String title,
    required String body,
  });

  /// Programme une notification chaque jour à [hour] h.
  Future<void> scheduleDaily(
    int id,
    int hour, {
    required NoticeChannel channel,
    required String title,
    required String body,
  });

  Future<void> cancel(int id);
  Future<void> cancelAll();

  /// Le service Android de détection notifie lui-même un paiement repéré
  /// (l'application peut être fermée).
  Future<void> setDetectionNotices({
    required bool enabled,
    required String title,
    required String body,
  });
}

/// Canaux Android (catégories réglables dans le système).
enum NoticeChannel { budget, planned, reminder }
