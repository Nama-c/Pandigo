import 'package:clock/clock.dart';
import 'package:uuid/uuid.dart';

/// Conversions entre les colonnes techniques et le domaine (DATA_MODEL.md §1).

/// Horodatage technique : millisecondes UTC.
int toMillis(DateTime instant) => instant.toUtc().millisecondsSinceEpoch;

DateTime? fromMillis(int? millis) => millis == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

/// Instant présent selon [clock], en millisecondes UTC.
int nowMillis(Clock clock) => toMillis(clock.now());

/// Nouvel identifiant : UUID v4 en texte (ADR-0005).
String newUuid() => const Uuid().v4();
