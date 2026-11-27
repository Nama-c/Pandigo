import 'package:intl/intl.dart';

import '../time/period.dart';
import 'generated/app_localizations.dart';

/// Formats de date de la spécification (§7.9), en français.
///
/// Les abréviations (« sam. », « nov. ») viennent des données de `intl`,
/// chargées par `GlobalMaterialLocalizations` dans l'application et par
/// `initializeDateFormatting('fr')` dans les tests.
final class DateLabels {
  DateLabels(this._l10n, {String locale = 'fr'})
    : _weekdayDayMonth = DateFormat('EEE d MMM', locale),
      _weekdayDayMonthYear = DateFormat('EEE d MMM y', locale),
      _dayMonth = DateFormat('d MMM', locale),
      _dayMonthYear = DateFormat('d MMM y', locale),
      _monthYear = DateFormat('MMMM y', locale),
      _shortMonthYear = DateFormat('MMM y', locale),
      _weekdayInitial = DateFormat('EEEEE', locale),
      _shortMonth = DateFormat('MMM', locale),
      _month = DateFormat('MMMM', locale),
      _shortWeekday = DateFormat('EEE', locale),
      _spoken = DateFormat('EEEE d MMMM y', locale);

  final AppLocalizations _l10n;
  final DateFormat _weekdayDayMonth;
  final DateFormat _weekdayDayMonthYear;
  final DateFormat _dayMonth;
  final DateFormat _dayMonthYear;
  final DateFormat _monthYear;
  final DateFormat _shortMonthYear;
  final DateFormat _weekdayInitial;
  final DateFormat _shortMonth;
  final DateFormat _month;
  final DateFormat _shortWeekday;
  final DateFormat _spoken;

  /// En-tête de jour de l'historique : « Aujourd’hui · sam. 14 nov. »,
  /// « Hier · ven. 13 nov. », « Jeu. 12 nov. ».
  ///
  /// Proposition : l'année est ajoutée hors de l'année courante
  /// (« Jeu. 12 nov. 2025 ») ; le prototype ne montre que novembre 2026.
  String dayHeader(CivilDate date, {required CivilDate today}) {
    final relative = _relative(date, today);
    final format = date.year == today.year
        ? _weekdayDayMonth
        : _weekdayDayMonthYear;
    final text = format.format(date.toLocalDateTime());
    return relative == null
        ? _capitalize(text)
        : _l10n.dateWithRelative(relative, text);
  }

  /// Jour court du sous-titre d'une ligne : « Aujourd’hui », « Hier »,
  /// « 12 nov. » (année ajoutée hors de l'année courante, proposition).
  String shortDay(CivilDate date, {required CivilDate today}) =>
      _relative(date, today) ??
      (date.year == today.year ? _dayMonth : _dayMonthYear).format(
        date.toLocalDateTime(),
      );

  /// Date et heure d'une transaction : « Sam. 14 nov. 2026 · 12:40 ».
  String detail(CivilDate date, CivilTime time) => _l10n.dateWithTime(
    _capitalize(_weekdayDayMonthYear.format(date.toLocalDateTime())),
    time.toIso(),
  );

  /// Libellé court d'une période : « Nov. 2026 », « 9–15 nov. ».
  String periodShort(Period period) => switch (period.kind) {
    PeriodKind.monthly => _capitalize(
      _shortMonthYear.format(period.start.toLocalDateTime()),
    ),
    PeriodKind.weekly => _l10n.weekRangeShort(
      _weekStart(period),
      _dayMonth.format(period.end.toLocalDateTime()),
    ),
  };

  /// Libellé long d'une période : « Novembre 2026 »,
  /// « Semaine du 9 au 15 nov. ».
  String periodLong(Period period) => switch (period.kind) {
    PeriodKind.monthly => _capitalize(
      _monthYear.format(period.start.toLocalDateTime()),
    ),
    PeriodKind.weekly => _l10n.weekRangeLong(
      _weekStart(period),
      _dayMonth.format(period.end.toLocalDateTime()),
    ),
  };

  /// Jour et mois : « 14 nov. » (année ajoutée hors de l'année courante).
  String dayMonth(CivilDate date, {required CivilDate today}) =>
      (date.year == today.year ? _dayMonth : _dayMonthYear).format(
        date.toLocalDateTime(),
      );

  /// Jour, mois et année : « 14 nov. 2026 » (sous-titre du solde de E05).
  String dayMonthYear(CivilDate date) =>
      _dayMonthYear.format(date.toLocalDateTime());

  /// Jour avec son jour de la semaine : « Sam. 14 nov. » (année ajoutée hors
  /// de l'année courante) ; [lowercase] pour le milieu d'une phrase
  /// (« sam. 14 nov. »).
  String weekdayDate(
    CivilDate date, {
    required CivilDate today,
    bool lowercase = false,
  }) {
    final text =
        (date.year == today.year ? _weekdayDayMonth : _weekdayDayMonthYear)
            .format(date.toLocalDateTime());
    return lowercase ? text : _capitalize(text);
  }

  /// Titre du calendrier (D-22) : « Novembre 2026 ».
  String monthTitle(CivilDate month) =>
      _capitalize(_monthYear.format(month.toLocalDateTime()));

  /// Mois abrégé d'une barre des statistiques : « juin », « sept. »,
  /// « nov. ».
  String shortMonth(CivilDate date) =>
      _shortMonth.format(date.toLocalDateTime());

  /// Jour de la semaine abrégé d'une barre des statistiques : « lun. ».
  String shortWeekday(CivilDate date) =>
      _shortWeekday.format(date.toLocalDateTime());

  /// Nom du mois : « octobre » au milieu d'une phrase, « Octobre » avec
  /// [capitalized].
  String monthName(CivilDate date, {bool capitalized = false}) {
    final text = _month.format(date.toLocalDateTime());
    return capitalized ? _capitalize(text) : text;
  }

  /// Initiales des jours, du lundi au dimanche : « L », « M », « M »…
  List<String> get weekdayInitials => [
    // Le 16 novembre 2026 est un lundi.
    for (var i = 0; i < 7; i++)
      _weekdayInitial.format(DateTime(2026, 11, 16 + i)).toUpperCase(),
  ];

  /// Date en toutes lettres, pour les lecteurs d'écran :
  /// « samedi 14 novembre 2026 ».
  String spoken(CivilDate date) => _spoken.format(date.toLocalDateTime());

  /// Début d'une semaine : le jour seul si elle tient dans un mois (« 9 »),
  /// sinon jour et mois (« 30 nov. », proposition : le prototype ne montre
  /// pas de semaine à cheval sur deux mois).
  String _weekStart(Period period) => period.start.month == period.end.month
      ? '${period.start.day}'
      : _dayMonth.format(period.start.toLocalDateTime());

  String? _relative(CivilDate date, CivilDate today) {
    if (date == today) return _l10n.dateToday;
    if (date == today.addDays(-1)) return _l10n.dateYesterday;
    return null;
  }

  static String _capitalize(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
