import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Période affichée par l'onglet Budgets (E12) ; le tableau de bord la
/// choisit avant d'y mener (ligne budget, alertes, création).
final budgetsTabPeriodProvider = NotifierProvider<BudgetsTabPeriod, PeriodKind>(
  BudgetsTabPeriod.new,
);

class BudgetsTabPeriod extends Notifier<PeriodKind> {
  /// Mensuels par défaut **[V]** (§2, E12).
  @override
  PeriodKind build() => PeriodKind.monthly;

  void show(PeriodKind period) => state = period;
}

final _budgetAlertsEnabledProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchBudgetAlertsEnabled(),
);

final _categoriesProvider = StreamProvider.autoDispose<Map<String, Category>>(
  (ref) => ref
      .watch(categoryRepositoryProvider)
      .watchAll()
      .map((all) => {for (final c in all) c.id: c}),
);

/// Budgets actifs de [period] dans la devise principale ; `null` pendant le
/// chargement.
List<BudgetUsage>? _running(WidgetRef ref, PeriodKind period) {
  final usages = ref.watch(budgetUsageProvider(period)).value;
  final currency = ref.watch(mainCurrencyProvider).value;
  if (usages == null || currency == null) return null;
  return [
    for (final u in usages)
      if (!u.budget.isSuspended && u.budget.limit.currency == currency) u,
  ];
}

/// Ligne budget de la carte principale de E05 : anneau de 46 (part
/// consommée, couleur du statut), « Reste à dépenser » ou « Budgets dépassés
/// de », montant 18/600, « sur X budgétés · N jours restants », chevron ;
/// séparateur `line` au-dessus. Sans budget sur la période : « Aucun budget
/// mensuel » et « Créer un budget ».
class BudgetSummaryLine extends ConsumerWidget {
  const BudgetSummaryLine({
    required this.period,
    required this.onOpen,
    required this.onCreate,
    super.key,
  });

  final PeriodKind period;
  final VoidCallback onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final running = _running(ref, period);
    final currency = ref.watch(mainCurrencyProvider).value;
    final today = ref.watch(todayProvider).value;
    if (running == null || currency == null || today == null) {
      return const SizedBox.shrink();
    }
    final summary = summarizeBudgets(running, currency);

    if (summary == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                period == PeriodKind.weekly
                    ? l10n.budgetsEmptyWeekly
                    : l10n.budgetsEmptyMonthly,
                style: t.subtle,
              ),
            ),
            const SizedBox(width: 12),
            PdgPressable(
              onPressed: onCreate,
              semanticLabel: l10n.budgetsCreate,
              child: SizedBox(
                height: PdgSize.touchMin,
                child: Center(
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.chipBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.budgetsCreate,
                      style: t.text(
                        PdgTextSize.s13,
                        weight: 600,
                        color: c.chipFg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final remaining = summary.remaining;
    final isOver = remaining.isNegative;
    final amount = formatAmount(remaining.abs());
    final percent = budgetPercent(summary.spent, summary.limit);
    final daysLeft = summary.period.daysRemaining(today);
    final label = isOver ? l10n.dashboardOverBudgets : l10n.dashboardRemaining;
    final sub = l10n.dashboardBudgetSub(
      formatAmount(summary.limit).number,
      daysLeft == 0 ? l10n.budgetsLastDay : l10n.budgetsDaysLeft(daysLeft),
    );
    return PdgPressable(
      onPressed: onOpen,
      semanticLabel: l10n.dashboardBudgetLine(
        label,
        amount.text,
        sub,
        '$percent',
      ),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.only(top: 16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              PdgRingGauge(
                ratio: summary.ratio,
                status: pdgStatus(summary.status),
                label: '$percent%',
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.text(PdgTextSize.s13, color: c.text3)),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: amount.number,
                            style: t.display(
                              PdgDisplaySize.s18,
                              weight: 600,
                              tabular: true,
                              color: isOver ? c.statusOver : c.text,
                            ),
                          ),
                          TextSpan(
                            text: ' ${amount.suffix}',
                            style: t.text(PdgTextSize.s13, color: c.text3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(sub, style: t.text(PdgTextSize.s12, color: c.text3)),
                  ],
                ),
              ),
              PdgIcon(
                PdgUiIcon.chevronRight,
                size: 16,
                color: c.text4,
                strokeWidth: 2.4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alertes budget de E05 : au plus 2 lignes de 58, point corail
/// « {Cat} dépasse son budget » / « +X au-delà de Y », ou point ambre
/// « {Cat} à N % » / « X restants ». Rien si aucune alerte, ou si « Alertes
/// de budget » est désactivé (E15).
class BudgetAlertsCard extends ConsumerWidget {
  const BudgetAlertsCard({
    required this.period,
    required this.onOpen,
    super.key,
  });

  final PeriodKind period;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(_budgetAlertsEnabledProvider).value ?? false;
    final running = _running(ref, period);
    final categories = ref.watch(_categoriesProvider).value;
    if (!enabled || running == null || categories == null) {
      return const SizedBox.shrink();
    }
    final alerts = budgetAlerts(running);
    if (alerts.isEmpty) return const SizedBox.shrink();
    return Padding(
      // L'écart de la colonne du tableau de bord ne s'applique qu'aux cartes
      // présentes.
      padding: const EdgeInsets.only(top: 16),
      child: PdgCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            for (final (i, usage) in alerts.indexed)
              _alert(context, usage, categories[usage.budget.categoryId], i),
          ],
        ),
      ),
    );
  }

  Widget _alert(
    BuildContext context,
    BudgetUsage usage,
    Category? category,
    int index,
  ) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final name = category?.label(l10n) ?? '';
    final isOver = usage.status == BudgetStatus.over;
    final limit = usage.budget.limit;
    final title = isOver
        ? l10n.alertOverTitle(name)
        : l10n.alertWarnTitle(name, '${budgetPercent(usage.spent, limit)}');
    final sub = isOver
        ? l10n.alertOverSub(
            formatAmount(-usage.remaining).text,
            formatAmount(limit).number,
          )
        : l10n.budgetLineOk(formatAmount(usage.remaining).text);
    return PdgPressable(
      onPressed: onOpen,
      semanticLabel: '$title, $sub',
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          decoration: BoxDecoration(
            border: index == 0 ? null : Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isOver ? c.statusOver : c.statusWarn,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.text(PdgTextSize.s14, weight: 500)),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: t.text(
                        PdgTextSize.s12,
                        color: isOver ? c.statusOverText : c.statusWarn,
                      ),
                    ),
                  ],
                ),
              ),
              PdgIcon(
                PdgUiIcon.chevronRight,
                size: 16,
                color: c.text4,
                strokeWidth: 2.4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
