import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// part consommée. Les cartes n'ont pas d'action (Q-08) : modification,
/// suspension et suppression ne sont pas dessinées.
class BudgetsPage extends ConsumerStatefulWidget {
  const BudgetsPage({required this.onCreate, super.key});

  /// Ouvre E13 sur la période affichée ; renvoie la période du budget créé
  /// et le toast, ou `null`.
  final Future<NewBudgetOutcome?> Function(PeriodKind period) onCreate;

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

    // Un budget suspendu ne compte pas (§7.8, règle 9) ; aucun écran ne
    // permet encore d'en suspendre un.
    final running = sortByConsumption([
      for (final u in usages)
        if (!u.budget.isSuspended) u,
    ]);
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
