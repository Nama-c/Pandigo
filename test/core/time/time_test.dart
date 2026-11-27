import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/retention.dart';

void main() {
  // Jour de référence du prototype : samedi 14 novembre 2026.
  final saturday = CivilDate(2026, 11, 14);

  group('CivilDate', () {
    test('refuse un jour inexistant', () {
      expect(() => CivilDate(2026, 2, 29), throwsArgumentError);
      expect(() => CivilDate(2026, 4, 31), throwsArgumentError);
      expect(() => CivilDate(2026, 13, 1), throwsArgumentError);
      expect(CivilDate(2028, 2, 29).day, 29);
    });

    test('aller-retour AAAA-MM-JJ', () {
      expect(saturday.toIso(), '2026-11-14');
      expect(CivilDate.parse('2026-01-05'), CivilDate(2026, 1, 5));
      for (final bad in ['2026-1-5', '2026-02-30', '14/11/2026', '']) {
        expect(() => CivilDate.parse(bad), throwsFormatException, reason: bad);
      }
    });

    test('jour de la semaine, lundi = 1', () {
      expect(saturday.weekday, DateTime.saturday);
      expect(CivilDate(2026, 11, 9).weekday, DateTime.monday);
    });

    test('décalages à travers les mois et les années', () {
      expect(saturday.addDays(17), CivilDate(2026, 12, 1));
      expect(CivilDate(2026, 12, 31).addDays(1), CivilDate(2027, 1, 1));
      expect(CivilDate(2028, 3, 1).addDays(-1), CivilDate(2028, 2, 29));
      expect(CivilDate(2026, 1, 1).daysUntil(CivilDate(2026, 12, 31)), 364);
      expect(saturday.daysUntil(CivilDate(2026, 11, 13)), -1);
    });

    test('changement d\'heure : un jour reste un jour', () {
      // Passages à l'heure d'été et d'hiver en Europe en 2026.
      expect(CivilDate(2026, 3, 28).addDays(2), CivilDate(2026, 3, 30));
      expect(CivilDate(2026, 10, 24).daysUntil(CivilDate(2026, 10, 26)), 2);
    });

    test('ordre', () {
      expect(saturday.isAfter(CivilDate(2026, 11, 13)), isTrue);
      expect(CivilDate(2025, 12, 31) < CivilDate(2026, 1, 1), isTrue);
      expect(saturday.compareTo(CivilDate(2026, 11, 14)), 0);
    });

    test('jour civil local d\'un instant', () {
      expect(CivilDate.fromDateTime(DateTime(2026, 11, 14, 23, 59)), saturday);
      expect(
        CivilDate.fromDateTime(DateTime(2026, 11, 15)),
        CivilDate(2026, 11, 15),
      );
    });
  });

  group('horloge', () {
    test('jour courant et passage de minuit', () {
      final before = Clock.fixed(DateTime(2026, 11, 14, 23, 59, 59));
      final after = Clock.fixed(DateTime(2026, 11, 15, 0, 0, 0));
      expect(before.today(), saturday);
      expect(after.today(), CivilDate(2026, 11, 15));
      expect(before.untilNextDay(), const Duration(seconds: 1));
      expect(after.untilNextDay(), const Duration(days: 1));
    });

    test('l\'horloge globale du paquet clock est remplaçable', () {
      withClock(Clock.fixed(DateTime(2026, 11, 14, 12, 40)), () {
        expect(clock.today(), saturday);
      });
    });
  });

  group('CivilTime', () {
    test('aller-retour HH:mm', () {
      expect(CivilTime(12, 40).toIso(), '12:40');
      expect(CivilTime(7, 5).toIso(), '07:05');
      expect(CivilTime.parse('23:59'), CivilTime(23, 59));
      for (final bad in ['24:00', '12:60', '7:05', '12h40']) {
        expect(() => CivilTime.parse(bad), throwsFormatException, reason: bad);
      }
      expect(() => CivilTime(24, 0), throwsRangeError);
    });

    test('ordre', () {
      expect(CivilTime(9, 30).compareTo(CivilTime(10, 0)), lessThan(0));
    });
  });

  group('périodes', () {
    test('semaine du lundi au dimanche', () {
      final week = Period.containing(PeriodKind.weekly, saturday);
      expect(week.start, CivilDate(2026, 11, 9));
      expect(week.end, CivilDate(2026, 11, 15));
      expect(week.lengthInDays, 7);
      expect(week.days.first.weekday, DateTime.monday);
      expect(week.days.last.weekday, DateTime.sunday);
    });

    test('le lundi et le dimanche appartiennent à leur semaine', () {
      final monday = CivilDate(2026, 11, 9);
      final sunday = CivilDate(2026, 11, 15);
      expect(Period.containing(PeriodKind.weekly, monday).start, monday);
      expect(Period.containing(PeriodKind.weekly, sunday).start, monday);
      expect(
        Period.containing(PeriodKind.weekly, sunday.addDays(1)).start,
        sunday.addDays(1),
      );
    });

    test('semaine à cheval sur deux mois et sur deux années', () {
      final week = Period.containing(PeriodKind.weekly, CivilDate(2026, 12, 1));
      expect(week.start, CivilDate(2026, 11, 30));
      expect(week.end, CivilDate(2026, 12, 6));
      final newYear = Period.containing(
        PeriodKind.weekly,
        CivilDate(2027, 1, 1),
      );
      expect(newYear.start, CivilDate(2026, 12, 28));
      expect(newYear.end, CivilDate(2027, 1, 3));
    });

    test('mois civil, fin de mois et années bissextiles', () {
      final november = Period.containing(PeriodKind.monthly, saturday);
      expect(november.start, CivilDate(2026, 11, 1));
      expect(november.end, CivilDate(2026, 11, 30));
      expect(november.lengthInDays, 30);
      expect(
        Period.containing(PeriodKind.monthly, CivilDate(2026, 2, 10)).end,
        CivilDate(2026, 2, 28),
      );
      expect(
        Period.containing(PeriodKind.monthly, CivilDate(2028, 2, 10)).end,
        CivilDate(2028, 2, 29),
      );
      expect(
        Period.containing(PeriodKind.monthly, CivilDate(2026, 12, 31)).end,
        CivilDate(2026, 12, 31),
      );
    });

    test('périodes précédente et suivante', () {
      final january = Period.containing(
        PeriodKind.monthly,
        CivilDate(2027, 1, 15),
      );
      expect(january.previous.start, CivilDate(2026, 12, 1));
      expect(january.next.end, CivilDate(2027, 2, 28));
      final week = Period.containing(PeriodKind.weekly, saturday);
      expect(week.previous.start, CivilDate(2026, 11, 2));
      expect(week.next.start, CivilDate(2026, 11, 16));
    });

    test('appartenance, bornes comprises', () {
      final november = Period.containing(PeriodKind.monthly, saturday);
      expect(november.contains(CivilDate(2026, 11, 1)), isTrue);
      expect(november.contains(CivilDate(2026, 11, 30)), isTrue);
      expect(november.contains(CivilDate(2026, 12, 1)), isFalse);
      expect(november.contains(CivilDate(2026, 10, 31)), isFalse);
    });

    test('jours restants, comme le prototype au 14 novembre 2026', () {
      final month = Period.containing(PeriodKind.monthly, saturday);
      final week = Period.containing(PeriodKind.weekly, saturday);
      expect(month.daysRemaining(saturday), 16);
      expect(week.daysRemaining(saturday), 1);
      expect(week.daysRemaining(week.end), 0);
      expect(week.daysRemaining(week.end.addDays(3)), 0);
      expect(week.daysRemaining(week.start.addDays(-1)), 7);
    });

    test('repère du jour : part écoulée à la fin du jour (E12)', () {
      final month = Period.containing(PeriodKind.monthly, saturday);
      final week = Period.containing(PeriodKind.weekly, saturday);
      expect(month.elapsedFraction(saturday), closeTo(0.467, 0.001));
      expect(week.elapsedFraction(saturday), closeTo(0.857, 0.001));
      expect(week.elapsedFraction(week.start), closeTo(1 / 7, 1e-9));
      expect(week.elapsedFraction(week.end), 1);
      expect(week.elapsedFraction(week.start.addDays(-1)), 0);
      expect(week.elapsedFraction(week.end.addDays(1)), 1);
    });

    test('égalité', () {
      expect(
        Period.containing(PeriodKind.weekly, saturday),
        Period.containing(PeriodKind.weekly, CivilDate(2026, 11, 10)),
      );
      expect(
        Period.containing(PeriodKind.weekly, CivilDate(2026, 11, 2)),
        isNot(Period.containing(PeriodKind.monthly, CivilDate(2026, 11, 2))),
      );
    });
  });

  test('corbeille : jours restants avant l\'effacement (D-28)', () {
    final deleted = DateTime(2026, 11, 14, 9, 41);
    expect(trashRetention, const Duration(days: 30));
    expect(trashDaysLeft(deleted, saturday), 30);
    expect(trashDaysLeft(deleted, CivilDate(2026, 12, 13)), 1);
    expect(trashDaysLeft(deleted, CivilDate(2026, 12, 14)), 0);
    expect(trashDaysLeft(deleted, CivilDate(2027, 1, 5)), 0);
  });
}
