import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';

/// Formulaire E09 prérempli : par la saisie vocale (« Modifier »,
/// « Saisir », §4.4) ou vide depuis « Saisir à la main ».
@immutable
final class TransactionPrefill {
  const TransactionPrefill({
    required this.type,
    required this.date,
    this.amount,
    this.categoryId,
    this.description = '',
    this.fromVoice = false,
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
}
