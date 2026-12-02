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
import '../../balance/domain/balance_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';

/// Solde par devise, toutes dates confondues (ADR-0008, ADR-0009).
final _balancesProvider = StreamProvider.autoDispose<Map<Currency, Money>>((
  ref,
) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref.watch(balanceRepositoryProvider).watchBalances(today: today);
});

/// Revenus et dépenses réalisés de la période, par devise.
final _periodTotalsProvider = StreamProvider.autoDispose
    .family<Map<Currency, FlowTotals>, PeriodKind>((ref, kind) {
      final today = ref.watch(todayProvider).value;
      if (today == null) return const Stream.empty();
      return ref
          .watch(transactionRepositoryProvider)
          .watchPeriodTotals(Period.containing(kind, today), today: today);
    });

/// Partie de E05 fournie par une autre fonctionnalité, pour une période (le
/// routeur l'assemble : une fonctionnalité n'importe jamais la présentation
/// d'une autre).
typedef DashboardSection = Widget Function(PeriodKind period);

/// Tableau de bord (E05) : en-tête, sélecteur Semaine / Mois (Mois par
/// défaut), carte principale (solde, revenus et dépenses de la période,
/// ligne budget), alertes budget, répartition, dernières transactions. Un
/// squelette pendant le chargement, une carte d'erreur si la lecture échoue.
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({
    required this.onOpenSettings,
    required this.budgetLine,
    required this.budgetAlerts,
    required this.spendingSplit,
    required this.recentTransactions,
    this.suggestions,
    this.updateNotice,
    super.key,
  });

  final VoidCallback onOpenSettings;
  final DashboardSection budgetLine;
  final DashboardSection budgetAlerts;
  final DashboardSection spendingSplit;
  final Widget recentTransactions;

  /// Suggestions de paiement détecté (Android, §3.20), au-dessus de la carte
  /// principale ; elles posent leur propre écart.
  final Widget? suggestions;

  /// Carte « Nouvelle version » (D-70), tout en haut ; elle pose son propre
  /// écart.
  final Widget? updateNotice;

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  PeriodKind _period = PeriodKind.monthly;

  void _retry() {
    ref
      ..invalidate(_balancesProvider)
      ..invalidate(_periodTotalsProvider(_period))
      ..invalidate(mainCurrencyProvider);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final today = ref.watch(todayProvider).value;
    final balances = ref.watch(_balancesProvider);
    final totals = ref.watch(_periodTotalsProvider(_period));
    final currency = ref.watch(mainCurrencyProvider);

    final header = <Widget>[
      PdgLargeTitle(
        eyebrow: l10n.dashboardGreeting,
        title: l10n.dashboardTitle,
        trailing: PdgIconButton(
          icon: PdgUiIcon.settings,
          semanticLabel: l10n.dashboardSettings,
          iconColor: c.text2,
          onPressed: widget.onOpenSettings,
        ),
      ),
      Row(
        children: [
          Expanded(
            child: PdgSegmented<PeriodKind>(
              semanticLabel: l10n.dashboardPeriodGroup,
              selected: _period,
              onChanged: (period) => setState(() => _period = period),
              segments: [
                PdgSegment(value: PeriodKind.weekly, label: l10n.dashboardWeek),
                PdgSegment(
                  value: PeriodKind.monthly,
                  label: l10n.dashboardMonth,
                ),
              ],
            ),
          ),
          if (today != null) ...[
            const SizedBox(width: 12),
            Text(
              labels.periodShort(Period.containing(_period, today)),
              style: t.text(PdgTextSize.s14, weight: 600, color: c.text2),
            ),
          ],
        ],
      ),
    ];

    if (balances.hasError || totals.hasError || currency.hasError) {
      return PdgScaffold(
        withTabBar: true,
        gap: 16,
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
    final balanceMap = balances.value;
    final totalsMap = totals.value;
    if (today == null ||
        main == null ||
        balanceMap == null ||
        totalsMap == null) {
      return PdgScaffold(
        withTabBar: true,
        gap: 16,
        children: [...header, const _DashboardSkeleton()],
      );
    }

    final balance = balanceMap[main] ?? Money.zero(main);
    final period = totalsMap[main] ?? FlowTotals.zero(main);
    // Les autres devises ne s'additionnent jamais (ADR-0007) : elles sont
    // signalées (N-01, proposition).
    final others = {
      for (final cur in {...balanceMap.keys, ...totalsMap.keys})
        if (cur != main) cur.code,
    }.toList()..sort();

    final formattedBalance = formatAmount(
      balance,
      sign: AmountSign.negativeOnly,
    );
    final balanceCard = PdgCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.dashboardBalance.toUpperCase(), style: t.overline),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formattedBalance.number,
                        style: t
                            .display(
                              PdgDisplaySize.s40,
                              weight: 600,
                              tabular: true,
                              color: balance.isNegative ? c.statusOver : c.text,
                            )
                            .copyWith(letterSpacing: -0.8, height: 1.05),
                      ),
                      TextSpan(
                        text: ' ${formattedBalance.suffix}',
                        style: t.display(PdgDisplaySize.s17, color: c.text3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  balanceMap.containsKey(main)
                      ? l10n.dashboardBalanceAsOf(labels.dayMonthYear(today))
                      : l10n.dashboardBalanceEmpty,
                  style: t.subtle,
                ),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.dashboardOtherCurrencies(others.join(', ')),
                    style: t.subtle,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Tuiles de même hauteur, même si un seul libellé passe à la ligne.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FlowTile(
                    income: true,
                    label: l10n.dashboardIncome(_period.name),
                    amount: '+${formatAmount(period.income).number}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FlowTile(
                    income: false,
                    label: l10n.dashboardExpense(_period.name),
                    amount: '$minusSign${formatAmount(period.expense).number}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          widget.budgetLine(_period),
        ],
      ),
    );

    return PdgScaffold(
      withTabBar: true,
      gap: 16,
      children: [
        ...header,
        // Les suggestions et les alertes posent leur propre écart : elles
        // peuvent être absentes.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?widget.updateNotice,
            ?widget.suggestions,
            balanceCard,
            widget.budgetAlerts(_period),
          ],
        ),
        widget.spendingSplit(_period),
        widget.recentTransactions,
      ],
    );
  }
}

/// Tuile Revenus / Dépenses de la carte principale : `surface2`, rayon 12,
/// marges 12 ; flèche 16 et « Revenus · ce mois » `subtle` ; montant Space
/// Grotesk 19/600, vert pour les revenus, `text` pour les dépenses.
class _FlowTile extends StatelessWidget {
  const _FlowTile({
    required this.income,
    required this.label,
    required this.amount,
  });

  final bool income;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final color = income ? c.income : c.text2;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sur un écran étroit, « Revenus · cette semaine » passe à la
            // ligne, comme dans le prototype, au lieu d'être coupé.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: PdgIcon(
                    income ? PdgUiIcon.arrowDownRight : PdgUiIcon.arrowUpLeft,
                    size: 16,
                    color: color,
                    strokeWidth: 2.4,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(label, style: t.subtle)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              amount,
              style: t.display(
                PdgDisplaySize.s19,
                weight: 600,
                tabular: true,
                color: income ? c.income : c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Squelette de E05 (prototype) : carte principale, carte de répartition,
/// carte de deux lignes ; annoncé « Chargement ».
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget line(double? width, double height, [double radius = 5]) =>
        PdgSkeleton(width: width, height: height, radius: radius);
    Widget row(double a, double b) => Row(
      children: [
        line(38, 38, 11),
        const SizedBox(width: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(constraints.maxWidth * a, 10),
                const SizedBox(height: 8),
                line(constraints.maxWidth * b, 10),
              ],
            ),
          ),
        ),
      ],
    );
    return Semantics(
      label: l10n.loading,
      container: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PdgCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            line(110, 10),
                            const SizedBox(height: 10),
                            line(190, 34, 12),
                            const SizedBox(height: 10),
                            line(150, 10),
                          ],
                        ),
                      ),
                      line(78, 78, 39),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: line(null, 64, 12)),
                      const SizedBox(width: 10),
                      Expanded(child: line(null, 64, 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PdgCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(160, 14, 7),
                  const SizedBox(height: 14),
                  line(double.infinity, 14),
                  const SizedBox(height: 14),
                  FractionallySizedBox(widthFactor: 0.7, child: line(null, 10)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PdgCard(
              child: Column(
                children: [
                  row(0.6, 0.4),
                  const SizedBox(height: 16),
                  row(0.5, 0.35),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
