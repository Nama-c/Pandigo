import 'package:meta/meta.dart';

/// Version de l'application et système, en tête du rapport de diagnostic
/// (ADR-0015).
@immutable
final class AppInfo {
  const AppInfo({
    required this.version,
    required this.build,
    required this.system,
  });

  /// « 1.0.0 ».
  final String version;

  /// Numéro de build : « 1 ».
  final String build;

  /// Système et sa version : « Android 15 », « iOS 18.1 ».
  final String system;
}

/// Intitulés du rapport, traduits par la présentation.
typedef DiagnosticReportLabels = ({
  String title,
  String generatedAt,
  String version,
  String system,
  String content,
  String log,
  String emptyLog,
});

/// Nom du fichier : `pandigo_diagnostic_AAAA-MM-JJ.txt`.
String diagnosticFileName(DateTime now) =>
    'pandigo_diagnostic_${_date(now)}.txt';

/// Rapport de diagnostic exporté volontairement (ADR-0015, D-42) : un
/// fichier texte lisible avant envoi, avec la version de l'application, le
/// système et le journal local. Le journal ne contient déjà que des
/// événements techniques et des identifiants (règle de contenu de
/// `DiagnosticEvent`) : rien n'est ajouté ici qui n'y soit pas.
String diagnosticReport({
  required DiagnosticReportLabels labels,
  required AppInfo info,
  required DateTime generatedAt,
  required String log,
}) {
  final body = log.trimRight();
  return [
    labels.title,
    '${labels.generatedAt} : ${_date(generatedAt)} ${_time(generatedAt)}',
    '${labels.version} : ${info.version} (${info.build})',
    '${labels.system} : ${info.system}',
    labels.content,
    '',
    labels.log,
    if (body.isEmpty) labels.emptyLog else body,
    '',
  ].join('\n');
}

String _two(int v) => v.toString().padLeft(2, '0');

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

String _time(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';
