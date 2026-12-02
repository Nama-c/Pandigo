/// Vérification des mises à jour (D-70) : option désactivée par défaut, une
/// lecture par jour au plus de la dernière version publiée, aucune donnée
/// envoyée. Règles pures.
library;

/// Page ouverte par « Télécharger » : le site de Pandigo, qui propose l'APK
/// (D-68, D-70).
const appDownloadPage = 'https://pandigo-web.vercel.app/';

/// Écart minimal entre deux vérifications.
const updateCheckInterval = Duration(hours: 24);

/// Numéro de version `x.y.z` (« v1.0.3 » et « 1.0.3+4 » acceptés).
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.parts);

  final List<int> parts;

  static AppVersion? tryParse(String raw) {
    var text = raw.trim();
    if (text.startsWith('v') || text.startsWith('V')) text = text.substring(1);
    text = text.split('+').first.split('-').first;
    if (text.isEmpty) return null;
    final parts = <int>[];
    for (final piece in text.split('.')) {
      final value = int.tryParse(piece);
      if (value == null || value < 0) return null;
      parts.add(value);
    }
    return AppVersion(parts);
  }

  @override
  int compareTo(AppVersion other) {
    final length = parts.length > other.parts.length
        ? parts.length
        : other.parts.length;
    for (var i = 0; i < length; i++) {
      final a = i < parts.length ? parts[i] : 0;
      final b = i < other.parts.length ? other.parts[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode {
    final trimmed = [...parts];
    while (trimmed.isNotEmpty && trimmed.last == 0) {
      trimmed.removeLast();
    }
    return Object.hashAll(trimmed);
  }

  @override
  String toString() => parts.join('.');
}

/// Réglage et dernier résultat de la vérification (réglages de l'appareil,
/// hors sauvegarde, effacés avec les données).
final class UpdateCheckState {
  const UpdateCheckState({
    this.enabled = false,
    this.lastCheck,
    this.latest,
    this.dismissed,
  });

  final bool enabled;
  final DateTime? lastCheck;

  /// Dernière version publiée lue.
  final AppVersion? latest;

  /// Version écartée par « Plus tard » : plus signalée.
  final AppVersion? dismissed;
}

/// Une vérification est-elle due ? Jamais faite, faite il y a au moins
/// [updateCheckInterval], ou datée dans le futur (horloge changée).
bool isUpdateCheckDue({required DateTime? lastCheck, required DateTime now}) =>
    lastCheck == null ||
    now.isBefore(lastCheck) ||
    now.difference(lastCheck) >= updateCheckInterval;

/// Version à signaler : publiée, plus récente que [current], et pas écartée.
AppVersion? updateToShow(UpdateCheckState state, AppVersion? current) {
  final latest = state.latest;
  if (!state.enabled || latest == null || current == null) return null;
  if (!(latest > current)) return null;
  if (state.dismissed == latest) return null;
  return latest;
}

/// Dernière version publiée ; `null` si elle n'a pas pu être lue (pas de
/// réseau, réponse inattendue).
abstract interface class ReleaseSource {
  Future<AppVersion?> latestVersion();
}

abstract interface class AppUpdateRepository {
  Stream<UpdateCheckState> watch();
  Future<UpdateCheckState> read();
  Future<void> setEnabled({required bool enabled});
  Future<void> recordCheck(DateTime at, AppVersion latest);
  Future<void> dismiss(AppVersion version);
}
