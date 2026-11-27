import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod/riverpod.dart';

import 'civil_date.dart';

/// Horloge de l'application : celle de l'appareil, remplacée dans les tests
/// (ARCHITECTURE.md §1, principe 5).
final clockProvider = Provider<Clock>((ref) => const Clock());

/// Jour courant, réémis au passage de minuit (ADR-0008).
///
/// Tous les agrégats en dépendent : une opération planifiée devient réalisée
/// le jour venu, sans traitement de fond. Au retour au premier plan,
/// l'application invalide ce fournisseur pour relire l'horloge.
final todayProvider = StreamProvider<CivilDate>((ref) {
  final clock = ref.watch(clockProvider);
  final controller = StreamController<CivilDate>();
  Timer? timer;
  void emit() {
    controller.add(clock.today());
    timer = Timer(clock.untilNextDay(), emit);
  }

  emit();
  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });
  return controller.stream.distinct();
});
