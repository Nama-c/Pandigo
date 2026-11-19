import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_insights.dart';
import '../../budgets/domain/budget_providers.dart';
import '../../categories/domain/category.dart';
import '../domain/import_batch.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'transaction_labels.dart';
import 'trash_sheets.dart';

/// Lot d'import d'une transaction importée (ADR-0020).
final _importBatchProvider = FutureProvider.autoDispose
    .family<ImportBatch?, String>(
      (ref, id) => ref.watch(transactionRepositoryProvider).findImportBatch(id),
    );

final _transactionProvider = StreamProvider.autoDispose
    .family<Transaction?, String>(
      (ref, id) => ref.watch(transactionRepositoryProvider).watchById(id),
    );

/// Détail d'une transaction (E07). [onEdit] ouvre le formulaire en
/// modification et renvoie le message du toast ; après une mise à la
/// corbeille confirmée, la page se ferme (D-27).
class TransactionDetailPage extends ConsumerWidget {
  const TransactionDetailPage({
    required this.id,
    required this.onEdit,
    super.key,
  });

  final String id;
  final Future<PdgToastMessage?> Function() onEdit;

  Future<void> _edit(BuildContext context) async {
    final message = await onEdit();
    if (message != null && context.mounted) {
      PdgToast.show(
        context,
        message.text,
        tone: message.tone,
        aboveTabBar: false,
      );
    }
  }

  /// Mise à la corbeille après confirmation, retour à l'écran d'origine et
  /// toast de 5 s avec « Annuler » (D-27).
  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
    Category? category,
  ) async {
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final today = ref.read(clockProvider).today();
    final confirmed = await showDeleteTransactionSheet(
      context,
      title: transaction.title(l10n, category),
      meta: l10n.deleteMeta(
        category?.label(l10n) ?? '',
        labels.weekdayDate(transaction.occurredOn, today: today),
        transaction.occurredTime.toIso(),
      ),
      amount: transaction.signedNumber(),
      type: transaction.type,
    );
    if (confirmed != true || !context.mounted) return;
    final repository = ref.read(transactionRepositoryProvider);
    final overlay = Overlay.of(context, rootOverlay: true);
    final result = await repository.delete(id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        Navigator.of(context).pop();
        PdgToast.showOn(
          overlay,
          l10n.toastTrashed,
          tone: PdgToastTone.neutral,
          action: (
            label: l10n.toastUndo,
            onPressed: () async {
              final restored = await repository.restore(id);
              if (restored is Ok) PdgToast.showOn(overlay, l10n.toastUndone);
            },
          ),
        );
      case Err():
        PdgToast.show(
          context,
          l10n.toastDeleteFailed,
          tone: PdgToastTone.over,
          aboveTabBar: false,
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final insets = MediaQuery.paddingOf(context);
    final transaction = ref.watch(_transactionProvider(id)).value;
    final category = transaction == null
        ? null
        : ref.watch(categoriesByIdProvider).value?[transaction.categoryId];

    final header = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.detailBack,
            strokeWidth: 2.2,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.detailTitle,
                textAlign: TextAlign.center,
                style: t.text(PdgTextSize.s15, weight: 600),
              ),
            ),
          ),
          const SizedBox(width: PdgSize.touchMin),
        ],
      ),
    );

    final List<Widget> content;
    if (transaction == null) {
      content = [header];
    } else {
      content = [
        header,
        _hero(context, transaction, category),
        _table(context, transaction, category, labels),
        if (transaction.type == FlowType.expense)
          _BudgetShare(transaction: transaction, category: category),
      ];
    }

    return ColoredBox(
      color: c.bg,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            PdgSpace.screenGutter,
            insets.top + 10,
            PdgSpace.screenGutter,
            insets.bottom + 36,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  constraints.maxHeight - insets.top - insets.bottom - 46,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: content,
                ),
                if (transaction != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PdgButton(
                          label: l10n.detailEdit,
                          icon: PdgUiIcon.pencil,
                          onPressed: () => _edit(context),
                        ),
                        const SizedBox(height: 4),
                        // Mise à la corbeille avec confirmation (D-27).
                        PdgButton(
                          variant: PdgButtonVariant.destructiveText,
                          icon: PdgUiIcon.trash,
                          label: l10n.detailDelete,
                          onPressed: () =>
                              _delete(context, ref, transaction, category),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Pastille de 60, description 16 `text2`, montant 44/600 (vert pour un
  /// revenu) suivi de la devise 18 `text3`.
  Widget _hero(
    BuildContext context,
    Transaction transaction,
    Category? category,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final isIncome = transaction.type == FlowType.income;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 28, 0, 24),
      child: Column(
        children: [
          _Badge(category: category),
          const SizedBox(height: 10),
          Text(
            transaction.title(l10n, category),
            textAlign: TextAlign.center,
            style: t.text(PdgTextSize.s16, color: c.text2),
          ),
          const SizedBox(height: 10),
          Semantics(
            label: transaction.spokenAmount(l10n),
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: transaction.signedNumber(),
                    style: t.display(
                      PdgDisplaySize.s44,
                      weight: 600,
                      tabular: true,
                      height: 1,
                      letterSpacingEm: -0.02,
                      color: isIncome ? c.income : c.text,
                    ),
                  ),
                  TextSpan(
                    text: ' ${transaction.amount.currency.suffix}',
                    style: t.text(PdgTextSize.s18, color: c.text3),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  /// Tableau : Type, Catégorie (point de couleur, « (archivée) »), Date,
  /// Devise ; lignes de 52 au moins séparées par `line`.
  Widget _table(
    BuildContext context,
    Transaction transaction,
    Category? category,
    DateLabels labels,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final currency = transaction.amount.currency;
    Widget row(String label, Widget value, {bool last = false}) => Container(
      constraints: const BoxConstraints(minHeight: 52),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
      child: MergeSemantics(
        child: Row(
          children: [
            Text(label, style: t.text(PdgTextSize.s14, color: c.text3)),
            const SizedBox(width: 12),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: value),
            ),
          ],
        ),
      ),
    );
    final valueStyle = t.text(PdgTextSize.s15, weight: 500);
    return PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          row(
            l10n.detailType,
            Text(
              transaction.type == FlowType.expense
                  ? l10n.typeExpense
                  : l10n.typeIncome,
              style: valueStyle,
            ),
          ),
          row(
            l10n.detailCategory,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: category?.color(c) ?? c.categoryRest,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    categoryLabelWithState(l10n, category),
                    overflow: TextOverflow.ellipsis,
                    style: valueStyle,
                  ),
                ),
              ],
            ),
          ),
          row(
            l10n.detailDate,
            Text(
              labels.detail(transaction.occurredOn, transaction.occurredTime),
              style: valueStyle,
            ),
          ),
          if (transaction.importBatchId != null)
            _SourceRow(
              batchId: transaction.importBatchId!,
              builder: (value) => row(
                l10n.detailSource,
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: t.text(PdgTextSize.s14, weight: 500),
                ),
              ),
            ),
          row(
            l10n.detailCurrency,
            Text(
              l10n.detailCurrencyValue(currency.suffix, currency.code),
              style: valueStyle,
            ),
            last: true,
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.category});

  final Category? category;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final color = category?.color(c) ?? c.categoryRest;
    return ExcludeSemantics(
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: PdgCategoryTint.iconBackground),
          borderRadius: BorderRadius.circular(18),
        ),
        child: PdgIcon.category(
          category?.icon ?? PdgCategoryIcon.other,
          size: 28,
          color: color,
        ),
      ),
    );
  }
}

/// Carte budget de E07 : si la dépense compte dans le budget de sa
/// catégorie (le mensuel, sinon l'hebdomadaire, D-35), « Budget {Cat} N % »,
/// la barre (le reste du budget en clair, la part de cette dépense en plein)
/// et sa part du budget.
///
/// La carte n'apparaît que pour une dépense de la période en cours, la seule
/// dont la consommation est connue ici (D-36).
class _BudgetShare extends ConsumerWidget {
  const _BudgetShare({required this.transaction, required this.category});

  final Transaction transaction;
  final Category? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider).value;
    if (today == null || transaction.type != FlowType.expense) {
      return const SizedBox.shrink();
    }
    final usage = budgetForExpense(
      monthly: ref.watch(budgetUsageProvider(PeriodKind.monthly)).value ?? [],
      weekly: ref.watch(budgetUsageProvider(PeriodKind.weekly)).value ?? [],
      categoryId: transaction.categoryId,
      currency: transaction.amount.currency,
      date: transaction.occurredOn,
      today: today,
    );
    if (usage == null) return const SizedBox.shrink();

    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final limit = usage.budget.limit.minor;
    final status = switch (usage.status) {
      BudgetStatus.ok => PdgBudgetStatus.ok,
      BudgetStatus.warn => PdgBudgetStatus.warn,
      BudgetStatus.over => PdgBudgetStatus.over,
    };
    final ratio = usage.ratio;
    final prior = (usage.spent.minor - transaction.amount.minor) / limit;
    final share = transaction.amount.minor / limit * 100;
    final shareText = share.toStringAsFixed(1).replaceFirst('.', ',');
    final limitText = formatAmount(usage.budget.limit).text;
    final name = category?.label(l10n) ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: PdgCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    l10n.detailBudget(name),
                    style: t.text(PdgTextSize.s14, weight: 500),
                  ),
                ),
                Text(
                  l10n.budgetPercent(
                    '${budgetPercent(usage.spent, usage.budget.limit)}',
                  ),
                  style: t.text(
                    PdgTextSize.s13,
                    tabular: true,
                    color: c.budgetStatus(status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PdgBudgetBar(
              ratio: ratio,
              priorRatio: prior.clamp(0, double.infinity),
              status: status,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.detailBudgetShare(
                shareText,
                usage.budget.period.name,
                limitText,
              ),
              style: t.subtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// « Source · Importée · fichier » d'une transaction importée (ADR-0020).
class _SourceRow extends ConsumerWidget {
  const _SourceRow({required this.batchId, required this.builder});

  final String batchId;
  final Widget Function(String value) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batch = ref.watch(_importBatchProvider(batchId)).value;
    if (batch == null) return const SizedBox.shrink();
    return builder(
      AppLocalizations.of(context).detailSourceImported(batch.fileName),
    );
  }
}
