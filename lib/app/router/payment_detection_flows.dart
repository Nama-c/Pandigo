import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/time/civil_date.dart';
import '../../core/widgets/pdg_widgets.dart';
import '../../features/categories/domain/category.dart';
import '../../features/payment_detection/domain/payment_suggestion.dart';
import '../../features/transactions/domain/transaction_prefill.dart';
import 'app_router.dart';
import 'transaction_flows.dart';

/// Détection des paiements (E24) depuis E15 ; le toast s'affiche au retour.
Future<void> openPaymentDetection(BuildContext context) async {
  final message = await context.push<PdgToastMessage>(
    AppRoutes.paymentDetection,
  );
  if (message == null || !context.mounted) return;
  PdgToast.show(context, message.text, tone: message.tone);
}

/// « Vérifier et ajouter » (§3.20) : E09 prérempli avec le montant, la
/// date et l'heure de la notification et la description « Paiement
/// mobile » ; la catégorie reste celle par défaut de E09 (la catégorie
/// Alimentation du prototype est une démonstration). La suggestion est
/// acceptée à l'enregistrement.
Future<void> acceptPaymentSuggestion(
  BuildContext context,
  PaymentSuggestion suggestion,
) {
  final at = suggestion.detectedAt;
  return openTransactionForm(
    context,
    prefill: TransactionPrefill(
      type: FlowType.expense,
      date: CivilDate(at.year, at.month, at.day),
      time: CivilTime(at.hour, at.minute),
      amount: suggestion.amount,
      description: AppLocalizations.of(context).detectionDescription,
      suggestionId: suggestion.id,
    ),
  );
}
