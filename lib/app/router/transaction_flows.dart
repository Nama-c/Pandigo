import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/pdg_widgets.dart';
import '../../features/transactions/presentation/entry_sheet.dart';
import 'app_router.dart';

/// Nouvelle transaction (FAB +, états vides) : feuille E08, puis formulaire
/// E09 ; au retour, le toast s'affiche au-dessus de l'onglet d'origine
/// (§3.2).
Future<void> addTransaction(BuildContext context) async {
  final mode = await showEntrySheet(context);
  if (mode != EntryMode.manual || !context.mounted) return;
  final message = await context.push<PdgToastMessage>(AppRoutes.newTransaction);
  if (message == null || !context.mounted) return;
  PdgToast.show(context, message.text, tone: message.tone);
}

/// Détail d'une transaction (E07) ; après une suppression, le toast
/// s'affiche sur l'écran d'origine.
Future<void> openTransaction(BuildContext context, String id) async {
  final message = await context.push<String>(AppRoutes.transaction(id));
  if (message == null || !context.mounted) return;
  PdgToast.show(context, message);
}
