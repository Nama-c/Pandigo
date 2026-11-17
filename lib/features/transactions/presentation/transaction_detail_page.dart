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
import '../../budgets/domain/budget_providers.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'transaction_labels.dart';

final _transactionProvider = StreamProvider.autoDispose
    .family<Transaction?, String>(
      (ref, id) => ref.watch(transactionRepositoryProvider).watchById(id),
    );

/// Budgets mensuels et leur consommation du mois courant.
final _monthlyUsageProvider = StreamProvider.autoDispose<List<BudgetUsage>>((
  ref,
) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref
      .watch(budgetRepositoryProvider)
      .watchUsage(PeriodKind.monthly, today: today);
});

/// Détail d'une transaction (E07). [onEdit] ouvre le formulaire en
/// modification et renvoie le message du toast ; la page se ferme avec le
/// message « Transaction supprimée » après une suppression confirmée (D-23).
class TransactionDetailPage extends ConsumerWidget {
  const TransactionDetailPage({
    required this.id,
    required this.onEdit,
    super.key,
  });

  final String id;
  final Future<String?> Function() onEdit;

  Future<void> _edit(BuildContext context) async {
    final message = await onEdit();
    if (message != null && context.mounted) {
      PdgToast.show(context, message, aboveTabBar: false);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDeleteTransactionSheet(context);
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(transactionRepositoryProvider).delete(id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        Navigator.of(context).pop(l10n.toastTransactionDeleted);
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
                        // Suppression manuelle avec confirmation (D-23,
                        // proposition de design).
                        PdgButton(
                          variant: PdgButtonVariant.text,
                          label: l10n.detailDelete,
                          onPressed: () => _delete(context, ref),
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

/// Carte budget de E07 : si la dépense compte dans le budget **mensuel**
/// actif de sa catégorie, « Budget {Cat} N % », la barre (le reste du budget
/// en clair, la part de cette dépense en plein) et sa part du budget.
///
/// Proposition : la carte n'apparaît que pour une dépense du mois courant, la
/// seule période dont la consommation est connue ici.
class _BudgetShare extends ConsumerWidget {
  const _BudgetShare({required this.transaction, required this.category});

  final Transaction transaction;
  final Category? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usages = ref.watch(_monthlyUsageProvider).value ?? const [];
    final usage = usages
        .where(
          (u) =>
              u.budget.categoryId == transaction.categoryId &&
              !u.budget.isSuspended &&
              u.budget.limit.currency == transaction.amount.currency &&
              u.period.contains(transaction.occurredOn),
        )
        .firstOrNull;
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
                  '${(ratio * 100).round()} %',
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
            Text(l10n.detailBudgetShare(shareText, limitText), style: t.subtle),
          ],
        ),
      ),
    );
  }
}

/// Confirmation de suppression (D-23, proposition de design d'après la
/// confirmation d'archivage E18) ; `true` si l'utilisateur confirme.
Future<bool?> showDeleteTransactionSheet(BuildContext context) =>
    showPdgSheet<bool>(
      context,
      builder: (context) {
        final c = context.pdg;
        final t = context.pdgText;
        final l10n = AppLocalizations.of(context);
        final navigator = Navigator.of(context);
        return PdgSheet(
          semanticLabel: l10n.deleteTitle,
          gap: 14,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.statusOverBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: PdgIcon(PdgUiIcon.archive, size: 22, color: c.statusOver),
            ),
            Semantics(
              header: true,
              child: Text(
                l10n.deleteTitle,
                style: t.display(PdgDisplaySize.s20, weight: 600),
              ),
            ),
            Text(
              l10n.deleteBody,
              style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PdgButton(
                  variant: PdgButtonVariant.secondary,
                  label: l10n.deleteConfirm,
                  onPressed: () => navigator.pop(true),
                ),
                const SizedBox(height: 4),
                PdgButton(
                  variant: PdgButtonVariant.text,
                  label: l10n.deleteCancel,
                  onPressed: () => navigator.pop(false),
                ),
              ],
            ),
          ],
        );
      },
    );
