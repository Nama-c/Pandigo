import 'package:meta/meta.dart';

/// Format d'un fichier importé (ADR-0020).
enum ImportFormat {
  csv,
  xlsx,
  pdf;

  String get storageKey => name;

  static ImportFormat fromStorage(String value) =>
      values.firstWhere((format) => format.storageKey == value);
}

/// Lot de transactions importées d'un même fichier : la « Source » du détail
/// (E07) et l'annulation d'un import entier.
@immutable
final class ImportBatch {
  const ImportBatch({
    required this.id,
    required this.fileName,
    required this.format,
    required this.createdAt,
  });

  final String id;
  final String fileName;
  final ImportFormat format;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is ImportBatch &&
      other.id == id &&
      other.fileName == fileName &&
      other.format == format &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, fileName, format, createdAt);
}
