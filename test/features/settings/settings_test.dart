import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/features/settings/data/drift_settings_repository.dart';
import 'package:pandigo/features/settings/domain/settings_repository.dart';

import '../../core/database/test_database.dart';

void main() {
  late PandigoDatabase db;
  late SettingsRepository repo;

  setUp(() {
    final time = TestClock();
    db = memoryDatabase(time);
    repo = DriftSettingsRepository(db, clock: time.clock);
  });
  tearDown(() => db.close());

  test('valeurs par défaut', () async {
    expect(await repo.watchMainCurrency().first, Currency.xof);
    expect(await repo.watchThemePreference().first, isNull); // Q-17
    expect(await repo.watchOnboardingCompleted().first, isFalse);
    expect(await repo.watchBudgetAlertsEnabled().first, isTrue);
  });

  test('écriture et relecture', () async {
    await repo.setMainCurrency(Currency.eur);
    await repo.setThemePreference(ThemePreference.light);
    await repo.setOnboardingCompleted();
    await repo.setBudgetAlertsEnabled(enabled: false);
    expect(await repo.watchMainCurrency().first, Currency.eur);
    expect(await repo.watchThemePreference().first, ThemePreference.light);
    expect(await repo.watchOnboardingCompleted().first, isTrue);
    expect(await repo.watchBudgetAlertsEnabled().first, isFalse);
  });

  test('le flux réémet à chaque changement, sans doublon', () async {
    final values = <ThemePreference?>[];
    final subscription = repo.watchThemePreference().listen(values.add);
    await pumpEventQueue();
    await repo.setThemePreference(ThemePreference.dark);
    await pumpEventQueue();
    await repo.setThemePreference(ThemePreference.dark);
    await pumpEventQueue();
    await repo.setThemePreference(ThemePreference.system);
    await pumpEventQueue();
    await subscription.cancel();
    expect(values, [null, ThemePreference.dark, ThemePreference.system]);
  });
}
