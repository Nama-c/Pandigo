import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../transactions/domain/import_batch.dart';
import '../domain/column_mapping.dart';
import '../domain/import_review.dart';
import '../domain/import_table.dart';
import 'import_controller.dart';
import 'import_widgets.dart';

/// Toutes les catégories par identifiant, pour les puces de la vérification.
final _categoriesProvider = StreamProvider.autoDispose<Map<String, Category>>(
  (ref) => ref
      .watch(categoryRepositoryProvider)
      .watchAll()
      .map((all) => {for (final c in all) c.id: c}),
);

/// Choisit une catégorie de [type] pour une ligne (E11, création comprise),
/// depuis le contexte de l'écran ; `null` si le sélecteur est fermé.
typedef PickImportCategory =
    Future<String?> Function(
      BuildContext context,
      FlowType type,
      String? selectedId,
    );

/// Import de transactions depuis un fichier (ADR-0020, design
/// `ImportGallery`) : choix, lecture, colonnes, vérification, fin.
class ImportPage extends ConsumerWidget {
  const ImportPage({
    required this.onPickCategory,
    required this.onShowHistory,
    super.key,
  });

  final PickImportCategory onPickCategory;

  /// « Voir l'historique » : ferme l'import et ouvre l'onglet Historique.
  final VoidCallback onShowHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final phase = ref.watch(importControllerProvider);
    final controller = ref.read(importControllerProvider.notifier);
    // Chargées dès l'ouverture : les puces de la vérification en ont besoin.
    ref.watch(_categoriesProvider);

    final step = switch (phase) {
      ImportReading() => 1,
      ImportMapping() => 2,
      ImportReviewing() => 3,
      _ => null,
    };

    final header = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.close,
            iconSize: 18,
            strokeWidth: 2.2,
            semanticLabel: l10n.importClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.importTitle,
                textAlign: TextAlign.center,
                style: t.text(PdgTextSize.s15, weight: 600),
              ),
            ),
          ),
          const SizedBox(width: PdgSize.touchMin),
        ],
      ),
    );

    final (
      List<Widget> body,
      List<Widget> actions,
      bool fill,
    ) = switch (phase) {
      ImportChoosing() => _choose(context, ref, controller),
      ImportReading(:final file) => _reading(context, file, controller),
      ImportFailed(:final file, :final failure) => _failed(
        context,
        file,
        failure,
        controller,
      ),
      final ImportMapping m => _mapping(context, m, controller),
      final ImportReviewing r => _review(context, ref, r, controller),
      final ImportDone d => _done(context, ref, d, controller),
    };

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.pdgGutter,
              insets.top + 10,
              context.pdgGutter,
              insets.bottom + 32,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    constraints.maxHeight - insets.top - insets.bottom - 42,
              ),
              // Actions en bas de l'écran (`margin-top: auto`).
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (step != null) ...[
                        const SizedBox(height: 16),
                        PdgStepProgress(
                          current: step,
                          semanticLabel: l10n.importSteps,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            l10n.importStepFile,
                            l10n.importStepColumns,
                            l10n.importStepReview,
                          ][step - 1],
                          style: t.subtle,
                        ),
                      ],
                      for (final child in body) ...[
                        const SizedBox(height: 16),
                        child,
                      ],
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, child) in actions.indexed) ...[
                          if (i > 0) const SizedBox(height: 4),
                          child,
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Choisir

  (List<Widget>, List<Widget>, bool) _choose(
    BuildContext context,
    WidgetRef ref,
    ImportController controller,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    Widget format(String kind, String title, String subtitle, bool divider) =>
        Container(
          constraints: const BoxConstraints(minHeight: 68),
          decoration: divider
              ? BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                )
              : null,
          child: MergeSemantics(
            child: Row(
              children: [
                FileBadge(kind: kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: t.body),
                      const SizedBox(height: 2),
                      Text(subtitle, style: t.subtle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return (
      [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.importChooseTitle,
                style: t.display(
                  PdgDisplaySize.s28,
                  weight: 700,
                  height: 34 / 28,
                  letterSpacingEm: -0.02,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.importChooseBody,
              style: t.text(PdgTextSize.s15, height: 1.5, color: c.text3),
            ),
          ],
        ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              format(
                'CSV',
                l10n.importFormatCsv,
                l10n.importFormatCsvSub,
                false,
              ),
              format(
                'XLSX',
                l10n.importFormatExcel,
                l10n.importFormatExcelSub,
                true,
              ),
              format(
                'PDF',
                l10n.importFormatPdf,
                l10n.importFormatPdfSub,
                true,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: PdgIcon(
                  PdgUiIcon.smartphoneBlank,
                  size: 16,
                  color: c.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.importLocalNote,
                  style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
                ),
              ),
            ],
          ),
        ),
      ],
      [
        PdgButton(
          label: l10n.importChooseFile,
          icon: PdgUiIcon.upload,
          onPressed: controller.pick,
        ),
        _AccentLink(
          label: l10n.importTemplate,
          onPressed: () => _saveTemplate(context, ref),
        ),
      ],
      true,
    );
  }

  Future<void> _saveTemplate(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final bytes = Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(importTemplateCsv),
    ]);
    final saved = await ref
        .read(systemScreenGuardProvider)
        .run(
          () => ref
              .read(importFilePickerProvider)
              .save(importTemplateName, bytes),
        );
    if (!saved || !context.mounted) return;
    PdgToast.show(
      context,
      l10n.importTemplateSaved(importTemplateName),
      aboveTabBar: false,
    );
  }

  // ------------------------------------------------------------ Lecture

  (List<Widget>, List<Widget>, bool) _reading(
    BuildContext context,
    PickedImportFile file,
    ImportController controller,
  ) {
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return (
      [
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 120),
            child: Column(
              children: [
                FileBadge.large(kind: file.kind),
                const SizedBox(height: 16),
                Text(
                  file.name,
                  textAlign: TextAlign.center,
                  style: t.text(PdgTextSize.s16, weight: 600),
                ),
                const SizedBox(height: 16),
                Text(
                  '${fileSizeLabel(file.bytes.length)} · '
                  '${file.kind == 'PDF' ? l10n.importReadingPdf : l10n.importReading}',
                  style: t.subtle,
                ),
                const SizedBox(height: 16),
                const LoadingBar(),
              ],
            ),
          ),
        ),
      ],
      [
        PdgButton(
          variant: PdgButtonVariant.text,
          label: l10n.importCancel,
          onPressed: controller.restart,
        ),
      ],
      true,
    );
  }

  // ------------------------------------------------------------ Erreur

  (List<Widget>, List<Widget>, bool) _failed(
    BuildContext context,
    PickedImportFile file,
    ImportReadFailure failure,
    ImportController controller,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (failure) {
      UnsupportedFormat() => (
        l10n.importErrorFormatTitle,
        l10n.importErrorFormatBody,
      ),
      LegacyExcelFormat() => (
        l10n.importErrorXlsTitle,
        l10n.importErrorXlsBody,
      ),
      UnreadableFile() => (
        l10n.importErrorUnreadableTitle,
        l10n.importErrorUnreadableBody,
      ),
      ScannedPdf() => (l10n.importErrorScanTitle, l10n.importErrorScanBody),
      NoOperationsFound() => (
        l10n.importErrorNoOperationsTitle,
        l10n.importErrorNoOperationsBody,
      ),
    };
    return (
      [
        Padding(
          padding: const EdgeInsets.only(top: 100),
          child: Row(
            children: [
              FileBadge(kind: file.kind, width: 44, height: 52, fold: 13),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.name, style: t.body),
                    const SizedBox(height: 2),
                    Text(fileSizeLabel(file.bytes.length), style: t.subtle),
                  ],
                ),
              ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: c.statusOverBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: PdgIcon(
                    PdgUiIcon.alertCircle,
                    size: 20,
                    color: c.statusOver,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.text(PdgTextSize.s15, weight: 600)),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: t.text(
                          PdgTextSize.s14,
                          height: 1.45,
                          color: c.text2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      [
        PdgButton(label: l10n.importOtherFile, onPressed: controller.pick),
        PdgButton(
          variant: PdgButtonVariant.text,
          label: l10n.importCloseAction,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      true,
    );
  }

  // ------------------------------------------------------------ Colonnes

  (List<Widget>, List<Widget>, bool) _mapping(
    BuildContext context,
    ImportMapping m,
    ImportController controller,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final headers = m.table.headers;
    final hasSigned = m.table.rows.any((row) {
      final column = m.mapping[ImportField.amount];
      return column != null && m.table.cell(row, column).display.contains('-');
    });

    String details(ImportDetail d) => switch (d) {
      SeparatorDetail(:final separator) => l10n.importDetailSeparator(
        separator,
      ),
      EncodingDetail(:final name) => name,
      RowCountDetail(:final count) => l10n.importDetailRows(count),
      HeaderRowDetail() => l10n.importDetailHeader,
      SheetDetail(:final name) => l10n.importDetailSheet(name),
      PdfTextDetail() => l10n.importDetailPdf,
      PageCountDetail(:final count) => l10n.importDetailPages(count),
      OperationCountDetail(:final count) => l10n.importDetailOperations(count),
    };

    final fields = [
      (ImportField.date, l10n.importFieldDate, l10n.importFieldDateReq),
      (ImportField.amount, l10n.importFieldAmount, l10n.importFieldRequired),
      (
        ImportField.direction,
        l10n.importFieldDirection,
        l10n.importFieldOptional,
      ),
      (
        ImportField.description,
        l10n.importFieldDescription,
        l10n.importFieldOptional,
      ),
      (
        ImportField.category,
        l10n.importFieldCategory,
        l10n.importFieldOptional,
      ),
    ];

    String noneLabel(ImportField field) => switch (field) {
      ImportField.date || ImportField.amount => l10n.importColumnNone,
      ImportField.direction =>
        hasSigned ? l10n.importDirectionSign : l10n.importDirectionNone,
      ImportField.description => l10n.importDescriptionNone,
      ImportField.category => l10n.importCategoryNone,
    };

    final preview = m.table.rows.take(3).toList();
    final columnCount = headers.length;
    return (
      [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.importColumnsTitle,
                style: t.display(
                  PdgDisplaySize.s26,
                  weight: 700,
                  height: 32 / 26,
                  letterSpacingEm: -0.02,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.importColumnsBody(m.file.name),
              style: t.text(PdgTextSize.s14, height: 1.5, color: c.text3),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in m.table.details) InfoPill(label: details(d)),
          ],
        ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final (i, (field, label, requirement)) in fields.indexed)
                _FieldRow(
                  label: label,
                  requirement: requirement,
                  value: m.mapping[field] == null
                      ? noneLabel(field)
                      : l10n.importColumnValue(headers[m.mapping[field]!]),
                  valueColor: m.mapping[field] != null
                      ? c.text
                      : (field.required ? c.statusOverText : c.text3),
                  divider: i > 0,
                  onPressed: () => controller.cycle(field),
                ),
            ],
          ),
        ),
        if (m.error)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.importMappingError,
              style: t.text(PdgTextSize.s13, color: c.statusOverText),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.importPreview.toUpperCase(), style: t.overline),
            const SizedBox(height: 8),
            PdgCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < columnCount; col++) ...[
                      if (col > 0) const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headers[col],
                            style: t.text(
                              PdgTextSize.s12,
                              weight: 600,
                              tabular: true,
                              color: c.text3,
                            ),
                          ),
                          for (final row in preview) ...[
                            const SizedBox(height: 6),
                            Text(
                              m.table.cell(row, col).display,
                              style: t.text(
                                PdgTextSize.s12,
                                tabular: true,
                                color: c.text,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
      [PdgButton(label: l10n.importContinue, onPressed: controller.review)],
      true,
    );
  }

  // ------------------------------------------------------------ Vérification

  (List<Widget>, List<Widget>, bool) _review(
    BuildContext context,
    WidgetRef ref,
    ImportReviewing r,
    ImportController controller,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final counts = countImportLines(r.lines);
    final categories = ref.watch(_categoriesProvider).value ?? const {};
    final today = ref.watch(clockProvider).today();
    final labels = DateLabels(l10n);

    final cta = counts.toClassify > 0
        ? l10n.importCtaClassify(counts.toClassify)
        : counts.selected > 0
        ? l10n.importCtaImport(counts.selected)
        : l10n.importCtaSelect;
    final enabled = counts.toClassify == 0 && counts.selected > 0;

    return (
      [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.importReviewTitle,
                style: t.display(
                  PdgDisplaySize.s26,
                  weight: 700,
                  height: 32 / 26,
                  letterSpacingEm: -0.02,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.importReadCount(r.lines.length, r.file.name),
              style: t.subtle,
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InfoPill.count(
              label: l10n.importCountReady(counts.ready),
              dot: c.income,
            ),
            if (counts.toClassify > 0)
              InfoPill.count(
                label: l10n.importCountToClassify(counts.toClassify),
                dot: c.statusWarn,
              ),
            if (counts.duplicates > 0)
              InfoPill.count(
                label: l10n.importCountDuplicates(counts.duplicates),
                dot: c.text4,
              ),
            if (counts.errors > 0)
              InfoPill.count(
                label: l10n.importCountErrors(counts.errors),
                dot: c.statusOver,
              ),
          ],
        ),
        if (r.format == ImportFormat.pdf)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.statusWarnBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PdgIcon(PdgUiIcon.alertTriangle, size: 18, color: c.statusWarn),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.importPdfWarning,
                    style: t.text(
                      PdgTextSize.s13,
                      height: 1.45,
                      color: c.text2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              for (final (i, line) in r.lines.indexed)
                _ReviewRow(
                  line: line,
                  category: categories[line.categoryId],
                  title: line.description.trim().isNotEmpty
                      ? line.description.trim()
                      : (categories[line.categoryId] == null
                            ? l10n.importLineNoDescription
                            : _label(l10n, categories[line.categoryId]!)),
                  dateLabel: line.date == null
                      ? ''
                      : labels.weekdayDate(line.date!, today: today),
                  duplicateDate: line.duplicateOf == null
                      ? ''
                      : labels.dayMonth(
                          line.duplicateOf!.occurredOn,
                          today: today,
                        ),
                  divider: i > 0,
                  onToggle: () => controller.toggle(i),
                  onPickCategory: () async {
                    final id = await onPickCategory(
                      context,
                      line.type,
                      line.categoryId,
                    );
                    if (id != null) controller.classify(i, id);
                  },
                ),
            ],
          ),
        ),
        if (r.failed)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.importFailed,
              style: t.text(PdgTextSize.s13, color: c.statusOverText),
            ),
          ),
      ],
      [
        // Désactivé tant qu'une ligne est à classer (opacité 0,5 du
        // prototype ; celle des boutons désactivés du design system).
        PdgButton(
          label: cta,
          loading: r.saving,
          onPressed: enabled ? controller.commit : null,
        ),
        if (r.format != ImportFormat.pdf)
          PdgButton(
            variant: PdgButtonVariant.text,
            label: l10n.importBackToColumns,
            onPressed: controller.backToMapping,
          ),
      ],
      false,
    );
  }

  // ------------------------------------------------------------ Terminé

  (List<Widget>, List<Widget>, bool) _done(
    BuildContext context,
    WidgetRef ref,
    ImportDone d,
    ImportController controller,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final several = d.totals.length > 1;
    String total(int minor, bool income, Currency currency) {
      final f = formatAmount(Money(minor, currency));
      return '${income ? '+' : minusSign}'
          '${several ? f.text : f.number}';
    }

    return (
      [
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 110),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.goodBg,
                    shape: BoxShape.circle,
                  ),
                  child: PdgIcon(
                    PdgUiIcon.check,
                    size: 34,
                    strokeWidth: 2.4,
                    color: c.income,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.importDoneTitle(d.count),
                  textAlign: TextAlign.center,
                  style: t.display(
                    PdgDisplaySize.s26,
                    weight: 700,
                    height: 32 / 26,
                    letterSpacingEm: -0.02,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.importDoneFrom(d.file.name),
                  textAlign: TextAlign.center,
                  style: t.subtle,
                ),
                const SizedBox(height: 14),
                for (final entry in d.totals.entries)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        total(entry.value.income.minor, true, entry.key),
                        style: t.display(
                          PdgDisplaySize.s16,
                          weight: 600,
                          tabular: true,
                          color: c.income,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        total(entry.value.expense.minor, false, entry.key),
                        style: t.display(
                          PdgDisplaySize.s16,
                          weight: 600,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: Text(
                    l10n.importDoneBody,
                    textAlign: TextAlign.center,
                    style: t.subtle.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      [
        PdgButton(label: l10n.importSeeHistory, onPressed: onShowHistory),
        PdgButton(
          variant: PdgButtonVariant.destructiveText,
          label: l10n.importUndo,
          onPressed: () async {
            final count = await controller.undo();
            if (!context.mounted) return;
            PdgToast.show(
              context,
              l10n.toastImportUndone(count),
              tone: PdgToastTone.neutral,
              aboveTabBar: false,
            );
          },
        ),
      ],
      true,
    );
  }

  static String _label(AppLocalizations l10n, Category category) =>
      (category.presetKey == null
          ? null
          : presetCategoryName(l10n, category.presetKey!)) ??
      category.name;
}

/// Lien texte en `accent` (« Télécharger un modèle CSV »).
class _AccentLink extends StatelessWidget {
  const _AccentLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: SizedBox(
        height: 48,
        child: Center(
          child: Text(
            label,
            style: t.text(PdgTextSize.s15, weight: 500, color: c.accent),
          ),
        ),
      ),
    );
  }
}

/// Ligne de correspondance (`.srow`, 58) : champ et exigence à gauche,
/// colonne choisie et chevron à droite.
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.requirement,
    required this.value,
    required this.valueColor,
    required this.divider,
    required this.onPressed,
  });

  final String label;
  final String requirement;
  final String value;
  final Color valueColor;
  final bool divider;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: '$label, $requirement, $value',
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: t.text(PdgTextSize.s15, weight: 500)),
                  const SizedBox(height: 2),
                  Text(requirement, style: t.subtle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: t.text(PdgTextSize.s14, color: valueColor),
              ),
            ),
            const SizedBox(width: 6),
            PdgIcon(
              PdgUiIcon.chevronRight,
              size: 16,
              strokeWidth: 2.4,
              color: c.text4,
            ),
          ],
        ),
      ),
    );
  }
}

/// Ligne de la vérification : case (22, rayon 7, cible de 44), titre,
/// date et sens, note éventuelle, montant et puce de catégorie.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.line,
    required this.category,
    required this.title,
    required this.dateLabel,
    required this.duplicateDate,
    required this.divider,
    required this.onToggle,
    required this.onPickCategory,
  });

  final ImportLine line;
  final Category? category;
  final String title;
  final String dateLabel;
  final String duplicateDate;
  final bool divider;
  final VoidCallback onToggle;
  final VoidCallback onPickCategory;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final checked = line.include && !line.isError;
    final isIncome = line.type == FlowType.income;

    final (String? note, Color noteColor) = switch (line) {
      ImportLine(error: UnreadableAmount(:final raw)) => (
        l10n.importNoteAmount(raw),
        c.statusOverText,
      ),
      ImportLine(error: UnreadableDate(:final raw)) => (
        l10n.importNoteDate(raw),
        c.statusOverText,
      ),
      ImportLine(:final duplicateOf?) => (
        l10n.importNoteDuplicate(
          duplicateOf.description ?? title,
          duplicateDate,
        ),
        c.text3,
      ),
      ImportLine(needsCategory: true) => (
        l10n.importNoteClassify,
        c.statusWarn,
      ),
      _ => (null, c.text3),
    };

    final type = isIncome ? l10n.typeIncome : l10n.typeExpense;
    final subtitle = line.error != null && line.amount == null
        ? dateLabel
        : line.time == null
        ? l10n.importLineSubtitle(dateLabel, type)
        : l10n.importLineSubtitleTime(dateLabel, line.time!.toIso(), type);
    final amount = line.amount == null
        ? '—'
        : formatAmount(
            isIncome ? line.amount! : -line.amount!,
            sign: AmountSign.always,
          ).number;

    return Opacity(
      opacity: line.isError ? 0.55 : (checked ? 1 : 0.7),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.translate(
              offset: const Offset(-10, -11),
              child: PdgPressable(
                onPressed: line.isError ? null : onToggle,
                dimWhenDisabled: false,
                toggled: checked,
                semanticLabel: checked
                    ? l10n.importExclude(title)
                    : l10n.importInclude(title),
                child: SizedBox(
                  width: PdgSize.touchMin,
                  height: PdgSize.touchMin,
                  child: Center(
                    child: AnimatedContainer(
                      duration: PdgMotion.toggle,
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: checked ? c.primary : null,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: checked ? c.primary : c.line2,
                          width: 2,
                        ),
                      ),
                      child: checked
                          ? const PdgIcon(
                              PdgUiIcon.check,
                              size: 13,
                              strokeWidth: 3.2,
                              color: Color(0xFFFFFFFF),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            // La cible de 44 occupe sa place ; la case est décalée de -10.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.body),
                  const SizedBox(height: 3),
                  Text(subtitle, style: t.subtle),
                  if (note != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      note,
                      style: t.text(
                        PdgTextSize.s12,
                        height: 1.4,
                        color: noteColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: t.display(
                    PdgDisplaySize.s15,
                    weight: 600,
                    tabular: true,
                    color: isIncome ? c.income : c.text,
                  ),
                ),
                if (!line.isError) ...[
                  const SizedBox(height: 8),
                  _CategoryChip(category: category, onPressed: onPickCategory),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Puce de catégorie d'une ligne : 30, rayon 9 ; classée, fond teinté à
/// 14 % et icône de 14 ; « À classer » sur `statusWarnBg`, bordure
/// pointillée `statusWarn`.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.onPressed});

  final Category? category;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final category = this.category;
    final color = category == null
        ? c.statusWarn
        : categoryColorOf(c, category.colorKey);
    final label = category == null
        ? l10n.importToClassify
        : ImportPage._label(l10n, category);
    final chip = Container(
      height: 30,
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: category == null
            ? c.statusWarnBg
            : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (category != null) ...[
            PdgIcon.category(
              categoryIconOf(category.iconKey),
              size: 14,
              color: color,
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: t.text(
                PdgTextSize.s12,
                weight: 600,
                color: category == null ? c.statusWarn : c.text,
              ),
            ),
          ),
        ],
      ),
    );
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: category == null
          ? l10n.importChooseCategory
          : l10n.importChangeCategory(label),
      child: SizedBox(
        height: PdgSize.touchMin,
        child: Center(
          child: category == null
              ? CustomPaint(
                  foregroundPainter: DashedBorderPainter(
                    color: c.statusWarn,
                    radius: 9,
                  ),
                  child: chip,
                )
              : chip,
        ),
      ),
    );
  }
}
