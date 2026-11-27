import 'package:meta/meta.dart';

import '../../../core/money/money.dart';

/// État d'une suggestion (DATA_MODEL.md §2.7).
enum SuggestionStatus {
  pending,
  accepted,
  ignored;

  String get storageKey => name;

  static SuggestionStatus fromStorage(String key) =>
      values.firstWhere((s) => s.name == key);
}

/// Paiement repéré dans une notification, à confirmer (§3.20). Le texte de
/// la notification n'est jamais conservé (DATA_MODEL.md §2.7).
@immutable
final class PaymentSuggestion {
  const PaymentSuggestion({
    required this.id,
    required this.amount,
    required this.sourcePackage,
    required this.detectedAt,
    required this.status,
    this.transactionId,
  });

  final String id;

  /// Montant de la dépense proposée, toujours positif.
  final Money amount;

  /// Application d'origine (nom de paquet Android, D-58).
  final String sourcePackage;

  /// Heure locale de la notification.
  final DateTime detectedAt;
  final SuggestionStatus status;

  /// Transaction créée après confirmation.
  final String? transactionId;
}

/// Paiement extrait d'une notification, prêt à devenir une suggestion.
/// [key] identifie la notification : la même ne crée qu'une suggestion
/// (D-59).
typedef DetectedPayment = ({
  String key,
  Money amount,
  String sourcePackage,
  DateTime detectedAt,
});
