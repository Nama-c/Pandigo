import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../settings/domain/settings_providers.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/statistics.dart';
import 'category_display.dart';

/// Revenus et dépenses réalisés par jour et par devise, des six derniers mois
/// jusqu'à aujourd'hui.
final _dailyProvider = StreamProvider.autoDispose<Map<Currency, DailyFlows>>((
  ref,
) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref
      .watch(transactionRepositoryProvider)
      .watchDailyTotals(statisticsStart(today), today, today: today);
});

/// Dépenses de la période par catégorie, par devise.
final _byCategoryProvider = StreamProvider.autoDispose
    .family<Map<Currency, Map<String, Money>>, PeriodKind>((ref, kind) {
      final today = ref.watch(todayProvider).value;
      if (today == null) return const Stream.empty();
      return ref
          .watch(transactionRepositoryProvider)
          .watchExpensesByCategory(
            Period.containing(kind, today),
            today: today,
          );
    });

/// Statistiques (E14) : sélecteur Semaine / Mois (Mois par défaut), libellé
/// de la période, « Revenus vs dépenses », « Répartition des dépenses » et la
/// comparaison avec la période précédente. Seulement la période en cours
/// (Q-12) et la devise principale ; les autres devises sont signalées
/// (N-01, proposition).
class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  PeriodKind _period = PeriodKind.monthly;

  void _retry() {
    ref
      ..invalidate(_dailyProvider)
      ..invalidate(_byCategoryProvider(_period))
      ..invalidate(mainCurrencyProvider)
      ..invalidate(statisticsCategoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final today = ref.watch(todayProvider).value;
    final daily = ref.watch(_dailyProvider);
    final byCategory = ref.watch(_byCategoryProvider(_period));
    final currency = ref.watch(mainCurrencyProvider);
    final categories = ref.watch(statisticsCategoriesProvider);

    final header = <Widget>[
      PdgLargeTitle(title: l10n.statisticsTitle),
      PdgSegmented<PeriodKind>(
        semanticLabel: l10n.statsPeriodGroup,
        selected: _period,
        onChanged: (period) => setState(() => _period = period),
        segments: [
          PdgSegment(value: PeriodKind.weekly, label: l10n.statsWeek),
          PdgSegment(value: PeriodKind.monthly, label: l10n.statsMonth),
        ],
      ),
      if (today != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            labels.periodLong(Period.containing(_period, today)),
            textAlign: TextAlign.center,
            style: t.text(PdgTextSize.s16, weight: 600),
          ),
        ),
    ];

    if (daily.hasError ||
        byCategory.hasError ||
        currency.hasError ||
        categories.hasError) {
      return PdgScaffold(
        withTabBar: true,
        gap: 14,
        children: [
          ...header,
          PdgErrorState(
            title: l10n.dashboardErrorTitle,
            body: l10n.dashboardErrorBody,
            retryLabel: l10n.dashboardRetry,
            onRetry: _retry,
          ),
        ],
      );
    }

    final main = currency.value;
    final dailyMap = daily.value;
    final byCategoryMap = byCategory.value;
    final categoryMap = categories.value;
    if (today == null ||
        main == null ||
        dailyMap == null ||
        byCategoryMap == null ||
        categoryMap == null) {
      // Lecture locale : le contenu arrive aussitôt, sans squelette
      // (proposition, le prototype n'en montre pas sur E14).
      return PdgScaffold(withTabBar: true, gap: 14, children: header);
    }

    final flows = dailyMap[main] ?? const <CivilDate, FlowTotals>{};
    // Les autres devises ne s'additionnent jamais (ADR-0007) : elles sont
    // signalées (N-01, proposition, comme E05).
    final others = {
      for (final cur in {...dailyMap.keys, ...byCategoryMap.keys})
        if (cur != main) cur.code,
    }.toList()..sort();

    return PdgScaffold(
      withTabBar: true,
      gap: 14,
      children: [
        ...header,
        if (others.isNotEmpty)
          Text(
            l10n.statsOtherCurrencies(others.join(', ')),
            textAlign: TextAlign.center,
            style: t.subtle,
          ),
        _FlowCard(
          period: _period,
          bars: flowBars(_period, flows, today, main),
          net: sumFlows(
            flows,
            Period.containing(_period, today).start,
            today,
            main,
          ).net,
          labels: labels,
        ),
        _SplitCard(
          shares: categoryBreakdown(byCategoryMap[main] ?? const {}),
          currency: main,
          categories: categoryMap,
        ),
        switch (_period) {
          PeriodKind.monthly => _MonthComparisonCard(
            trend: monthTrend(flows, today, main),
            today: today,
            labels: labels,
          ),
          PeriodKind.weekly => _ComparisonCard(
            title: l10n.statsWeekTitle,
            subtitle: l10n.statsWeekSubtitle,
            comparison: weekComparison(flows, today, main),
            currentLabel: l10n.statsThisWeek,
            previousLabel: l10n.statsPreviousWeek,
          ),
        },
      ],
    );
  }
}

/// Carte d'une section de E14 : marges 18 / 16.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.children, this.gap = 14});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => PdgCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) SizedBox(height: gap),
          child,
        ],
      ],
    ),
  );
}

/// Titre `.h2` et sous-titre `.sub` d'une carte.
class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = context.pdgText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: t.titleMedium)),
        const SizedBox(height: 4),
        Text(subtitle, style: t.subtle),
      ],
    );
  }
}

/// Légende d'un graphique : repères 12 `text3`, écartés de 16.
class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.items});

  final List<(Color, String, Size)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return ExcludeSemantics(
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (final (color, label, marker) in items)
            PdgLegendItem(
              color: color,
              label: label,
              size: PdgTextSize.s12,
              labelColor: c.text3,
              marker: marker,
            ),
        ],
      ),
    );
  }
}

/// « Revenus vs dépenses » : solde de la période (signé, vert ou corail) et
/// barres appariées sur 6 mois ou 7 jours.
class _FlowCard extends StatelessWidget {
  const _FlowCard({
    required this.period,
    required this.bars,
    required this.net,
    required this.labels,
  });

  final PeriodKind period;
  final List<FlowBar> bars;
  final Money net;
  final DateLabels labels;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    String barLabel(FlowBar bar) => switch (period) {
      PeriodKind.monthly => labels.shortMonth(bar.start),
      PeriodKind.weekly => labels.shortWeekday(bar.start),
    };
    String spokenLabel(FlowBar bar) => switch (period) {
      PeriodKind.monthly => labels.monthName(bar.start),
      PeriodKind.weekly => labels.spoken(bar.start),
    };
    final netText =
        '${net.isNegative ? minusSign : '+'}'
        '${formatAmount(net, sign: AmountSign.none).number}';
    return _StatsCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _CardTitle(
                title: l10n.statsFlowTitle,
                subtitle: l10n.statsNet(period.name),
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              label:
                  '${l10n.statsNet(period.name)} $netText ${formatAmount(net).suffix}',
              excludeSemantics: true,
              child: Text(
                netText,
                style: t.display(
                  PdgDisplaySize.s22,
                  weight: 600,
                  tabular: true,
                  color: net.isNegative ? c.statusOver : c.income,
                ),
              ),
            ),
          ],
        ),
        PdgBarPairChart(
          barWidth: period == PeriodKind.monthly ? 16 : 12,
          semanticLabel: l10n.statsBarsSemantics(
            period.name,
            [
              for (final bar in bars)
                l10n.statsBarDetail(
                  spokenLabel(bar),
                  formatAmount(bar.income).text,
                  formatAmount(bar.expense).text,
                ),
            ].join('. '),
          ),
          pairs: [
            for (final bar in bars)
              PdgBarPair(
                label: barLabel(bar),
                income: bar.income.minor.toDouble(),
                expense: bar.expense.minor.toDouble(),
                current: bar.current,
              ),
          ],
        ),
        _ChartLegend(
          items: [
            (c.income, l10n.statsIncome, const Size(8, 8)),
            (c.expenseBar, l10n.statsExpense, const Size(8, 8)),
          ],
        ),
      ],
    );
  }
}

/// « Répartition des dépenses » : anneau (total au centre) et liste triée
/// (couleur, nom, %, montant, mini-barre relative à la plus grosse
/// catégorie). Sans dépense : piste seule et « Pas encore de dépenses sur
/// cette période. ».
class _SplitCard extends StatelessWidget {
  const _SplitCard({
    required this.shares,
    required this.currency,
    required this.categories,
  });

  final List<CategoryShare> shares;
  final Currency currency;
  final Map<String, Category> categories;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final total = formatAmount(
      Money.sum(shares.map((s) => s.amount), currency),
    );
    Color color(CategoryShare s) =>
        categories[s.categoryId]?.color(c) ?? c.categoryRest;
    String label(CategoryShare s) =>
        categories[s.categoryId]?.label(l10n) ?? '';
    return _StatsCard(
      gap: 16,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.statsSplitTitle, style: t.titleMedium),
        ),
        Center(
          child: PdgDonut(
            title: l10n.statsTotal,
            value: total.number,
            unit: total.suffix,
            segments: [
              for (final s in shares) (s.amount.minor.toDouble(), color(s)),
            ],
          ),
        ),
        if (shares.isEmpty)
          Text(
            l10n.statsSplitEmpty,
            textAlign: TextAlign.center,
            style: t.subtle,
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, s) in shares.indexed) ...[
                if (i > 0) const SizedBox(height: 14),
                _ShareRow(
                  color: color(s),
                  label: label(s),
                  percent: l10n.budgetPercent('${s.percent}'),
                  amount: formatAmount(s.amount),
                  relative: s.relative,
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// Ligne de la répartition : carré de 8, nom 14, part `text3`, montant 600
/// sur 74 dp, puis mini-barre de 4 dp.
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.color,
    required this.label,
    required this.percent,
    required this.amount,
    required this.relative,
  });

  final Color color;
  final String label;
  final String percent;
  final FormattedAmount amount;
  final double relative;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final style = t.text(PdgTextSize.s14);
    return Semantics(
      container: true,
      label: '$label, $percent, ${amount.text}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                percent,
                style: t.text(PdgTextSize.s14, color: c.text3, tabular: true),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 74),
                child: Text(
                  amount.number,
                  textAlign: TextAlign.right,
                  style: t.text(PdgTextSize.s14, weight: 600, tabular: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: c.track),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: relative.clamp(0.0, 1.0),
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// « Évolution des dépenses » (Mois) : courbe cumulée du mois contre le mois
/// précédent, badge et tuiles « Novembre (au 14) » / « Octobre (au 14) ».
class _MonthComparisonCard extends StatelessWidget {
  const _MonthComparisonCard({
    required this.trend,
    required this.today,
    required this.labels,
  });

  final MonthTrend trend;
  final CivilDate today;
  final DateLabels labels;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final previousMonth = trend.month.previous.start;
    // Échelle : 10 % au-dessus de la plus haute des deux courbes
    // (proposition : le prototype fixe un plancher de 200 000 de démo).
    final maxValue = math.max(1.0, trend.maximum.minor * 1.1);
    return _ComparisonCard(
      title: l10n.statsTrendTitle,
      subtitle: l10n.statsTrendSubtitle(
        labels.dayMonth(today, today: today),
        labels.monthName(previousMonth),
      ),
      comparison: trend.comparison,
      currentLabel: l10n.statsMonthToDate(
        labels.monthName(today, capitalized: true),
        '${today.day}',
      ),
      previousLabel: l10n.statsMonthToDate(
        labels.monthName(previousMonth, capitalized: true),
        '${trend.comparedDay}',
      ),
      chart: [
        PdgTrendChart(
          semanticLabel: l10n.statsTrendSemantics,
          days: trend.month.lengthInDays,
          maxValue: maxValue,
          current: [for (final v in trend.current) v.minor.toDouble()],
          previous: [
            for (final (i, v) in trend.previous.indexed)
              (i + 1, v.minor.toDouble()),
          ],
        ),
        _ChartLegend(
          items: [
            (
              c.statusOk,
              labels.monthName(today, capitalized: true),
              const Size(14, 3),
            ),
            (
              c.text4,
              labels.monthName(previousMonth, capitalized: true),
              const Size(14, 3),
            ),
          ],
        ),
      ],
    );
  }
}

/// Carte de comparaison : titre, sous-titre, badge ±N % (ambre si l'on
/// dépense plus, vert sinon ; absent sans dépense sur la période
/// précédente), graphique facultatif et deux tuiles.
class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    required this.title,
    required this.subtitle,
    required this.comparison,
    required this.currentLabel,
    required this.previousLabel,
    this.chart = const [],
  });

  final String title;
  final String subtitle;
  final SpendingComparison comparison;
  final String currentLabel;
  final String previousLabel;
  final List<Widget> chart;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final percent = comparison.percent;
    final badge = percent == null
        ? null
        : '${percent >= 0 ? '+' : minusSign}'
              '${l10n.budgetPercent('${percent.abs()}')}';
    Widget tile(String label, Money amount) => Expanded(
      child: Semantics(
        container: true,
        label: '$label, ${formatAmount(amount).text}',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surface2,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: t.text(PdgTextSize.s12, color: c.text3)),
              const SizedBox(height: 4),
              Text(
                formatAmount(amount).number,
                style: t.display(
                  PdgDisplaySize.s18,
                  weight: 600,
                  tabular: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return _StatsCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _CardTitle(title: title, subtitle: subtitle),
            ),
            if (badge != null) ...[
              const SizedBox(width: 12),
              Semantics(
                label: l10n.statsChangeSemantics(badge),
                excludeSemantics: true,
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: comparison.spendsMore ? c.statusWarnBg : c.goodBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: t.text(
                      PdgTextSize.s13,
                      weight: 600,
                      tabular: true,
                      color: comparison.spendsMore ? c.statusWarn : c.income,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        ...chart,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tile(currentLabel, comparison.current),
              const SizedBox(width: 10),
              tile(previousLabel, comparison.previous),
            ],
          ),
        ),
      ],
    );
  }
}
