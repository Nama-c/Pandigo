import 'dart:convert';

import 'package:csv/csv.dart';

import '../domain/csv_export.dart';

/// Octets du fichier CSV exporté (D-41) : UTF-8 avec BOM, séparateur
/// « ; », lignes terminées par CRLF ; les cellules contenant le séparateur,
/// un guillemet ou un saut de ligne sont mises entre guillemets.
List<int> encodeExportCsv(List<List<String>> rows) => utf8.encode(
  const CsvEncoder(
    fieldDelimiter: csvExportDelimiter,
    addBom: true,
  ).convert(rows),
);
