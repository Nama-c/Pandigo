import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/diagnostics_log.dart';
import '../../../core/error/diagnostics_providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_toast.dart';
import '../../categories/domain/category_providers.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../data/csv_encoding.dart';
import '../data/platform_app_info.dart';
import '../data/system_file_sharer.dart';
import '../domain/csv_export.dart';
import '../domain/diagnostic_report.dart';
import '../domain/file_sharing.dart';

/// Feuille de partage du système ; remplacée dans les tests.
final fileSharerProvider = Provider<FileSharer>(
  (ref) => const SystemFileSharer(),
);

/// Version de l'application et système ; remplacés dans les tests.
final appInfoReaderProvider = Provider<AppInfoReader>(
  (ref) => const PlatformAppInfoReader(),
);

/// « Exporter l'historique » (§3.12, parcours H, D-41) : toutes les
/// transactions actives, planifiées comprises, en CSV, remises à la feuille
/// de partage. Renvoie le toast à afficher : « Export CSV prêt · N
/// transactions », « Aucune transaction à exporter pour l'instant » ou
/// « L'export a échoué. Réessayez. ».
Future<PdgToastMessage> exportHistoryCsv(
  ProviderContainer container,
  AppLocalizations l10n,
) => _guarded(container, l10n, 'export.csv_failed', () async {
  final transactions = await container
      .read(transactionRepositoryProvider)
      .findAllActive();
  if (transactions.isEmpty) {
    return (text: l10n.exportEmpty, tone: PdgToastTone.neutral);
  }
  final categories = {
    for (final category
        in await container.read(categoryRepositoryProvider).watchAll().first)
      category.id: category,
  };
  String name(String id) {
    final category = categories[id];
    if (category == null) return '';
    final key = category.presetKey;
    return (key == null ? null : presetCategoryName(l10n, key)) ??
        category.name;
  }

  final today = CivilDate.today(container.read(clockProvider));
  await container
      .read(fileSharerProvider)
      .share(
        fileName: csvExportFileName(today),
        bytes: encodeExportCsv(csvExportRows(transactions, name)),
        mimeType: 'text/csv',
      );
  container
      .read(diagnosticsLogProvider)
      .record(
        DiagnosticEvent(
          'export.csv_done',
          data: {'transactions': transactions.length},
        ),
      );
  return (text: l10n.exportReady(transactions.length), tone: PdgToastTone.ok);
});

/// « Exporter un rapport de diagnostic » (ADR-0015, D-42) : version,
/// système et journal local dans un fichier texte remis à la feuille de
/// partage.
Future<PdgToastMessage> exportDiagnosticReport(
  ProviderContainer container,
  AppLocalizations l10n,
) => _guarded(container, l10n, 'export.diagnostic_failed', () async {
  final log = container.read(diagnosticsLogProvider);
  final now = container.read(clockProvider).now();
  final report = diagnosticReport(
    labels: (
      title: l10n.diagnosticTitle,
      generatedAt: l10n.diagnosticGeneratedAt,
      version: l10n.diagnosticVersion,
      system: l10n.diagnosticSystem,
      content: l10n.diagnosticContent,
      log: l10n.diagnosticLog,
      emptyLog: l10n.diagnosticEmptyLog,
    ),
    info: await container.read(appInfoReaderProvider).read(),
    generatedAt: now,
    log: await log.read(),
  );
  await container
      .read(fileSharerProvider)
      .share(
        fileName: diagnosticFileName(now),
        bytes: utf8.encode(report),
        mimeType: 'text/plain',
      );
  return (text: l10n.diagnosticReady, tone: PdgToastTone.ok);
});

/// Un échec est journalisé (par son type seulement) et devient le toast
/// d'échec.
Future<PdgToastMessage> _guarded(
  ProviderContainer container,
  AppLocalizations l10n,
  String event,
  Future<PdgToastMessage> Function() body,
) async {
  try {
    return await body();
  } catch (error, stackTrace) {
    container
        .read(diagnosticsLogProvider)
        .record(
          DiagnosticEvent(
            event,
            level: DiagnosticSeverity.error,
            error: error,
            stackTrace: stackTrace,
          ),
        );
    return (text: l10n.exportFailed, tone: PdgToastTone.over);
  }
}
