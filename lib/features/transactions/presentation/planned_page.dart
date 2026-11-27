import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/transaction.dart';
import 'history_view.dart';
import 'transaction_labels.dart';
import 'transactions_page.dart';

/// Opérations à venir (D-65, non dessiné) : les transactions datées après
/// aujourd'hui, par jour croissant, avec l'explication de leur statut. Une
/// ligne ouvre le détail (E07), où elle se modifie ou se supprime. Elles
/// deviennent réalisées seules à leur date (ADR-0008).
class PlannedPage extends ConsumerWidget {
  const PlannedPage({required this.onOpen, super.key});

  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final insets = MediaQuery.paddingOf(context);
    final today = ref.watch(todayProvider).value;
    final planned = ref.watch(plannedProvider).value;
    final categories = ref.watch(categoriesByIdProvider).value ?? const {};

    // Par jour, dans l'ordre croissant des dates.
    final days = <HistoryDay>[];
    for (final transaction in planned ?? const <Transaction>[]) {
      if (days.isEmpty || days.last.date != transaction.occurredOn) {
        days.add(HistoryDay(transaction.occurredOn, [transaction]));
      } else {
        days.last.transactions.add(transaction);
      }
    }

    final items = <Widget>[
      SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.detailBack,
            strokeWidth: 2.2,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      Semantics(
        header: true,
        child: Text(l10n.plannedTitle, style: t.titleLarge),
      ),
      Container(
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
                l10n.plannedInfo,
                style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
              ),
            ),
          ],
        ),
      ),
      if (planned != null && planned.isEmpty)
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Text(
            l10n.plannedEmpty,
            textAlign: TextAlign.center,
            style: t.subtle.copyWith(height: 1.5),
          ),
        ),
      if (today != null)
        for (final day in days)
          HistoryDayGroup(
            day: day,
            label: labels.dayHeader(day.date, today: today),
            categories: categories,
            onOpen: onOpen,
          ),
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            context.pdgGutter,
            insets.top + 10,
            context.pdgGutter,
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
