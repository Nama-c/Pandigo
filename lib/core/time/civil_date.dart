import 'package:clock/clock.dart';
import 'package:meta/meta.dart';

/// Jour civil local, sans heure ni fuseau (ADR-0008).
///
/// C'est le jour vu par l'utilisateur : une dépense de 23 h 30 reste sur son
/// jour, donc dans sa période de budget, même après un changement de fuseau.
/// Stocké en base sous la forme `AAAA-MM-JJ`. Les calculs passent par l'UTC,
/// où aucun jour ne dure 23 ou 25 heures.
@immutable
final class CivilDate implements Comparable<CivilDate> {
  /// Le jour [day] du mois [month] de [year] ; lève une [ArgumentError] si ce
  /// jour n'existe pas (31 avril, 29 février d'une année non bissextile).
  factory CivilDate(int year, int month, int day) {
    final utc = DateTime.utc(year, month, day);
    if (utc.year != year || utc.month != month || utc.day != day) {
      throw ArgumentError('jour inexistant : $year-$month-$day');
    }
    return CivilDate._(year, month, day);
  }

  const CivilDate._(this.year, this.month, this.day);

  /// Jour civil local de [dateTime], converti d'abord en heure locale.
  factory CivilDate.fromDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return CivilDate._(local.year, local.month, local.day);
  }

  /// Jour courant selon [clock], à l'heure locale de l'appareil.
  factory CivilDate.today(Clock clock) => CivilDate.fromDateTime(clock.now());

  /// Lit un jour `AAAA-MM-JJ` ; lève une [FormatException] sinon.
  factory CivilDate.parse(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) throw FormatException('jour attendu AAAA-MM-JJ', iso);
    try {
      return CivilDate(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
    } on ArgumentError {
      throw FormatException('jour inexistant', iso);
    }
  }

  static final _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  factory CivilDate._fromUtc(DateTime utc) =>
      CivilDate._(utc.year, utc.month, utc.day);

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// Jour de la semaine, de 1 (lundi) à 7 (dimanche), comme [DateTime.weekday].
  int get weekday => _utc.weekday;

  /// Nombre de jours du mois de ce jour.
  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  /// Ce jour décalé de [days] jours, dans un sens ou dans l'autre.
  CivilDate addDays(int days) =>
      CivilDate._fromUtc(DateTime.utc(year, month, day + days));

  /// Nombre de jours de ce jour à [other] : positif si [other] est après.
  int daysUntil(CivilDate other) => other._utc.difference(_utc).inDays;

  /// Premier jour du mois.
  CivilDate get firstOfMonth => CivilDate._(year, month, 1);

  /// Dernier jour du mois.
  CivilDate get lastOfMonth => CivilDate._(year, month, daysInMonth);

  /// Minuit local au début de ce jour.
  DateTime toLocalDateTime() => DateTime(year, month, day);

  bool isBefore(CivilDate other) => compareTo(other) < 0;
  bool isAfter(CivilDate other) => compareTo(other) > 0;

  @override
  int compareTo(CivilDate other) => year != other.year
      ? year.compareTo(other.year)
      : month != other.month
      ? month.compareTo(other.month)
      : day.compareTo(other.day);

  bool operator <(CivilDate other) => compareTo(other) < 0;
  bool operator <=(CivilDate other) => compareTo(other) <= 0;
  bool operator >(CivilDate other) => compareTo(other) > 0;
  bool operator >=(CivilDate other) => compareTo(other) >= 0;

  /// Forme stockée : `AAAA-MM-JJ`.
  String toIso() =>
      '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  @override
  bool operator ==(Object other) =>
      other is CivilDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}

/// Heure locale à la minute, sans jour ni fuseau ; stockée `HH:mm`.
@immutable
final class CivilTime implements Comparable<CivilTime> {
  /// L'heure [hour]:[minute] ; lève une [RangeError] hors de 00:00–23:59.
  CivilTime(this.hour, this.minute) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');
  }

  /// Heure locale de [dateTime], à la minute.
  factory CivilTime.fromDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return CivilTime(local.hour, local.minute);
  }

  /// Lit une heure `HH:mm` ; lève une [FormatException] sinon.
  factory CivilTime.parse(String text) {
    final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(text);
    final hour = match == null ? null : int.parse(match.group(1)!);
    final minute = match == null ? null : int.parse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      throw FormatException('heure attendue HH:mm', text);
    }
    return CivilTime(hour, minute);
  }

  final int hour;
  final int minute;

  @override
  int compareTo(CivilTime other) =>
      (hour * 60 + minute).compareTo(other.hour * 60 + other.minute);

  /// Forme stockée et affichée : `HH:mm` (« 12:40 »).
  String toIso() => '${_two(hour)}:${_two(minute)}';

  @override
  bool operator ==(Object other) =>
      other is CivilTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => toIso();
}

/// Ce que l'horloge sait du jour civil.
extension CivilClock on Clock {
  /// Jour courant, à l'heure locale.
  CivilDate today() => CivilDate.today(this);

  /// Durée jusqu'au prochain minuit local : le fournisseur du jour courant
  /// réémet à cette échéance (ARCHITECTURE.md §5).
  Duration untilNextDay() {
    final now = this.now();
    final tomorrow = CivilDate.fromDateTime(now).addDays(1).toLocalDateTime();
    return tomorrow.difference(now);
  }
}

String _two(int value) => value.toString().padLeft(2, '0');
