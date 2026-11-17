import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';

/// Horloge réglable des tests de données ; départ le samedi 14 novembre 2026 à
/// 12 h 40, heure locale.
final class TestClock {
  DateTime current = DateTime(2026, 11, 14, 12, 40);

  late final Clock clock = Clock(() => current);

  void advance(Duration duration) => current = current.add(duration);
}

/// Base en mémoire, créée avec les 14 catégories prédéfinies.
PandigoDatabase memoryDatabase(TestClock time) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return PandigoDatabase(
    NativeDatabase.memory(),
    now: () => time.current.toUtc().millisecondsSinceEpoch,
  );
}

/// Identifiant d'une catégorie prédéfinie par sa clé (`food`).
String presetId(String key) =>
    presetCategories.firstWhere((preset) => preset.key == key).id;

/// Générateur d'identifiants lisibles : `id-1`, `id-2`…
String Function() sequentialIds([String prefix = 'id']) {
  var next = 0;
  return () => '$prefix-${++next}';
}
