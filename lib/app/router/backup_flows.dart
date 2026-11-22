import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/pdg_widgets.dart';
import '../../features/budgets/presentation/budget_overview.dart';
import 'app_router.dart';

/// « Sauvegarder mes données » depuis E15 : le toast s'affiche au retour.
Future<void> openBackup(BuildContext context) async {
  final message = await context.push<PdgToastMessage>(AppRoutes.backup());
  if (message == null || !context.mounted) return;
  PdgToast.show(context, message.text, tone: message.tone);
}

/// « Restaurer une sauvegarde » depuis E15 ou la présentation (D-48) : après
/// le remplacement, l'application repart sur l'accueil avec les données
/// restaurées.
Future<void> openRestore(BuildContext context) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  final container = ProviderScope.containerOf(context, listen: false);
  final message = await context.push<PdgToastMessage>(AppRoutes.restore);
  if (message == null || !context.mounted) return;
  container.invalidate(budgetsTabPeriodProvider);
  context.go(AppRoutes.home);
  PdgToast.showOn(overlay, message.text, tone: message.tone);
}
