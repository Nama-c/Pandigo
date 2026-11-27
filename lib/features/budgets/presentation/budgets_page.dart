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
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/budget.dart';
import '../domain/budget_insights.dart';
import '../domain/budget_providers.dart';
import 'budget_actions.dart';
import 'budget_labels.dart';
import 'budget_overview.dart';
import 'new_budget_page.dart';

/// Catégories de dépense, archivées comprises : un budget garde sa catégorie
/// archivée (§5).
final _expenseCategoriesProvider =
    StreamProvider.autoDispose<Map<String, Category>>(
      (ref) => ref
          .watch(categoryRepositoryProvider)
          .watchAll()
          .map(
            (all) => {
              for (final c in all)
                if (c.type == FlowType.expense) c.id: c,
            },
          ),
    );

/// Onglet Budgets (E12) : sélecteur Hebdomadaires / Mensuels (mensuels par
/// défaut), résumé de la période avec le repère du jour, cartes triées par
/// part consommée. Toucher une carte ouvre la feuille d'actions (D-62) :
/// modifier la limite, suspendre, supprimer. Les budgets suspendus sont
/// listés à part, « Suspendus », et se reprennent de la même façon.
class BudgetsPage extends ConsumerStatefulWidget {
  const BudgetsPage({required this.onCreate, required this.onEdit, super.key});

  /// Ouvre E13 sur la période affichée ; renvoie la période du budget créé
  /// et le toast, ou `null`.
  final Future<NewBudgetOutcome?> Function(PeriodKind period) onCreate;

  /// Ouvre E13 en modification de la limite de [budget] (D-62).
  final Future<NewBudgetOutcome?> Function(Budget budget) onEdit;

  @override
  ConsumerState<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends ConsumerState<BudgetsPage> {
  PeriodKind get _period => ref.read(budgetsTabPeriodProvider);

  Future<void> _create() async {
    final outcome = await widget.onCreate(_period);
    if (outcome == null || !mounted) return;
    // Retour sur la période du budget créé **[V]** (§2, E13).
    ref.read(budgetsTabPeriodProvider.notifier).show(outcome.period);
    PdgToast.show(context, outcome.message);
  }

  /// Feuille d'actions d'un budget (D-62), puis l'action choisie.
  Future<void> _manage(Budget budget, Category? category) async {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final name = category?.label(l10n) ?? '';
    final limit = formatAmount(budget.limit).text;
    final action = await showBudgetActionsSheet(
      context,
      icon: category?.icon ?? PdgCategoryIcon.other,
      color: category?.color(c) ?? c.categoryRest,
      category: name,
      summary: budget.isSuspended
          ? l10n.budgetSuspendedLine(limit)
          : '${budget.period == PeriodKind.weekly ? l10n.periodWeekly : l10n.periodMonthly} · $limit',
      suspended: budget.isSuspended,
    );
    if (action == null || !mounted) return;
    final repository = ref.read(budgetRepositoryProvider);
    switch (action) {
      case BudgetAction.edit:
        final outcome = await widget.onEdit(budget);
        if (outcome == null || !mounted) return;
        PdgToast.show(context, outcome.message);
      case BudgetAction.suspend:
        final result = await repository.suspend(budget.id);
        if (!mounted) return;
        _toast(result, l10n.toastBudgetSuspended(name), PdgToastTone.neutral);
      case BudgetAction.resume:
        final result = await repository.resume(budget.id);
        if (!mounted) return;
        _toast(result, l10n.toastBudgetResumed(name), PdgToastTone.ok);
      case BudgetAction.delete:
        final confirmed = await showDeleteBudgetSheet(context, category: name);
        if (confirmed != true || !mounted) return;
        final overlay = Overlay.of(context, rootOverlay: true);
        final result = await repository.delete(budget.id);
        if (!mounted) return;
        if (result is! Ok) {
          _toast(result, '', PdgToastTone.over);
          return;
        }
        // 5 secondes pour annuler, comme pour une transaction (D-27).
        PdgToast.showOn(
          overlay,
          l10n.toastBudgetDeleted(name),
          tone: PdgToastTone.neutral,
          action: (
            label: l10n.toastUndo,
            onPressed: () async {
              final restored = await repository.restore(budget.id);
              if (restored is Ok) PdgToast.showOn(overlay, l10n.toastUndone);
            },
          ),
        );
    }
  }

  void _toast(Result<Object?, Failure> result, String text, PdgToastTone tone) {
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case Ok():
        PdgToast.show(context, text, tone: tone);
      case Err():
        PdgToast.show(context, l10n.toastActionFailed, tone: PdgToastTone.over);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final period = ref.watch(budgetsTabPeriodProvider);
    final today = ref.watch(todayProvider).value;
    final currency = ref.watch(mainCurrencyProvider).value;
    final usages = ref.watch(budgetUsageProvider(period)).value;
    final categories = ref.watch(_expenseCategoriesProvider).value;

    final header = <Widget>[
      PdgLargeTitle(
        title: l10n.budgetsTitle,
        trailing: PdgIconButton(
          icon: PdgUiIcon.plus,
          primary: true,
          strokeWidth: 2.4,
          semanticLabel: l10n.budgetsNew,
          onPressed: _create,
        ),
      ),
      PdgSegmented<PeriodKind>(
        semanticLabel: l10n.budgetsPeriodGroup,
        selected: period,
        onChanged: ref.read(budgetsTabPeriodProvider.notifier).show,
        segments: [
          PdgSegment(value: PeriodKind.weekly, label: l10n.budgetsWeekly),
          PdgSegment(value: PeriodKind.monthly, label: l10n.budgetsMonthly),
        ],
      ),
    ];

    if (usages == null ||
        today == null ||
        currency == null ||
        categories == null) {
      return PdgScaffold(withTabBar: true, children: header);
    }

    // Un budget suspendu ne compte pas (§7.8, règle 9) : listé à part.
    final running = sortByConsumption([
      for (final u in usages)
        if (!u.budget.isSuspended) u,
    ]);
    final suspended = [
      for (final u in usages)
        if (u.budget.isSuspended) u.budget,
    ];
    final suspendedSection = suspended.isEmpty
        ? const <Widget>[]
        : [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.budgetsSuspendedSection.toUpperCase(),
                style: context.pdgText.overline,
              ),
            ),
            PdgCard(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  for (final (i, budget) in suspended.indexed)
                    _SuspendedRow(
                      budget: budget,
                      category: categories[budget.categoryId],
                      divider: i > 0,
                      onPressed: () =>
                          _manage(budget, categories[budget.categoryId]),
                    ),
                ],
              ),
            ),
          ];
    if (running.isEmpty) {
      return PdgScaffold(
        withTabBar: true,
        children: [
          ...header,
          PdgEmptyState(
            icon: PdgUiIcon.pieChart,
            illustration: const PdgBudgetEmptyGlyph(),
            title: period == PeriodKind.weekly
                ? l10n.budgetsEmptyWeekly
                : l10n.budgetsEmptyMonthly,
            body: l10n.budgetsEmptyBody,
            actionLabel: l10n.budgetsCreate,
            onAction: _create,
          ),
          ...suspendedSection,
        ],
      );
    }

    final todayFraction = running.first.period.elapsedFraction(today);
    final summary = summarizeBudgets(running, currency);
    // Les autres devises ne s'additionnent pas au résumé (ADR-0007, N-01).
    final others = {
      for (final u in running)
        if (u.budget.limit.currency != currency) u.budget.limit.currency.code,
    };

    return PdgScaffold(
      withTabBar: true,
      children: [
        ...header,
        if (summary != null)
          _Summary(
            summary: summary,
            today: today,
            todayFraction: todayFraction,
          ),
        if (others.isNotEmpty)
          Text(
            l10n.budgetsOtherCurrency(others.join(', ')),
            style: context.pdgText.subtle,
          ),
        for (final usage in running)
          _card(
            context,
            usage,
            categories[usage.budget.categoryId],
            todayFraction,
          ),
        ...suspendedSection,
      ],
    );
  }

  Widget _card(
    BuildContext context,
    BudgetUsage usage,
    Category? category,
    double todayFraction,
  ) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final limit = usage.budget.limit;
    final status = usage.status;
    final remaining = usage.remaining;
    final line = switch (status) {
      BudgetStatus.ok => l10n.budgetLineOk(formatAmount(remaining).text),
      BudgetStatus.warn => l10n.budgetLineWarn(formatAmount(remaining).text),
      BudgetStatus.over => l10n.budgetLineOver(formatAmount(-remaining).text),
    };
    return PdgBudgetCard(
      icon: category?.icon ?? PdgCategoryIcon.other,
      color: category?.color(c) ?? c.categoryRest,
      label: category?.label(l10n) ?? '',
      amounts: l10n.budgetAmounts(
        formatAmount(usage.spent).number,
        formatAmount(limit).text,
      ),
      percent: l10n.budgetPercent('${budgetPercent(usage.spent, limit)}'),
      status: pdgStatus(status),
      ratio: usage.ratio,
      statusLine: line,
      todayFraction: todayFraction,
      onPressed: () => _manage(usage.budget, category),
    );
  }
}

/// Budget suspendu (D-62) : pastille estompée, nom, « Suspendu · limite X »,
/// chevron ; le toucher ouvre la feuille d'actions (« Reprendre »).
class _SuspendedRow extends StatelessWidget {
  const _SuspendedRow({
    required this.budget,
    required this.category,
    required this.divider,
    required this.onPressed,
  });

  final Budget budget;
  final Category? category;
  final bool divider;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final name = category?.label(l10n) ?? '';
    final line = l10n.budgetSuspendedLine(formatAmount(budget.limit).text);
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: '${l10n.budgetActionsA11y(name)}, $line',
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            Opacity(
              opacity: 0.6,
              child: PdgCategoryBadge(
                icon: category?.icon ?? PdgCategoryIcon.other,
                color: category?.color(c) ?? c.categoryRest,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: t.body),
                  const SizedBox(height: 2),
                  Text(line, style: t.subtle),
                ],
              ),
            ),
            PdgIcon(PdgUiIcon.chevronRight, size: 16, color: c.text4),
          ],
        ),
      ),
    );
  }
}

/// Résumé de E12 : période et jours restants, « Restant » ou « Dépassement
/// total » en Space Grotesk 30/600 (corail en dépassement), « X dépensés /
/// sur Y » à droite, barre globale de 10 avec le repère « Aujourd'hui »,
/// légende.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.summary,
    required this.today,
    required this.todayFraction,
  });

  final BudgetPeriodSummary summary;
  final CivilDate today;
  final double todayFraction;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final period = summary.period;
    final daysLeft = period.daysRemaining(today);
    final remaining = summary.remaining;
    final isOver = remaining.isNegative;
    final amount = formatAmount(remaining.abs());
    final status = pdgStatus(summary.status);
    final percent = budgetPercent(summary.spent, summary.limit);
    return PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  labels.periodLong(period),
                  style: t.text(PdgTextSize.s14, weight: 600),
                ),
              ),
              Text(
                // Le dernier jour : « Dernier jour » (D-38).
                daysLeft == 0
                    ? l10n.budgetsLastDay
                    : l10n.budgetsDaysLeft(daysLeft),
                style: t.subtle,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (isOver ? l10n.budgetsOverTotal : l10n.budgetsRemaining)
                            .toUpperCase(),
                        style: t.overline,
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: amount.number,
                              style: t
                                  .display(
                                    PdgDisplaySize.s30,
                                    weight: 600,
                                    tabular: true,
                                    color: isOver ? c.statusOver : c.text,
                                  )
                                  .copyWith(letterSpacing: -0.6),
                            ),
                            TextSpan(
                              text: ' ${amount.suffix}',
                              style: t.display(
                                PdgDisplaySize.s15,
                                color: c.text3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.budgetsSpentLine(
                  formatAmount(summary.spent).number,
                  formatAmount(summary.limit).number,
                ),
                textAlign: TextAlign.right,
                style: t.subtle.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          PdgBudgetBar(
            summary: true,
            ratio: summary.ratio,
            hatchOverflow: false,
            status: status,
            todayFraction: todayFraction,
            semanticLabel: l10n.budgetsSummaryBar(
              '$percent',
              l10n.budgetsTodayMarker('${(todayFraction * 100).round()}'),
            ),
          ),
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                PdgLegendItem(
                  color: c.statusOk,
                  label: l10n.budgetsLegendOk,
                  labelColor: c.text3,
                  size: PdgTextSize.s12,
                ),
                PdgLegendItem(
                  color: c.statusWarn,
                  label: l10n.budgetsLegendWarn,
                  labelColor: c.text3,
                  size: PdgTextSize.s12,
                ),
                PdgLegendItem(
                  color: c.statusOver,
                  label: l10n.budgetsLegendOver,
                  labelColor: c.text3,
                  size: PdgTextSize.s12,
                ),
                PdgLegendItem(
                  color: c.text,
                  label: l10n.budgetsLegendToday,
                  labelColor: c.text3,
                  size: PdgTextSize.s12,
                  marker: const Size(2, 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
