import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/pdg_widgets.dart';
import '../../features/transactions/domain/transaction_prefill.dart';
import '../../features/transactions/presentation/entry_sheet.dart';
import '../../features/voice/domain/voice_providers.dart';
import '../../features/voice/presentation/voice_page.dart';
import 'app_router.dart';

/// Demande du micro de E09 : passer à la saisie vocale (§4.2).
final class DictateRequested {
  const DictateRequested();
}

/// Nouvelle transaction (FAB +, états vides) : feuille E08, puis formulaire
/// E09 ou saisie vocale E10 ; au retour, le toast s'affiche au-dessus de
/// l'onglet d'origine (§3.2).
Future<void> addTransaction(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // « Dicter » seulement si la reconnaissance locale est confirmée (D-52).
  final voice = await container
      .read(voiceAvailableProvider.future)
      .catchError((_) => false);
  if (!context.mounted) return;
  final mode = await showEntrySheet(context, voiceAvailable: voice);
  if (mode == null || !context.mounted) return;
  switch (mode) {
    case EntryMode.manual:
      await openTransactionForm(context);
    case EntryMode.voice:
      await openVoiceEntry(context);
  }
}

/// Formulaire E09, vide ou prérempli par la voix.
Future<void> openTransactionForm(
  BuildContext context, {
  TransactionPrefill? prefill,
}) async {
  final result = await context.push<Object>(
    AppRoutes.newTransaction,
    extra: prefill,
  );
  if (!context.mounted) return;
  switch (result) {
    case final PdgToastMessage message:
      PdgToast.show(context, message.text, tone: message.tone);
    case DictateRequested():
      await openVoiceEntry(context);
  }
}

/// Saisie vocale E10 (§4) : enregistrée après confirmation, ou passage au
/// formulaire, ou abandon.
Future<void> openVoiceEntry(BuildContext context) async {
  final result = await context.push<VoiceResult>(AppRoutes.voiceEntry);
  if (!context.mounted) return;
  switch (result) {
    case VoiceSaved(:final message):
      PdgToast.show(context, message.text, tone: message.tone);
    case VoiceToForm(:final prefill):
      await openTransactionForm(context, prefill: prefill);
    case VoiceCancelled():
      PdgToast.show(
        context,
        AppLocalizations.of(context).voiceCancelledToast,
        tone: PdgToastTone.neutral,
      );
    case null:
      break;
  }
}

/// Détail d'une transaction (E07) ; après une suppression, le toast
/// s'affiche sur l'écran d'origine.
Future<void> openTransaction(BuildContext context, String id) async {
  final message = await context.push<String>(AppRoutes.transaction(id));
  if (message == null || !context.mounted) return;
  PdgToast.show(context, message);
}
