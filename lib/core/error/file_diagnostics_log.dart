import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import 'diagnostics_log.dart';

/// Journal de diagnostic dans un fichier tournant de taille bornée (ADR-0015).
///
/// Deux fichiers dans [directory] : `diagnostics.log`, le courant, et
/// `diagnostics.1.log`, le précédent. Quand le courant dépasserait [maxBytes],
/// il remplace le précédent et un nouveau commence : le journal occupe au plus
/// deux fois [maxBytes]. Les écritures sont mises en file, dans l'ordre, sans
/// bloquer l'appelant.
final class RotatingFileDiagnosticsLog implements DiagnosticsLog {
  RotatingFileDiagnosticsLog({
    required this.directory,
    Clock? clock,
    this.maxBytes = 256 * 1024,
  }) : _clock = clock ?? const Clock();

  final Directory directory;
  final int maxBytes;
  final Clock _clock;

  Future<void> _pending = Future.value();

  File get _current => File('${directory.path}/diagnostics.log');
  File get _previous => File('${directory.path}/diagnostics.1.log');

  @override
  void record(DiagnosticEvent event) {
    final line = '${event.format(_clock.now())}\n';
    _pending = _pending.then((_) => _append(line)).catchError((Object _) {});
  }

  /// Attend la fin des écritures en file.
  Future<void> flush() => _pending;

  @override
  Future<String> read() async {
    await flush();
    final buffer = StringBuffer();
    for (final file in [_previous, _current]) {
      if (file.existsSync()) buffer.write(await file.readAsString());
    }
    return buffer.toString();
  }

  @override
  Future<void> clear() {
    _pending = _pending
        .then((_) async {
          for (final file in [_previous, _current]) {
            if (file.existsSync()) await file.delete();
          }
        })
        .catchError((Object _) {});
    return _pending;
  }

  Future<void> _append(String line) async {
    await directory.create(recursive: true);
    final current = _current;
    final size = current.existsSync() ? await current.length() : 0;
    if (size > 0 && size + utf8.encode(line).length > maxBytes) {
      await current.rename(_previous.path);
    }
    await _current.writeAsString(line, mode: FileMode.append, flush: true);
  }
}

/// Journal en mémoire, pour les tests et tant qu'aucun dossier n'est prêt.
final class MemoryDiagnosticsLog implements DiagnosticsLog {
  MemoryDiagnosticsLog({Clock? clock}) : _clock = clock ?? const Clock();

  final Clock _clock;
  final List<DiagnosticEvent> events = [];
  final List<String> _lines = [];

  @override
  void record(DiagnosticEvent event) {
    events.add(event);
    _lines.add(event.format(_clock.now()));
  }

  @override
  Future<String> read() async => _lines.isEmpty ? '' : '${_lines.join('\n')}\n';

  @override
  Future<void> clear() async {
    events.clear();
    _lines.clear();
  }
}
