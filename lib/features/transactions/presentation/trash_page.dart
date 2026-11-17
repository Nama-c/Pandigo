import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/retention.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'transaction_labels.dart';
import 'trash_sheets.dart';

/// Corbeille (D-27) : les transactions supprimées depuis moins de 30 jours,
/// à restaurer une par une ou toutes ; « Vider » les efface définitivement
/// après confirmation.
class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
    String title,
  ) async {
    final l10n = AppLocalizations.of(context);
    final today = ref.read(clockProvider).today();
    final result = await ref
        .read(transactionRepositoryProvider)
        .restore(transaction.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        final date = DateLabels(
          l10n,
        ).dayMonth(transaction.occurredOn, today: today);
        PdgToast.show(
          context,
          l10n.toastRestored(title, date),
          aboveTabBar: false,
        );
      case Err():
        _failed(context);
    }
  }

  Future<void> _restoreAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final count = await ref.read(transactionRepositoryProvider).restoreAll();
    if (!context.mounted || count == 0) return;
    PdgToast.show(context, l10n.toastRestoredAll(count), aboveTabBar: false);
  }

  Future<void> _empty(BuildContext context, WidgetRef ref, int count) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showEmptyTrashSheet(context, count: count);
    if (confirmed != true || !context.mounted) return;
    final removed = await ref.read(transactionRepositoryProvider).emptyTrash();
    if (!context.mounted) return;
    PdgToast.show(
      context,
      l10n.toastTrashEmptied(removed),
      tone: PdgToastTone.neutral,
      aboveTabBar: false,
    );
  }

  void _failed(BuildContext context) => PdgToast.show(
    context,
    AppLocalizations.of(context).toastActionFailed,
    tone: PdgToastTone.over,
    aboveTabBar: false,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final trash = ref.watch(trashProvider).value;
    final categories = ref.watch(categoriesByIdProvider).value ?? const {};
    final today = ref.watch(clockProvider).today();
    final count = trash?.length ?? 0;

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
          const Spacer(),
          if (count > 0)
            PdgPressable(
              onPressed: () => _empty(context, ref, count),
              semanticLabel: l10n.trashEmptyAction,
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Center(
                    child: Text(
                      l10n.trashEmptyAction,
                      style: t.text(
                        PdgTextSize.s15,
                        weight: 600,
                        color: c.statusOverText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final info = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: c.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: PdgIcon(PdgUiIcon.info, size: 18, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.trashInfo,
              style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
            ),
          ),
        ],
      ),
    );

    final items = <Widget>[
      header,
      Semantics(
        header: true,
        child: Text(l10n.trashTitle, style: t.titleLarge),
      ),
      info,
      if (trash != null && trash.isEmpty)
        Padding(padding: const EdgeInsets.only(top: 8), child: _EmptyTrash()),
      if (trash != null && trash.isNotEmpty) ...[
        _ListHeader(count: count, trash: trash),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              for (final (i, transaction) in trash.indexed)
                _TrashRow(
                  transaction: transaction,
                  category: categories[transaction.categoryId],
                  today: today,
                  divider: i > 0,
                  onRestore: (title) =>
                      _restore(context, ref, transaction, title),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: PdgButton(
            variant: PdgButtonVariant.secondary,
            label: l10n.trashRestoreAll,
            onPressed: () => _restoreAll(context, ref),
          ),
        ),
      ],
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            PdgSpace.screenGutter,
            insets.top + 10,
            PdgSpace.screenGutter,
            insets.bottom + 40,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => items[i],
        ),
      ),
    );
  }
}

/// « N transactions supprimées » et le total signé, par devise.
class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.count, required this.trash});

  final int count;
  final List<Transaction> trash;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final totals = Money.totalsByCurrency(trash.map((tx) => tx.signedAmount));
    final total = totals.values
        .map((amount) => formatAmount(amount, sign: AmountSign.always).text)
        .join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              l10n.trashCount(count).toUpperCase(),
              style: t.overline,
            ),
          ),
          Text(
            l10n.trashTotal(total),
            style: t.text(PdgTextSize.s12, tabular: true, color: c.text3),
          ),
        ],
      ),
    );
  }
}

/// Ligne de la corbeille : hauteur 76 au moins, pastille à 85 %, titre,
/// « Dépense · Transport · sam. 14 nov. », date de suppression et délai
/// avant l'effacement (D-28) en 12 `text4` ; montant 15/600 et
/// « Restaurer » (32, rayon 9, `chipBg` / `chipFg` 12/600, icône de 13).
class _TrashRow extends StatelessWidget {
  const _TrashRow({
    required this.transaction,
    required this.category,
    required this.today,
    required this.divider,
    required this.onRestore,
  });

  final Transaction transaction;
  final Category? category;
  final CivilDate today;
  final bool divider;
  final ValueChanged<String> onRestore;

  String _deleted(AppLocalizations l10n, DateLabels labels) {
    final deletedAt = transaction.deletedAt!.toLocal();
    final day = CivilDate.fromDateTime(deletedAt);
    final time = CivilTime.fromDateTime(deletedAt).toIso();
    final deleted = day == today
        ? l10n.trashDeletedToday(time)
        : day == today.addDays(-1)
        ? l10n.trashDeletedYesterday(time)
        : l10n.trashDeletedOn(
            labels.weekdayDate(day, today: today, lowercase: true),
          );
    final left = l10n.trashDaysLeft(trashDaysLeft(deletedAt, today));
    return l10n.trashDeletedLine(deleted, left);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final title = transaction.title(l10n, category);
    final isIncome = transaction.type == FlowType.income;
    final subtitle = l10n.trashRowSubtitle(
      isIncome ? l10n.typeIncome : l10n.typeExpense,
      category?.label(l10n) ?? '',
      labels.weekdayDate(transaction.occurredOn, today: today, lowercase: true),
    );
    final deleted = _deleted(l10n, labels);
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: divider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            )
          : null,
      child: Row(
        children: [
          Opacity(
            opacity: 0.85,
            child: PdgCategoryBadge(
              icon: category?.icon ?? PdgCategoryIcon.other,
              color: category?.color(c) ?? c.categoryRest,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.body,
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: t.subtle),
                  const SizedBox(height: 2),
                  Text(deleted, style: t.text(PdgTextSize.s12, color: c.text4)),
                  Semantics(
                    label: transaction.spokenAmount(l10n),
                    child: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ExcludeSemantics(
                child: Text(
                  transaction.signedNumber(),
                  style: t.display(
                    PdgDisplaySize.s15,
                    weight: 600,
                    tabular: true,
                    color: isIncome ? c.income : c.text,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PdgPressable(
                onPressed: () => onRestore(title),
                semanticLabel: l10n.trashRestoreItem(title),
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: c.chipBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PdgIcon(
                        PdgUiIcon.rotateCcw,
                        size: 13,
                        strokeWidth: 2.4,
                        color: c.chipFg,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.trashRestore,
                        style: t.text(
                          PdgTextSize.s12,
                          weight: 600,
                          color: c.chipFg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Corbeille vide : carte 36 / 24, pastille de 56 `surface2` / `text3`,
/// titre 18/600, texte `subtle`.
class _EmptyTrash extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(18),
            ),
            child: PdgIcon(PdgUiIcon.trash, size: 26, color: c.text3),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              l10n.trashEmptyTitle,
              textAlign: TextAlign.center,
              style: t.display(PdgDisplaySize.s18, weight: 600),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              l10n.trashEmptyBody,
              textAlign: TextAlign.center,
              style: t.subtle.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
