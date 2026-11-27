import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'history_view.dart';
import 'transaction_labels.dart';
import 'trash_sheets.dart';

/// Historique actif des transactions réalisées : toutes les dates, par jour
/// puis heure décroissants (ADR-0008 : les opérations planifiées n'y sont pas).
final historyProvider = StreamProvider<List<Transaction>>((ref) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref.watch(transactionRepositoryProvider).watchHistory(today: today);
});

/// Opérations planifiées (datées après aujourd'hui), par date croissante
/// (D-65, ADR-0008).
final plannedProvider = StreamProvider<List<Transaction>>((ref) {
  final today = ref.watch(todayProvider).value;
  if (today == null) return const Stream.empty();
  return ref.watch(transactionRepositoryProvider).watchPlanned(today: today);
});

/// Historique des transactions (E06) : recherche, filtres, totaux selon le
/// filtre, groupes par jour. [onOpen] ouvre le détail (E07) ; [onAdd] ouvre
/// la saisie (E08) depuis l'état vide.
class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({
    required this.onOpen,
    required this.onAdd,
    required this.onOpenTrash,
    required this.onOpenPlanned,
    required this.onImport,
    required this.onExport,
    super.key,
  });

  final ValueChanged<String> onOpen;
  final VoidCallback onAdd;

  /// Ouvre la corbeille (D-27).
  final VoidCallback onOpenTrash;

  /// Ouvre les opérations à venir (D-65).
  final VoidCallback onOpenPlanned;

  /// Ouvre l'import d'un fichier (ADR-0020), depuis l'état vide.
  final VoidCallback onImport;

  /// Exporte l'historique en CSV (§3.12, parcours H).
  final VoidCallback onExport;

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  final _search = TextEditingController();
  HistoryFilter _filter = HistoryFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    _search.clear();
    setState(() => _filter = HistoryFilter.all);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final insets = MediaQuery.paddingOf(context);
    final today = ref.watch(todayProvider).value;
    final history = ref.watch(historyProvider).value;
    final categories = ref.watch(categoriesByIdProvider).value ?? const {};
    final planned = ref.watch(plannedProvider).value ?? const <Transaction>[];

    final view = buildHistory(
      history ?? const [],
      filter: _filter,
      query: _search.text,
      categoryName: (id) => categories[id]?.label(l10n),
    );

    final header = <Widget>[
      PdgLargeTitle(
        title: l10n.transactionsTitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TrashButton(
              count: ref.watch(trashProvider).value?.length ?? 0,
              onPressed: widget.onOpenTrash,
            ),
            const SizedBox(width: 8),
            PdgIconButton(
              icon: PdgUiIcon.download,
              semanticLabel: l10n.historyExport,
              iconColor: c.text2,
              onPressed: widget.onExport,
            ),
          ],
        ),
      ),
      PdgSearchField(
        controller: _search,
        hint: l10n.historySearchHint,
        semanticLabel: l10n.historySearch,
        onChanged: (_) => setState(() {}),
      ),
      Semantics(
        label: l10n.historyFilterGroup,
        container: true,
        explicitChildNodes: true,
        child: Row(
          children: [
            for (final (filter, label) in [
              (HistoryFilter.all, l10n.historyFilterAll),
              (HistoryFilter.expense, l10n.historyFilterExpense),
              (HistoryFilter.income, l10n.historyFilterIncome),
            ]) ...[
              if (filter != HistoryFilter.all) const SizedBox(width: 8),
              PdgChip(
                label: label,
                selected: _filter == filter,
                onPressed: () => setState(() => _filter = filter),
              ),
            ],
          ],
        ),
      ),
      // Opérations planifiées : à part, en tête (D-65).
      if (planned.isNotEmpty && today != null)
        _PlannedLine(
          planned: planned,
          today: today,
          onPressed: widget.onOpenPlanned,
        ),
      if (history != null && !view.isEmpty) _summary(context, view),
    ];

    final body = <Widget>[
      if (history != null && view.isEmpty)
        PdgEmptyState(
          icon: PdgUiIcon.list,
          title: l10n.historyEmptyTitle,
          body: l10n.historyEmptyBody,
          actionLabel: l10n.historyEmptyAction,
          onAction: widget.onAdd,
          secondaryLabel: l10n.historyImport,
          onSecondary: widget.onImport,
        ),
      if (view.hasNoResult) _NoResult(onReset: _reset),
      if (today != null)
        for (final day in view.days)
          HistoryDayGroup(
            day: day,
            label: labels.dayHeader(day.date, today: today),
            categories: categories,
            onOpen: widget.onOpen,
          ),
    ];

    final items = [...header, ...body];
    return ColoredBox(
      color: c.bg,
      child: Padding(
        padding: EdgeInsets.only(top: insets.top),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: DefaultTextStyle(
            style: t.body,
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                context.pdgGutter,
                10,
                context.pdgGutter,
                insets.bottom + PdgScaffold.bottomWithTabBar,
              ),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => items[i],
            ),
          ),
        ),
      ),
    );
  }

  /// « N opérations » et les totaux du filtre : les deux pour « Tout », le
  /// sortant pour « Dépenses », l'entrant pour « Revenus » **[V]**.
  Widget _summary(BuildContext context, HistoryView view) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final style = t.display(PdgDisplaySize.s14, weight: 600, tabular: true);
    final several = view.totals.length > 1;
    final totals = view.totals.isEmpty
        ? {Currency.defaultCurrency: FlowTotals.zero(Currency.defaultCurrency)}
        : view.totals;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(l10n.historyCount(view.count), style: t.subtle)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final entry in totals.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_filter != HistoryFilter.expense)
                      Text(
                        '+${unsignedTotal(entry.income, withSuffix: several)}',
                        style: style.copyWith(color: c.income),
                      ),
                    if (_filter == HistoryFilter.all) const SizedBox(width: 12),
                    if (_filter != HistoryFilter.income)
                      Text(
                        '$minusSign'
                        '${unsignedTotal(entry.expense, withSuffix: several)}',
                        style: style.copyWith(color: c.text),
                      ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un jour : en-tête avec le solde net, puis la carte de ses lignes (E06 et
/// opérations à venir, D-65).
class HistoryDayGroup extends StatelessWidget {
  const HistoryDayGroup({
    required this.day,
    required this.label,
    required this.categories,
    required this.onOpen,
    super.key,
  });

  final HistoryDay day;
  final String label;
  final Map<String, Category> categories;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final net = day.net;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PdgDayHeader(
          label: label,
          net: net.values
              .map((amount) => signedTotal(amount, withSuffix: net.length > 1))
              .join(' · '),
          netPositive: net.values.every((amount) => amount.isPositive),
        ),
        const SizedBox(height: 8),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              for (final (i, transaction) in day.transactions.indexed)
                _row(context, c, l10n, transaction, divider: i > 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    PdgColors c,
    AppLocalizations l10n,
    Transaction transaction, {
    required bool divider,
  }) {
    final category = categories[transaction.categoryId];
    return PdgTransactionRow(
      icon: category?.icon ?? PdgCategoryIcon.other,
      color: category?.color(c) ?? c.categoryRest,
      title: transaction.title(l10n, category),
      subtitle: l10n.rowSubtitle(
        categoryLabelWithState(l10n, category),
        transaction.occurredTime.toIso(),
      ),
      amount: transaction.signedNumber(),
      semanticAmount: transaction.spokenAmount(l10n),
      isIncome: transaction.type == FlowType.income,
      divider: divider,
      onPressed: () => onOpen(transaction.id),
    );
  }
}

/// Ligne « À venir » en tête de E06 (D-65, non dessinée) : carte touchable,
/// « À venir », « 2 opérations · prochaine : 20 nov. », chevron.
class _PlannedLine extends StatelessWidget {
  const _PlannedLine({
    required this.planned,
    required this.today,
    required this.onPressed,
  });

  final List<Transaction> planned;
  final CivilDate today;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final next = DateLabels(
      l10n,
    ).shortDay(planned.first.occurredOn, today: today);
    final subtitle = l10n.plannedLineSub(planned.length, next);
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: '${l10n.plannedTitle}, $subtitle',
      child: PdgCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.chipBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: PdgIcon(PdgUiIcon.list, size: 18, color: c.chipFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.plannedTitle,
                    style: t.text(PdgTextSize.s15, weight: 600),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: t.subtle),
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

/// Aucun résultat pour la recherche ou le filtre : carte 32 / 20, loupe de
/// 28, titre 15/600, bouton « Réinitialiser » de 40 en `surface2`.
class _NoResult extends StatelessWidget {
  const _NoResult({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        children: [
          PdgIcon(PdgUiIcon.search, size: 28, color: c.text3),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            header: true,
            child: Text(
              l10n.historyNoResultTitle,
              textAlign: TextAlign.center,
              style: t.text(PdgTextSize.s15, weight: 600),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.historyNoResultBody,
            textAlign: TextAlign.center,
            style: t.subtle,
          ),
          const SizedBox(height: 14),
          PdgPressable(
            onPressed: onReset,
            semanticLabel: l10n.historyReset,
            child: Container(
              height: 44,
              alignment: Alignment.center,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.historyReset,
                  style: t.text(PdgTextSize.s14, weight: 600, color: c.text),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton de la corbeille (D-27) : bouton icône avec, s'il y a des
/// transactions supprimées, une pastille de compte `primary` de 18 (texte
/// blanc 11/600) décalée de 4 dp en haut à droite.
class _TrashButton extends StatelessWidget {
  const _TrashButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PdgIconButton(
          icon: PdgUiIcon.trash,
          semanticLabel: count > 0
              ? l10n.trashOpenCount(count)
              : l10n.trashOpen,
          iconColor: c.text2,
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$count',
                    style: t.text(
                      PdgTextSize.s11,
                      weight: 600,
                      color: c.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
