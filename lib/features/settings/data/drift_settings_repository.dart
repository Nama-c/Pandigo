import 'package:clock/clock.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/money/money.dart';
import '../domain/settings_repository.dart';

/// Préférences dans la table clé / valeur `settings`.
final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db, {required this._clock});

  final PandigoDatabase _db;
  final Clock _clock;

  static const mainCurrencyKey = 'main_currency';
  static const themeModeKey = 'theme_mode';
  static const onboardingCompletedKey = 'onboarding_completed';
  static const budgetAlertsEnabledKey = 'budget_alerts_enabled';
  static const voiceIntroViewsKey = 'voice_intro_views';

  @override
  Stream<Currency> watchMainCurrency() => _watch(mainCurrencyKey).map(
    (value) =>
        (value == null ? null : Currency.tryParse(value)) ??
        Currency.defaultCurrency,
  );

  @override
  Future<void> setMainCurrency(Currency currency) =>
      _set(mainCurrencyKey, currency.code);

  @override
  Stream<ThemePreference?> watchThemePreference() =>
      _watch(themeModeKey).map((value) {
        for (final preference in ThemePreference.values) {
          if (preference.name == value) return preference;
        }
        return null;
      });

  @override
  Future<void> setThemePreference(ThemePreference preference) =>
      _set(themeModeKey, preference.name);

  @override
  Stream<bool> watchOnboardingCompleted() =>
      _watch(onboardingCompletedKey).map((value) => value == 'true');

  @override
  Future<void> setOnboardingCompleted() => _set(onboardingCompletedKey, 'true');

  @override
  Stream<bool> watchBudgetAlertsEnabled() =>
      _watch(budgetAlertsEnabledKey).map((value) => value != 'false');

  @override
  Future<void> setBudgetAlertsEnabled({required bool enabled}) =>
      _set(budgetAlertsEnabledKey, '$enabled');

  @override
  Future<int> readVoiceIntroViews() async =>
      int.tryParse(await _watch(voiceIntroViewsKey).first ?? '') ?? 0;

  @override
  Future<void> setVoiceIntroViews(int views) =>
      _set(voiceIntroViewsKey, '$views');

  Stream<String?> _watch(String key) =>
      (_db.select(_db.settings)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value)
          .distinct();

  Future<void> _set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: key,
          value: value,
          updatedAt: nowMillis(_clock),
        ),
      );
}
