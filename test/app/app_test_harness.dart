import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/router/app_router.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/features/settings/domain/settings_providers.dart';
import 'package:pandigo/features/settings/domain/settings_repository.dart';

/// Réglages en mémoire pour les tests de widgets (sans base ni minuteries).
final class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({this._theme});

  ThemePreference? _theme;
  Currency _currency = Currency.defaultCurrency;
  bool _onboarding = false;
  bool _alerts = true;
  int voiceIntroViews = 0;
  final _changes = StreamController<void>.broadcast();

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Stream<ThemePreference?> watchThemePreference() =>
      _watch(() => _theme).distinct();

  @override
  Future<void> setThemePreference(ThemePreference preference) async {
    _theme = preference;
    _changes.add(null);
  }

  @override
  Stream<Currency> watchMainCurrency() => _watch(() => _currency).distinct();

  @override
  Future<void> setMainCurrency(Currency currency) async {
    _currency = currency;
    _changes.add(null);
  }

  @override
  Stream<bool> watchOnboardingCompleted() =>
      _watch(() => _onboarding).distinct();

  @override
  Future<void> setOnboardingCompleted() async {
    _onboarding = true;
    _changes.add(null);
  }

  @override
  Stream<bool> watchBudgetAlertsEnabled() => _watch(() => _alerts).distinct();

  @override
  Future<void> setBudgetAlertsEnabled({required bool enabled}) async {
    _alerts = enabled;
    _changes.add(null);
  }

  @override
  Future<int> readVoiceIntroViews() async => voiceIntroViews;

  @override
  Future<void> setVoiceIntroViews(int views) async => voiceIntroViews = views;
}

/// Lance l'application complète avec des réglages en mémoire.
Future<FakeSettingsRepository> pumpPandigoApp(
  WidgetTester tester, {
  FakeSettingsRepository? settings,
  String initialLocation = AppRoutes.home,
}) async {
  final repository = settings ?? FakeSettingsRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      child: PandigoApp(initialLocation: initialLocation),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}
