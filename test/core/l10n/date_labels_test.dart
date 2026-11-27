import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pandigo/core/l10n/date_labels.dart';
import 'package:pandigo/core/l10n/generated/app_localizations_fr.dart';
import 'package:pandigo/core/time/period.dart';

void main() {
  late DateLabels labels;
  final today = CivilDate(2026, 11, 14);

  setUpAll(() async {
    await initializeDateFormatting('fr');
    labels = DateLabels(AppLocalizationsFr());
  });

  group('en-têtes de jour (§7.9)', () {
    test('aujourd\'hui, hier, autre jour', () {
      expect(
        labels.dayHeader(today, today: today),
        'Aujourd’hui · sam. 14 nov.',
      );
      expect(
        labels.dayHeader(CivilDate(2026, 11, 13), today: today),
        'Hier · ven. 13 nov.',
      );
      expect(
        labels.dayHeader(CivilDate(2026, 11, 12), today: today),
        'Jeu. 12 nov.',
      );
    });

    test('hier à travers un changement de mois', () {
      expect(
        labels.dayHeader(
          CivilDate(2026, 11, 30),
          today: CivilDate(2026, 12, 1),
        ),
        'Hier · lun. 30 nov.',
      );
    });

    test('année ajoutée hors de l\'année courante (proposition)', () {
      expect(
        labels.dayHeader(CivilDate(2025, 11, 13), today: today),
        'Jeu. 13 nov. 2025',
      );
      expect(
        labels.dayHeader(CivilDate(2027, 1, 4), today: today),
        'Lun. 4 janv. 2027',
      );
    });

    test('jour court des lignes', () {
      expect(labels.shortDay(today, today: today), 'Aujourd’hui');
      expect(labels.shortDay(CivilDate(2026, 11, 13), today: today), 'Hier');
      expect(labels.shortDay(CivilDate(2026, 11, 12), today: today), '12 nov.');
      expect(
        labels.shortDay(CivilDate(2025, 6, 1), today: today),
        '1 juin 2025',
      );
    });
  });

  test('détail d\'une transaction', () {
    expect(
      labels.detail(today, CivilTime(12, 40)),
      'Sam. 14 nov. 2026 · 12:40',
    );
  });

  group('périodes', () {
    final week = Period.containing(PeriodKind.weekly, today);
    final month = Period.containing(PeriodKind.monthly, today);

    test('libellés du prototype', () {
      expect(labels.periodShort(month), 'Nov. 2026');
      expect(labels.periodShort(week), '9–15 nov.');
      expect(labels.periodLong(month), 'Novembre 2026');
      expect(labels.periodLong(week), 'Semaine du 9 au 15 nov.');
    });

    test('semaine à cheval sur deux mois (proposition)', () {
      final straddling = Period.containing(
        PeriodKind.weekly,
        CivilDate(2026, 12, 2),
      );
      expect(labels.periodShort(straddling), '30 nov.–6 déc.');
      expect(labels.periodLong(straddling), 'Semaine du 30 nov. au 6 déc.');
    });

    test('mois sans abréviation', () {
      final may = Period.containing(PeriodKind.monthly, CivilDate(2027, 5, 3));
      expect(labels.periodShort(may), 'Mai 2027');
    });
  });

  test('calendrier : titre du mois, initiales, date lue (D-22)', () {
    expect(labels.monthTitle(CivilDate(2026, 11, 1)), 'Novembre 2026');
    expect(labels.weekdayInitials, ['L', 'M', 'M', 'J', 'V', 'S', 'D']);
    expect(labels.spoken(today), 'samedi 14 novembre 2026');
  });

  test('jour avec son jour de la semaine (D-27)', () {
    expect(labels.weekdayDate(today, today: today), 'Sam. 14 nov.');
    expect(
      labels.weekdayDate(
        CivilDate(2026, 11, 11),
        today: today,
        lowercase: true,
      ),
      'mer. 11 nov.',
    );
    expect(
      labels.weekdayDate(CivilDate(2025, 11, 12), today: today),
      'Mer. 12 nov. 2025',
    );
  });

  test('statistiques : mois et jours abrégés, nom du mois (E14)', () {
    expect(
      [for (var m = 6; m <= 11; m++) labels.shortMonth(CivilDate(2026, m, 1))],
      ['juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.'],
    );
    expect(
      [
        for (var d = 9; d <= 15; d++)
          labels.shortWeekday(CivilDate(2026, 11, d)),
      ],
      ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'],
    );
    expect(labels.monthName(CivilDate(2026, 10, 1)), 'octobre');
    expect(
      labels.monthName(CivilDate(2026, 11, 1), capitalized: true),
      'Novembre',
    );
  });
}
