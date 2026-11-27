import 'package:meta/meta.dart';

import '../../budgets/domain/budget.dart';
import '../../transactions/domain/transaction.dart';

/// Réglages des notifications locales (D-67), propres à l'appareil : tous
/// désactivés par défaut ; l'autorisation du système n'est demandée qu'au
/// premier interrupteur activé.
@immutable
final class NotificationSettings {
  const NotificationSettings({
    this.budget = false,
    this.detection = false,
    this.planned = false,
    this.reminder = false,
    this.reminderHour = defaultReminderHour,
  });

  /// Budget à 80 % puis dépassé (Q-16).
  final bool budget;

  /// Paiement détecté (Android).
  final bool detection;

  /// Opération planifiée du jour, le matin.
  final bool planned;

  /// Rappel de saisie quotidien, le soir.
  final bool reminder;
  final int reminderHour;

  bool get any => budget || detection || planned || reminder;

  NotificationSettings copyWith({
    bool? budget,
    bool? detection,
    bool? planned,
    bool? reminder,
    int? reminderHour,
  }) => NotificationSettings(
    budget: budget ?? this.budget,
    detection: detection ?? this.detection,
    planned: planned ?? this.planned,
    reminder: reminder ?? this.reminder,
    reminderHour: reminderHour ?? this.reminderHour,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      other.budget == budget &&
      other.detection == detection &&
      other.planned == planned &&
      other.reminder == reminder &&
      other.reminderHour == reminderHour;

  @override
  int get hashCode =>
      Object.hash(budget, detection, planned, reminder, reminderHour);
}

/// Heures proposées pour le rappel du soir, et celle par défaut (D-67).
const reminderHours = [19, 20, 21, 22];
const defaultReminderHour = 20;

/// Heure du rappel d'une opération planifiée, le jour même (D-67).
const plannedNoticeHour = 9;

/// Au plus autant d'opérations planifiées programmées à la fois (iOS en
/// garde 64 en tout).
const maxPlannedNotices = 40;

/// Identifiants des notifications : un rappel, une détection, une plage
/// pour les opérations planifiées et une pour les budgets.
abstract final class NoticeIds {
  static const reminder = 1;
  static const detection = 3;
  static const plannedFirst = 2000;
  static const budgetFirst = 5000;
}

/// Opération planifiée à rappeler le matin de sa date (D-67).
typedef PlannedNotice = ({int id, DateTime at, Transaction transaction});

/// Rappels des opérations planifiées [planned] (par date croissante) : le
/// jour de l'opération à [plannedNoticeHour] h, s'il est encore à venir.
List<PlannedNotice> plannedNotices(
  List<Transaction> planned, {
  required DateTime now,
}) {
  final notices = <PlannedNotice>[];
  for (final t in planned) {
    final at = DateTime(
      t.occurredOn.year,
      t.occurredOn.month,
      t.occurredOn.day,
      plannedNoticeHour,
    );
    if (!at.isAfter(now)) continue;
    notices.add((
      id: NoticeIds.plannedFirst + notices.length,
      at: at,
      transaction: t,
    ));
    if (notices.length == maxPlannedNotices) break;
  }
  return notices;
}

/// Budget qui vient d'atteindre 80 % ou 100 % (D-67) ; [key] identifie le
/// budget et sa période : chaque seuil n'est signalé qu'une fois par
/// période.
typedef BudgetCrossing = ({String key, BudgetUsage usage, BudgetStatus level});

String budgetNoticeKey(BudgetUsage usage) =>
    '${usage.budget.id}:${usage.period.start.toIso()}';

/// Budgets actifs dont le statut dépasse ce qui a déjà été signalé
/// ([sent] : clé → `warn` ou `over`).
List<BudgetCrossing> budgetCrossings(
  Iterable<BudgetUsage> usages,
  Map<String, String> sent,
) => [
  for (final usage in usages)
    if (!usage.budget.isSuspended &&
        usage.status != BudgetStatus.ok &&
        _rank(usage.status.name) > _rank(sent[budgetNoticeKey(usage)]))
      (key: budgetNoticeKey(usage), usage: usage, level: usage.status),
];

int _rank(String? level) => switch (level) {
  'over' => 2,
  'warn' => 1,
  _ => 0,
};
