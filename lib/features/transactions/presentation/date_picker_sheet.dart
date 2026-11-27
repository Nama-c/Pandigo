import 'package:flutter/widgets.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Ouvre la feuille calendrier (D-22) ; renvoie le jour choisi, ou `null`.
///
/// Toute date passée ou future peut être choisie (v1.1). **Design proposé** :
/// aucun écran du prototype ne le dessine (N-13).
Future<CivilDate?> showDatePickerSheet(
  BuildContext context, {
  required CivilDate selected,
  required CivilDate today,
}) => showPdgSheet<CivilDate>(
  context,
  builder: (context) => _DatePickerSheet(selected: selected, today: today),
);

class _DatePickerSheet extends StatefulWidget {
  const _DatePickerSheet({required this.selected, required this.today});

  final CivilDate selected;
  final CivilDate today;

  @override
  State<_DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<_DatePickerSheet> {
  late CivilDate _month = widget.selected.firstOfMonth;

  void _shift(int months) {
    final index = _month.year * 12 + (_month.month - 1) + months;
    setState(() => _month = CivilDate(index ~/ 12, index % 12 + 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    // Cases vides avant le 1er : la semaine commence le lundi.
    final leading = _month.weekday - 1;
    final days = _month.daysInMonth;
    final cells = <Widget>[
      for (var i = 0; i < leading; i++) const SizedBox(),
      for (var d = 1; d <= days; d++)
        _DayCell(
          date: CivilDate(_month.year, _month.month, d),
          selected: CivilDate(_month.year, _month.month, d) == widget.selected,
          isToday: CivilDate(_month.year, _month.month, d) == widget.today,
          labels: labels,
          l10n: l10n,
        ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }

    return PdgSheet(
      title: l10n.calendarTitle,
      gap: 14,
      children: [
        Row(
          children: [
            PdgIconButton(
              icon: PdgUiIcon.chevronLeft,
              semanticLabel: l10n.calendarPrevious,
              strokeWidth: 2.2,
              onPressed: () => _shift(-1),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  labels.monthTitle(_month),
                  textAlign: TextAlign.center,
                  style: t.display(PdgDisplaySize.s17, weight: 600),
                ),
              ),
            ),
            PdgIconButton(
              icon: PdgUiIcon.chevronRight,
              semanticLabel: l10n.calendarNext,
              strokeWidth: 2.2,
              onPressed: () => _shift(1),
            ),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final initial in labels.weekdayInitials)
                    Expanded(
                      child: Text(
                        initial,
                        textAlign: TextAlign.center,
                        style: t.text(
                          PdgTextSize.s12,
                          weight: 600,
                          color: c.text3,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < cells.length ~/ 7; row++)
              Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(child: cells[row * 7 + col]),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Jour du calendrier : cible de 44, disque de 40 ; choisi en `primary`,
/// aujourd'hui cerclé en `primary`.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.labels,
    required this.l10n,
  });

  final CivilDate date;
  final bool selected;
  final bool isToday;
  final DateLabels labels;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final spoken = labels.spoken(date);
    return PdgPressable(
      onPressed: () => Navigator.of(context).pop(date),
      selected: selected,
      semanticLabel: isToday ? l10n.calendarTodayMark(spoken) : spoken,
      child: SizedBox(
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: PdgMotion.toggle,
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.primary : null,
              shape: BoxShape.circle,
              border: isToday && !selected
                  ? Border.all(color: c.primary, width: 1.5)
                  : null,
            ),
            child: Text(
              '${date.day}',
              style: t
                  .display(
                    PdgDisplaySize.s15,
                    weight: selected || isToday ? 600 : 500,
                    tabular: true,
                    color: selected ? c.onPrimary : c.text,
                  )
                  .copyWith(letterSpacing: 0),
            ),
          ),
        ),
      ),
    );
  }
}
