import 'generated/app_localizations.dart';

/// Nom affiché d'une catégorie prédéfinie, à partir de sa clé
/// (`DATA_MODEL.md` §6) ; `null` pour une clé inconnue.
String? presetCategoryName(AppLocalizations l10n, String presetKey) =>
    switch (presetKey) {
      'food' => l10n.presetCategoryFood,
      'transport' => l10n.presetCategoryTransport,
      'housing' => l10n.presetCategoryHousing,
      'health' => l10n.presetCategoryHealth,
      'leisure' => l10n.presetCategoryLeisure,
      'shopping' => l10n.presetCategoryShopping,
      'education' => l10n.presetCategoryEducation,
      'utilities' => l10n.presetCategoryUtilities,
      'communication' => l10n.presetCategoryCommunication,
      'salary' => l10n.presetCategorySalary,
      'freelance' => l10n.presetCategoryFreelance,
      'business' => l10n.presetCategoryBusiness,
      'investments' => l10n.presetCategoryInvestments,
      'other_income' => l10n.presetCategoryOtherIncome,
      _ => null,
    };
