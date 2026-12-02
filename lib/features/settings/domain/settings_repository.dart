import '../../../core/money/money.dart';

/// Apparence choisie par l'utilisateur.
enum ThemePreference { dark, light, system }

/// Préférences sauvegardées avec les données (DATA_MODEL.md §2.6).
///
/// Les réglages liés à l'appareil (délai de verrouillage, biométrie, détection
/// des paiements) arrivent avec leurs étapes (11 et 14).
abstract interface class SettingsRepository {
  /// Devise principale : devise par défaut des saisies et des indicateurs ;
  /// XOF tant qu'aucune n'est choisie **[V]**.
  Stream<Currency> watchMainCurrency();
  Future<void> setMainCurrency(Currency currency);

  /// Apparence choisie, ou `null` si l'utilisateur n'a rien choisi : la valeur
  /// par défaut reste ouverte (Q-17).
  Stream<ThemePreference?> watchThemePreference();
  Future<void> setThemePreference(ThemePreference preference);

  /// Première utilisation terminée (ou passée) : l'application ouvre alors le
  /// tableau de bord.
  Stream<bool> watchOnboardingCompleted();
  Future<void> setOnboardingCompleted();

  /// Alertes de budget, activées par défaut **[V]**.
  Stream<bool> watchBudgetAlertsEnabled();
  Future<void> setBudgetAlertsEnabled({required bool enabled});

  /// Nombre de fois où l'écran d'exemples de la saisie vocale a été montré
  /// (D-69) : réglage de l'appareil, hors sauvegarde.
  Future<int> readVoiceIntroViews();
  Future<void> setVoiceIntroViews(int views);
}
