import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/error/diagnostics_log.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/error/result.dart';
import 'package:pandigo/core/money/money.dart';

sealed class _SampleFailure extends Failure {
  const _SampleFailure();
}

final class _Duplicate extends _SampleFailure {
  const _Duplicate();
  @override
  String get code => 'sample.duplicate';
}

final class _Empty extends _SampleFailure {
  const _Empty();
  @override
  String get code => 'sample.empty';
}

Result<int, _SampleFailure> _parse(String text) => switch (text) {
  '' => const Err(_Empty()),
  'dup' => const Err(_Duplicate()),
  _ => Ok(text.length),
};

enum _Step { migrate }

void main() {
  group('Result', () {
    test('succès et échec', () {
      final ok = _parse('abc');
      final err = _parse('');
      expect(ok.isOk, isTrue);
      expect(ok.valueOrNull, 3);
      expect(err.isErr, isTrue);
      expect(err.failureOrNull, isA<_Empty>());
      expect(ok, const Ok<int, _SampleFailure>(3));
    });

    test('map, then et fold', () {
      expect(_parse('ab').map((n) => n * 10).valueOrNull, 20);
      expect(_parse('dup').map((n) => n * 10).failureOrNull, isA<_Duplicate>());
      expect(
        _parse('abc').then<int>((n) => n > 2 ? const Err(_Duplicate()) : Ok(n)),
        const Err<int, _SampleFailure>(_Duplicate()),
      );
      expect(_parse('').fold((n) => 'ok', (f) => f.code), 'sample.empty');
    });

    test('le switch sur une hiérarchie scellée est exhaustif', () {
      String message(_SampleFailure failure) => switch (failure) {
        _Duplicate() => 'doublon',
        _Empty() => 'vide',
      };
      expect(message(_parse('dup').failureOrNull!), 'doublon');
    });
  });

  group('règle de contenu du journal (ADR-0015)', () {
    test('identifiants, compteurs, énumérations et durées acceptés', () {
      final result = DiagnosticEvent.sanitize({
        'transactionId': '3f1c9a2e-8b7d-4c1e-9f00-1a2b3c4d5e6f',
        'failure': 'category.duplicate_name',
        'rows': 3,
        'ok': true,
        'step': _Step.migrate,
        'elapsed': const Duration(milliseconds: 12),
        'schemaVersion': 1,
        'absent': null,
      });
      expect(result.violations, isEmpty);
    });

    test('clés financières ou personnelles refusées, quelle que soit la '
        'valeur', () {
      final result = DiagnosticEvent.sanitize({
        'amount': 8200,
        'amountMinor': 1,
        'limit_minor': 10000,
        'balance': 0,
        'description': 'x',
        'categoryName': 'Transport',
        'transcript': 'dix',
        'pin': 1234,
        'passphrase': 'abc',
        'noteId': 'n1',
      });
      expect(result.violations, hasLength(10));
      expect(result.data.values, everyElement(DiagnosticEvent.redacted));
    });

    test('valeurs libres refusées : texte avec espaces, Money, objets', () {
      final result = DiagnosticEvent.sanitize({
        'id': 'Taxi pour le bureau',
        'value': const Money(8200, Currency.xof),
        'list': [1, 2],
        'ratio': 0.82,
        'code': 'a' * 65,
      });
      expect(result.violations, ['id', 'value', 'list', 'ratio', 'code']);
    });

    test('un événement fautif est signalé en mode debug', () {
      expect(
        () => DiagnosticEvent('save.failed', data: {'amount': 8200}),
        throwsArgumentError,
      );
      expect(() => DiagnosticEvent('Save failed'), throwsA(isA<Error>()));
    });

    test('une erreur n\'est retenue que par son type, sans son message', () {
      final event = DiagnosticEvent(
        'import.failed',
        level: DiagnosticSeverity.error,
        error: const FormatException('Taxi 8200 FCFA'),
        stackTrace: StackTrace.fromString('#0 main (file.dart:1)'),
      );
      final line = event.format(DateTime.utc(2026, 11, 14, 11, 40));
      expect(
        line,
        '2026-11-14T11:40:00.000Z ERROR import.failed error=FormatException\n'
        '    #0 main (file.dart:1)',
      );
      expect(line.contains('8200'), isFalse);
    });

    test('format d\'une ligne', () {
      final event = DiagnosticEvent(
        'purge.done',
        data: {'rows': 3, 'step': _Step.migrate, 'elapsed': Duration.zero},
      );
      expect(
        event.format(DateTime.utc(2026, 11, 14)),
        '2026-11-14T00:00:00.000Z INFO purge.done rows=3 step=migrate '
        'elapsed=0ms',
      );
    });
  });

  group('journal tournant', () {
    late Directory directory;
    final fixed = Clock.fixed(DateTime.utc(2026, 11, 14, 11, 40));

    setUp(() => directory = Directory.systemTemp.createTempSync('pandigo_'));
    tearDown(() => directory.deleteSync(recursive: true));

    test('ajoute dans l\'ordre et relit tout', () async {
      final log = RotatingFileDiagnosticsLog(directory: directory, clock: fixed)
        ..record(DiagnosticEvent('app.start'))
        ..record(DiagnosticEvent('purge.done', data: {'rows': 2}));
      expect(
        await log.read(),
        '2026-11-14T11:40:00.000Z INFO app.start\n'
        '2026-11-14T11:40:00.000Z INFO purge.done rows=2\n',
      );
    });

    test('taille bornée : au plus deux fichiers, les plus récents', () async {
      final log = RotatingFileDiagnosticsLog(
        directory: directory,
        clock: fixed,
        maxBytes: 200,
      );
      for (var i = 0; i < 40; i++) {
        log.record(DiagnosticEvent('tick', data: {'i': i}));
      }
      await log.flush();
      final files = directory.listSync().whereType<File>().toList();
      expect(files, hasLength(2));
      for (final file in files) {
        expect(file.lengthSync(), lessThanOrEqualTo(200));
      }
      final content = await log.read();
      expect(content, contains('tick i=39\n'));
      expect(content, isNot(contains('tick i=0\n')));
    });

    test('un dossier inaccessible ne fait pas échouer l\'appelant', () async {
      final blocked = File('${directory.path}/fichier')..createSync();
      final log = RotatingFileDiagnosticsLog(directory: Directory(blocked.path))
        ..record(DiagnosticEvent('app.start'));
      await log.flush();
    });

    test('journal en mémoire', () async {
      final log = MemoryDiagnosticsLog(clock: fixed)
        ..record(DiagnosticEvent('app.start'));
      expect(log.events.single.name, 'app.start');
      expect(await log.read(), '2026-11-14T11:40:00.000Z INFO app.start\n');
    });

    test('vider le journal efface les deux fichiers (D-39)', () async {
      final log = RotatingFileDiagnosticsLog(
        directory: directory,
        clock: fixed,
        maxBytes: 200,
      );
      for (var i = 0; i < 40; i++) {
        log.record(DiagnosticEvent('tick', data: {'i': i}));
      }
      await log.clear();
      expect(directory.listSync().whereType<File>(), isEmpty);
      expect(await log.read(), isEmpty);
      // Le journal reste utilisable.
      log.record(DiagnosticEvent('app.start'));
      expect(await log.read(), contains('app.start'));

      final memory = MemoryDiagnosticsLog(clock: fixed)
        ..record(DiagnosticEvent('app.start'));
      await memory.clear();
      expect(memory.events, isEmpty);
      expect(await memory.read(), isEmpty);
    });
  });
}
