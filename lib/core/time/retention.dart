import 'civil_date.dart';

/// Durée de conservation de la corbeille **[V]** (D-02, D-16, D-28) : une
/// transaction ou un budget supprimé reste restaurable 30 jours, puis il est
/// purgé définitivement.
const trashRetention = Duration(days: 30);

/// Jours restants avant l'effacement définitif d'un élément supprimé à
/// [deletedAt], vus le jour [today] ; 0 le jour même de la purge.
int trashDaysLeft(DateTime deletedAt, CivilDate today) {
  final purgeDay = CivilDate.fromDateTime(deletedAt.add(trashRetention));
  final left = today.daysUntil(purgeDay);
  return left < 0 ? 0 : left;
}
