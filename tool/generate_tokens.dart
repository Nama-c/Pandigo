// Régénère lib/core/theme/pandigo_tokens.dart depuis design/design-tokens.json.
//
// Usage, depuis la racine du dépôt : dart run tool/generate_tokens.dart
import 'dart:convert';
import 'dart:io';

import 'tokens/token_generator.dart';

void main() {
  final json = jsonDecode(File(tokensPath).readAsStringSync());
  final source = generateTokens((json as Map).cast<String, Object?>());
  File(outputPath).writeAsStringSync(source);
  final format = Process.runSync('dart', ['format', outputPath]);
  if (format.exitCode != 0) {
    stderr.write(format.stderr);
    exit(format.exitCode);
  }
  stdout.writeln('✓ $outputPath régénéré depuis $tokensPath');
}
