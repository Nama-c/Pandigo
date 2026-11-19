import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/spending_split.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'transaction_labels.dart';

/// Les 4 transactions réalisées les plus récentes, toutes périodes et
/// devises confondues **[V]** (§2, E05).
final _recentProvider = StreamProvider.autoDispose<List<Transaction>>((ref) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref
      .watch(transactionRepositoryProvider)
      .watchHistory(today: today, limit: 4);
});

/// Dépenses de la période par catégorie, par devise.
final _expensesByCategoryProvider = StreamProvider.autoDispose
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

/// « Dernières transactions » de E05 : titre, « Tout voir » (→ E06), les 4
/// dernières lignes (→ E07). Vide : « Aucune transaction pour l'instant… »
/// et « Ajouter une dépense » (→ E08).
class RecentTransactionsCard extends ConsumerWidget {
  const RecentTransactionsCard({
    required this.onOpen,
    required this.onSeeAll,
    required this.onAdd,
    super.key,
  });

  final ValueChanged<String> onOpen;
  final VoidCallback onSeeAll;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final recent = ref.watch(_recentProvider).value;
    final categories = ref.watch(categoriesByIdProvider).value;
    final today = ref.watch(todayProvider).value;
    if (recent == null || categories == null || today == null) {
      return const SizedBox.shrink();
    }
    return PdgCard(
      // 18 dp au-dessus du titre dans le prototype : l'en-tête de 44 dp en
      // fournit déjà 12.
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PdgSectionHeader(
            title: l10n.dashboardRecent,
            actionLabel: l10n.dashboardSeeAll,
            onAction: onSeeAll,
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 20),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 250),
                    child: Text(
                      l10n.dashboardRecentEmpty,
                      textAlign: TextAlign.center,
                      style: t.subtle.copyWith(height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PdgPressable(
                    onPressed: onAdd,
                    semanticLabel: l10n.dashboardAddExpense,
                    child: SizedBox(
                      height: PdgSize.touchMin,
                      child: Center(
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.chipBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l10n.dashboardAddExpense,
                            style: t.text(
                              PdgTextSize.s14,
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
            )
          else
            for (final (i, transaction) in recent.indexed)
              _row(context, transaction, categories, labels, today, i > 0),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    Transaction transaction,
    Map<String, Category> categories,
    DateLabels labels,
    CivilDate today,
    bool divider,
  ) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final category = categories[transaction.categoryId];
    return PdgTransactionRow(
      icon: category?.icon ?? PdgCategoryIcon.other,
      color: category?.color(c) ?? c.categoryRest,
      title: transaction.title(l10n, category),
      subtitle: l10n.rowSubtitle(
        categoryLabelWithState(l10n, category),
        labels.shortDay(transaction.occurredOn, today: today),
      ),
      amount: transaction.signedNumber(),
      semanticAmount: transaction.spokenAmount(l10n),
      isIncome: transaction.type == FlowType.income,
      divider: divider,
      onPressed: () => onOpen(transaction.id),
    );
  }
}

/// « Où va votre argent » de E05 : barre empilée des 4 premières catégories
/// de dépense de la période et « Autres (n) », légende avec les parts ;
/// « Analyser » (→ E14). Sans dépense : piste neutre et « La répartition
/// apparaîtra dès votre première dépense. ». Devise principale seulement
/// (N-01).
class SpendingSplitCard extends ConsumerWidget {
  const SpendingSplitCard({
    required this.period,
    required this.onAnalyse,
    super.key,
  });

  final PeriodKind period;
  final VoidCallback onAnalyse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final byCurrency = ref.watch(_expensesByCategoryProvider(period)).value;
    final currency = ref.watch(mainCurrencyProvider).value;
    final categories = ref.watch(categoriesByIdProvider).value;
    if (byCurrency == null || currency == null || categories == null) {
      return const SizedBox.shrink();
    }
    final split = spendingSplit(byCurrency[currency] ?? const {});

    String label(SpendingShare share) => share.isOthers
        ? l10n.dashboardSplitOthers(share.othersCount)
        : categories[share.categoryId]?.label(l10n) ?? '';
    Color color(SpendingShare share) => share.isOthers
        ? c.categoryRest
        : categories[share.categoryId]?.color(c) ?? c.categoryRest;

    return PdgCard(
      // Voir [RecentTransactionsCard] pour la marge du haut.
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PdgSectionHeader(
            title: l10n.dashboardSplitTitle,
            actionLabel: l10n.dashboardAnalyse,
            onAction: onAnalyse,
          ),
          const SizedBox(height: 2),
          PdgStackedBar(
            segments: [
              for (final share in split)
                (share.amount.minor.toDouble(), color(share)),
            ],
            semanticLabel: split.isEmpty
                ? l10n.dashboardSplitEmpty
                : l10n.dashboardSplitBar(
                    [
                      for (final share in split)
                        '${label(share)} ${l10n.budgetPercent('${share.percent}')}',
                    ].join(', '),
                  ),
          ),
          const SizedBox(height: 14),
          if (split.isEmpty)
            Text(l10n.dashboardSplitEmpty, style: t.subtle)
          else
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 16) / 2;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    children: [
                      for (final share in split)
                        SizedBox(
                          width: width,
                          child: PdgLegendItem(
                            color: color(share),
                            label: label(share),
                            value: l10n.budgetPercent('${share.percent}'),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
