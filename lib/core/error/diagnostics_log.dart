import 'package:meta/meta.dart';

/// Gravité d'un événement de diagnostic.
enum DiagnosticSeverity { info, warning, error }

/// Événement technique du journal local (ADR-0015).
///
/// **Règle de contenu** : événements techniques et identifiants uniquement ;
/// jamais de montant, de description, de nom de catégorie, de transcription,
/// de PIN ni de phrase secrète. Elle est appliquée par construction :
///
/// - le nom de l'événement est un code (`purge.done`) ;
/// - les valeurs sont des entiers, des booléens, des énumérations, des durées
///   ou des identifiants sans espace (UUID, code de `Failure`, version) ;
/// - les clés qui désignent une donnée personnelle ou financière sont
///   refusées, quelle que soit la valeur ;
/// - une erreur n'est retenue que par son type, jamais par son message, qui
///   peut citer une saisie.
///
/// Une valeur refusée est remplacée par [redacted] ; en mode debug, une
/// assertion signale l'appel fautif.
@immutable
final class DiagnosticEvent {
  DiagnosticEvent(
    this.name, {
    this.level = DiagnosticSeverity.info,
    Map<String, Object?> data = const {},
    Object? error,
    this.stackTrace,
  }) : errorType = error?.runtimeType.toString(),
       data = Map.unmodifiable(sanitize(data).data) {
    assert(
      _namePattern.hasMatch(name),
      'nom d\'événement invalide : « $name » (attendu : purge.done)',
    );
    assert(() {
      final violations = sanitize(data).violations;
      if (violations.isEmpty) return true;
      throw ArgumentError(
        'diagnostic « $name » : données refusées par la règle de contenu '
        '(ADR-0015) : ${violations.join(', ')}',
      );
    }());
  }

  /// Code de l'événement : minuscules, chiffres, `_` et `.`.
  final String name;
  final DiagnosticSeverity level;

  /// Données techniques, déjà filtrées.
  final Map<String, Object?> data;

  /// Type de l'erreur éventuelle (`SqliteException`), sans son message.
  final String? errorType;

  /// Pile d'appels de l'erreur éventuelle : des emplacements de code.
  final StackTrace? stackTrace;

  /// Valeur substituée à une donnée refusée.
  static const redacted = '<retiré>';

  /// Clés refusées, comparées sans casse sur chaque mot de la clé
  /// (`categoryName`, `category_name` → `category`, `name`).
  static const forbiddenKeyWords = {
    'amount',
    'balance',
    'limit',
    'minor',
    'total',
    'sum',
    'description',
    'note',
    'label',
    'name',
    'text',
    'transcript',
    'transcription',
    'pin',
    'passphrase',
    'password',
    'secret',
    'notification',
  };

  static final _namePattern = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z0-9_]+)*$');
  static final _identifierPattern = RegExp(r'^[A-Za-z0-9._:+-]{1,64}$');
  static final _keyWord = RegExp(r'[A-Z]?[a-z0-9]+|[A-Z]+(?![a-z])');

  /// Filtre [data] selon la règle de contenu ; renvoie les données retenues et
  /// la liste des clés refusées.
  static ({Map<String, Object?> data, List<String> violations}) sanitize(
    Map<String, Object?> data,
  ) {
    final kept = <String, Object?>{};
    final violations = <String>[];
    data.forEach((key, value) {
      if (_isForbiddenKey(key) || !_isAllowedValue(value)) {
        violations.add(key);
        kept[key] = redacted;
      } else {
        kept[key] = value;
      }
    });
    return (data: kept, violations: violations);
  }

  static bool _isForbiddenKey(String key) => _keyWord
      .allMatches(key)
      .map((match) => match.group(0)!.toLowerCase())
      .any(forbiddenKeyWords.contains);

  static bool _isAllowedValue(Object? value) => switch (value) {
    null || bool() || int() || Enum() || Duration() => true,
    String() => _identifierPattern.hasMatch(value),
    _ => false,
  };

  /// Ligne du journal : `2026-11-14T11:40:00.000Z INFO purge.done rows=3`.
  String format(DateTime at) {
    final buffer = StringBuffer()
      ..write(at.toUtc().toIso8601String())
      ..write(' ')
      ..write(level.name.toUpperCase())
      ..write(' ')
      ..write(name);
    data.forEach((key, value) {
      buffer.write(' $key=${_formatValue(value)}');
    });
    if (errorType != null) buffer.write(' error=$errorType');
    final trace = stackTrace?.toString().trimRight();
    if (trace != null && trace.isNotEmpty) {
      for (final line in trace.split('\n')) {
        buffer.write('\n    $line');
      }
    }
    return buffer.toString();
  }

  static String _formatValue(Object? value) => switch (value) {
    Enum(:final name) => name,
    Duration(:final inMilliseconds) => '${inMilliseconds}ms',
    _ => '$value',
  };

  @override
  String toString() => format(DateTime.fromMillisecondsSinceEpoch(0));
}

/// Journal local de diagnostic : rien ne quitte l'appareil sans une action de
/// l'utilisateur (« Exporter un rapport de diagnostic »).
abstract interface class DiagnosticsLog {
  /// Ajoute [event] au journal. Ne lève jamais d'exception : un journal en
  /// panne ne doit pas faire échouer l'opération qu'il décrit.
  void record(DiagnosticEvent event);

  /// Contenu du journal, du plus ancien au plus récent, pour l'export.
  Future<String> read();

  /// Vide le journal (« Effacer toutes les données », D-39).
  Future<void> clear();
}
