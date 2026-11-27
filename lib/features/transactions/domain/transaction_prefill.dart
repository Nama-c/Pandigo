import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';

/// Formulaire E09 prérempli : par la saisie vocale (« Modifier »,
/// « Saisir », §4.4), par une suggestion de paiement détecté (« Vérifier et
/// ajouter », §3.20) ou vide depuis « Saisir à la main ».
@immutable
final class TransactionPrefill {
  const TransactionPrefill({
    required this.type,
    required this.date,
    this.amount,
    this.categoryId,
    this.description = '',
    this.fromVoice = false,
    this.time,
    this.suggestionId,
  });

  final FlowType type;
  final CivilDate date;

  /// Montant dicté, ou `null` s'il manque (« Saisir » depuis la précision).
  final Money? amount;
  final String? categoryId;
  final String description;

  /// Mode `voice` de E09 : source « voix », « Confirmer la dépense », toast
  /// « … par la voix », pas de micro.
  final bool fromVoice;

  /// Heure de l'opération (celle de la notification) ; sinon l'heure de
  /// l'enregistrement.
  final CivilTime? time;

  /// Suggestion de paiement d'où vient la saisie : source « notification »,
  /// et la suggestion est acceptée à l'enregistrement.
  final String? suggestionId;
}
