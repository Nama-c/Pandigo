import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'import_rules.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Résout un import vers un chemin relatif à `lib/` pour les fichiers de Pandigo.
String _resolve(String source, String uri) {
  if (uri.startsWith('package:pandigo/')) {
    return uri.substring('package:pandigo/'.length);
  }
  if (uri.startsWith('package:') || uri.startsWith('dart:')) return uri;
  return p.posix.normalize(p.posix.join(p.posix.dirname(source), uri));
}

void main() {
  group('règles d\'import', () {
    final cases = <(String, String, bool)>[
      (
        'features/budgets/domain/budget.dart',
        'package:flutter/widgets.dart',
        false,
      ),
      (
        'features/budgets/domain/budget.dart',
        'package:drift/drift.dart',
        false,
      ),
      ('features/budgets/domain/budget.dart', 'dart:ui', false),
      ('features/budgets/domain/budget.dart', 'package:meta/meta.dart', true),
      ('features/budgets/domain/budget.dart', 'core/money/money.dart', true),
      (
        'features/budgets/domain/budget.dart',
        'core/theme/pandigo_theme.dart',
        false,
      ),
      (
        'features/budgets/domain/budget.dart',
        'features/budgets/data/dao.dart',
        false,
      ),
      (
        'features/budgets/domain/rule.dart',
        'features/categories/domain/category.dart',
        true,
      ),
      (
        'features/budgets/presentation/page.dart',
        'features/categories/domain/category.dart',
        true,
      ),
      (
        'features/budgets/presentation/page.dart',
        'features/categories/data/repo.dart',
        false,
      ),
      (
        'features/budgets/presentation/page.dart',
        'features/categories/presentation/w.dart',
        false,
      ),
      (
        'features/budgets/presentation/page.dart',
        'features/budgets/domain/budget.dart',
        true,
      ),
      ('features/budgets/data/repo.dart', 'package:drift/drift.dart', true),
      (
        'core/widgets/button.dart',
        'features/budgets/domain/budget.dart',
        false,
      ),
      ('core/widgets/button.dart', 'core/theme/pandigo_theme.dart', true),
      ('features/budgets/domain/budget.dart', 'core/database/db.dart', false),
      ('app/app.dart', 'features/budgets/presentation/page.dart', true),
      ('app/app.dart', 'dev/catalog_main.dart', false),
      ('dev/catalog_main.dart', 'core/widgets/pdg_widgets.dart', true),
      ('core/money/money.dart', 'package:flutter/foundation.dart', false),
      (
        'features/budgets/domain/budget_providers.dart',
        'package:riverpod/riverpod.dart',
        true,
      ),
      (
        'features/budgets/domain/budget_providers.dart',
        'package:flutter_riverpod/flutter_riverpod.dart',
        false,
      ),
      ('core/time/period.dart', 'dart:ui', false),
      ('core/error/result.dart', 'package:meta/meta.dart', true),
      ('core/money/money.dart', 'core/time/civil_date.dart', true),
      ('core/money/money.dart', 'core/theme/pandigo_theme.dart', false),
      ('core/error/file_diagnostics_log.dart', 'dart:io', true),
      ('core/l10n/date_labels.dart', 'package:intl/intl.dart', true),
      ('core/l10n/date_labels.dart', 'core/time/civil_date.dart', true),
    ];
    for (final (source, target, allowed) in cases) {
      test('$source → $target : ${allowed ? 'autorisé' : 'interdit'}', () {
        expect(checkImport(source, target) == null, allowed);
      });
    }
  });

  test('lib/ respecte les règles de dépendance (ARCHITECTURE.md §2)', () {
    final lib = Directory('lib');
    final violations = <String>[];
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = p.posix.joinAll(
        p.split(p.relative(file.path, from: 'lib')),
      );
      if (source.startsWith('core/l10n/generated/')) continue;
      for (final match in _directive.allMatches(file.readAsStringSync())) {
        final target = _resolve(source, match.group(1)!);
        final violation = checkImport(source, target);
        if (violation != null) violations.add('$source → $target : $violation');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
