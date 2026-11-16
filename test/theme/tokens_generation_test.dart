import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/tokens/token_generator.dart';

Map<String, Object?> _tokens() =>
    (jsonDecode(File(tokensPath).readAsStringSync()) as Map)
        .cast<String, Object?>();

void main() {
  test('pandigo_tokens.dart est à jour avec design-tokens.json', () {
    final dir = Directory.systemTemp.createTempSync('pdg_tokens');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/pandigo_tokens.dart')
      ..writeAsStringSync(generateTokens(_tokens()));
    final format = Process.runSync('dart', ['format', file.path]);
    expect(format.exitCode, 0, reason: '${format.stderr}');

    expect(
      File(outputPath).readAsStringSync(),
      file.readAsStringSync(),
      reason:
          'Le fichier généré diffère du JSON : lancer '
          '`dart run tool/generate_tokens.dart`.',
    );
  });

  test('pubspec.yaml déclare exactement les graisses des tokens', () {
    final typography = (_tokens()['typography'] as Map).cast<String, Object?>();
    final weights = (typography['weights'] as Map).cast<String, Object?>();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    Set<int> declared(String family) {
      final block = RegExp(
        '- family: $family\\s*\\n\\s*fonts:\\n((?:\\s+- asset:.*\\n\\s+weight: \\d+\\n?)+)',
      ).firstMatch(pubspec);
      expect(block, isNotNull, reason: 'famille $family absente du pubspec');
      return RegExp(
        r'weight: (\d+)',
      ).allMatches(block!.group(1)!).map((m) => int.parse(m.group(1)!)).toSet();
    }

    expect(declared('Inter'), (weights['text'] as List).cast<int>().toSet());
    expect(
      declared('SpaceGrotesk'),
      (weights['display'] as List).cast<int>().toSet(),
    );
  });

  group('générateur', () {
    test('rejette un style dont la taille est hors échelle', () {
      final json = _tokens();
      final typography = (json['typography'] as Map).cast<String, Object?>();
      final styles = (typography['styles'] as Map).cast<String, Object?>();
      styles['faux'] = {
        'family': 'text',
        'size': 21,
        'weight': 400,
        'height': null,
        'letterSpacingEm': 0,
        'color': 'text',
      };
      expect(() => generateTokens(json), throwsFormatException);
    });

    test('rejette une graisse non embarquée', () {
      final json = _tokens();
      final typography = (json['typography'] as Map).cast<String, Object?>();
      final styles = (typography['styles'] as Map).cast<String, Object?>();
      styles['faux'] = {
        'family': 'display',
        'size': 26,
        'weight': 400,
        'height': null,
        'letterSpacingEm': 0,
        'color': 'text',
      };
      expect(() => generateTokens(json), throwsFormatException);
    });

    test('rejette un thème clair sans la même liste de couleurs', () {
      final json = _tokens();
      final color = (json['color'] as Map).cast<String, Object?>();
      (color['light'] as Map).remove('deco1');
      expect(() => generateTokens(json), throwsFormatException);
    });
  });
}
