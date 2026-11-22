import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/time/time_providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../../transactions/domain/import_batch.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../data/file_readers.dart';
import '../data/pdf_text_reader.dart';
import '../domain/category_guess.dart';
import '../domain/column_mapping.dart';
import '../domain/import_review.dart';
import '../domain/import_table.dart';

/// Fichier choisi par l'utilisateur, lu en mémoire sur l'appareil.
@immutable
final class PickedImportFile {
  const PickedImportFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  /// Étiquette du format sur la pastille (« CSV », « XLSX », « PDF »…).
  String get kind {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '?' : name.substring(dot + 1).toUpperCase();
  }
}

/// Accès au système de fichiers : sélecteur du système et enregistrement du
/// modèle CSV. Remplacé dans les tests.
abstract interface class ImportFilePicker {
  Future<PickedImportFile?> pick();

  /// Enregistre [bytes] sous [fileName] par le dialogue du système ;
  /// `false` si l'utilisateur annule.
  Future<bool> save(String fileName, Uint8List bytes);
}

final class SystemImportFilePicker implements ImportFilePicker {
  const SystemImportFilePicker();

  @override
  Future<PickedImportFile?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return PickedImportFile(name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<bool> save(String fileName, Uint8List bytes) async =>
      await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/csv',
      ) !=
      null;
}

final importFilePickerProvider = Provider<ImportFilePicker>(
  (ref) => const SystemImportFilePicker(),
);

/// Extraction du texte des PDF (PDFium) ; remplacée dans les tests.
final pdfGlyphExtractorProvider = Provider<PdfGlyphExtractor>(
  (ref) => extractPdfGlyphs,
);

/// Phase de l'import (design `ImportGallery`).
sealed class ImportPhase {
  const ImportPhase();
}

final class ImportChoosing extends ImportPhase {
  const ImportChoosing();
}

final class ImportReading extends ImportPhase {
  const ImportReading(this.file);
  final PickedImportFile file;
}

final class ImportFailed extends ImportPhase {
  const ImportFailed(this.file, this.failure);
  final PickedImportFile file;
  final ImportReadFailure failure;
}

final class ImportMapping extends ImportPhase {
  const ImportMapping({
    required this.file,
    required this.table,
    required this.format,
    required this.mapping,
    this.error = false,
  });

  final PickedImportFile file;
  final ImportTable table;
  final ImportFormat format;
  final ColumnMapping mapping;

  /// « Associez au moins une colonne à la date et au montant. »
  final bool error;
}

final class ImportReviewing extends ImportPhase {
  const ImportReviewing({
    required this.file,
    required this.table,
    required this.format,
    required this.mapping,
    required this.lines,
    this.saving = false,
    this.failed = false,
  });

  final PickedImportFile file;
  final ImportTable table;
  final ImportFormat format;
  final ColumnMapping mapping;
  final List<ImportLine> lines;
  final bool saving;
  final bool failed;

  ImportReviewing copyWith({
    List<ImportLine>? lines,
    bool? saving,
    bool? failed,
  }) => ImportReviewing(
    file: file,
    table: table,
    format: format,
    mapping: mapping,
    lines: lines ?? this.lines,
    saving: saving ?? this.saving,
    failed: failed ?? this.failed,
  );
}

final class ImportDone extends ImportPhase {
  const ImportDone({
    required this.file,
    required this.batch,
    required this.count,
    required this.totals,
  });

  final PickedImportFile file;
  final ImportBatch batch;
  final int count;

  /// Revenus et dépenses importés, par devise.
  final Map<Currency, FlowTotals> totals;
}

/// Contrôleur de l'import : orchestre la lecture, les règles du domaine et
/// le repository, sans règle propre. Rien n'est écrit avant [commit].
class ImportController extends Notifier<ImportPhase> {
  @override
  ImportPhase build() => const ImportChoosing();

  /// Sélecteur du système, puis lecture du fichier.
  Future<void> pick() async {
    // Le sélecteur est un écran du système : y aller ne verrouille pas.
    final file = await ref
        .read(systemScreenGuardProvider)
        .run(() => ref.read(importFilePickerProvider).pick());
    if (file == null || !ref.mounted) return;
    await read(file);
  }

  /// Lit [file] : erreur, ou colonnes à vérifier.
  Future<void> read(PickedImportFile file) async {
    state = ImportReading(file);
    // Laisse l'écran de lecture s'afficher avant le travail.
    await Future<void>.delayed(Duration.zero);
    final result = await readImportFile(
      file.bytes,
      file.name,
      fallbackYear: ref.read(clockProvider).now().year,
      extractPdf: ref.read(pdfGlyphExtractorProvider),
    );
    if (!ref.mounted || state is! ImportReading) return;
    switch (result) {
      case Err(:final failure):
        state = ImportFailed(file, failure);
      case Ok(:final value):
        state = ImportMapping(
          file: file,
          table: value.table,
          format: value.format,
          mapping: autoMapColumns(value.table.headers),
        );
        // Un PDF n'a pas de colonnes à vérifier : directement l'étape 3.
        if (value.format == ImportFormat.pdf) await review();
    }
  }

  /// Toucher une ligne de correspondance : colonne suivante.
  void cycle(ImportField field) {
    final phase = state;
    if (phase is! ImportMapping) return;
    state = ImportMapping(
      file: phase.file,
      table: phase.table,
      format: phase.format,
      mapping: phase.mapping.cycle(field, phase.table.headers.length),
    );
  }

  /// « Continuer » : lit les lignes selon les colonnes choisies.
  Future<void> review() async {
    final phase = state;
    if (phase is! ImportMapping) return;
    if (!phase.mapping.isComplete) {
      state = ImportMapping(
        file: phase.file,
        table: phase.table,
        format: phase.format,
        mapping: phase.mapping,
        error: true,
      );
      return;
    }
    final currency = await ref
        .read(settingsRepositoryProvider)
        .watchMainCurrency()
        .first;
    final categoryRepository = ref.read(categoryRepositoryProvider);
    final categories = <GuessableCategory>[
      for (final type in FlowType.values)
        for (final c in await categoryRepository.watchActive(type).first)
          (id: c.id, type: c.type, name: c.name, presetKey: c.presetKey),
    ];
    final range = importDateRange(phase.table, phase.mapping);
    final existing = range == null
        ? const <Transaction>[]
        : await ref
              .read(transactionRepositoryProvider)
              .findActiveBetween(range.from, range.to);
    if (!ref.mounted) return;
    state = ImportReviewing(
      file: phase.file,
      table: phase.table,
      format: phase.format,
      mapping: phase.mapping,
      lines: buildImportLines(
        table: phase.table,
        mapping: phase.mapping,
        currency: currency,
        categories: categories,
        existing: existing,
      ),
    );
  }

  /// « Retour aux colonnes ».
  void backToMapping() {
    final phase = state;
    if (phase is! ImportReviewing) return;
    state = ImportMapping(
      file: phase.file,
      table: phase.table,
      format: phase.format,
      mapping: phase.mapping,
    );
  }

  void _updateLine(int position, ImportLine Function(ImportLine) change) {
    final phase = state;
    if (phase is! ImportReviewing) return;
    final lines = [...phase.lines];
    lines[position] = change(lines[position]);
    state = phase.copyWith(lines: lines, failed: false);
  }

  /// Cocher ou décocher une ligne (une ligne en erreur reste exclue).
  void toggle(int position) => _updateLine(
    position,
    (line) => line.isError ? line : line.copyWith(include: !line.include),
  );

  /// Classer une ligne : elle est aussi cochée.
  void classify(int position, String categoryId) => _updateLine(
    position,
    (line) => line.copyWith(categoryId: () => categoryId, include: true),
  );

  /// Importe les lignes prêtes, toutes ou aucune ; `false` si l'import n'a
  /// pas eu lieu.
  Future<bool> commit() async {
    final phase = state;
    if (phase is! ImportReviewing || phase.saving) return false;
    final counts = countImportLines(phase.lines);
    if (counts.toClassify > 0 || counts.selected == 0) return false;
    final ready = phase.lines.where((l) => l.isReady).toList();
    state = phase.copyWith(saving: true);
    final result = await ref
        .read(transactionRepositoryProvider)
        .importAll(
          fileName: phase.file.name,
          format: phase.format,
          drafts: [for (final line in ready) line.toDraft()],
        );
    if (!ref.mounted) return false;
    switch (result) {
      case Ok(:final value):
        final totals = <Currency, FlowTotals>{};
        for (final line in ready) {
          final amount = line.amount!;
          final current =
              totals[amount.currency] ?? FlowTotals.zero(amount.currency);
          totals[amount.currency] = line.type == FlowType.income
              ? FlowTotals(
                  income: current.income + amount,
                  expense: current.expense,
                )
              : FlowTotals(
                  income: current.income,
                  expense: current.expense + amount,
                );
        }
        state = ImportDone(
          file: phase.file,
          batch: value,
          count: ready.length,
          totals: totals,
        );
        return true;
      case Err():
        state = phase.copyWith(saving: false, failed: true);
        return false;
    }
  }

  /// « Annuler cet import » : le lot va à la corbeille ; renvoie le nombre
  /// de transactions déplacées et revient au choix d'un fichier.
  Future<int> undo() async {
    final phase = state;
    if (phase is! ImportDone) return 0;
    final count = await ref
        .read(transactionRepositoryProvider)
        .undoImport(phase.batch.id);
    if (ref.mounted) state = const ImportChoosing();
    return count;
  }

  /// Après une erreur ou une lecture annulée : retour au choix.
  void restart() => state = const ImportChoosing();
}

final importControllerProvider =
    NotifierProvider.autoDispose<ImportController, ImportPhase>(
      ImportController.new,
    );

/// Modèle CSV proposé au téléchargement (proposition) : en-têtes reconnus et
/// deux lignes d'exemple, séparateur « ; », UTF-8 avec BOM pour Excel.
const importTemplateName = 'pandigo_modele_import.csv';
const importTemplateCsv =
    'Date;Heure;Libellé;Montant;Type;Catégorie\r\n'
    '12/11/2026;14:20;Crédit téléphone;2 000;Dépense;Communication\r\n'
    '09/11/2026;18:45;Transfert reçu;15 000;Revenu;Autres revenus\r\n';
