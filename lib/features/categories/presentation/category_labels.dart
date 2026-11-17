import '../../../core/l10n/generated/app_localizations.dart';

/// Libellé d'accessibilité d'une des 22 icônes de catégorie (E17).
String categoryIconName(AppLocalizations l10n, String key) => switch (key) {
  'food' => l10n.categoryIcon_food,
  'car' => l10n.categoryIcon_car,
  'home' => l10n.categoryIcon_home,
  'health' => l10n.categoryIcon_health,
  'ticket' => l10n.categoryIcon_ticket,
  'bag' => l10n.categoryIcon_bag,
  'book' => l10n.categoryIcon_book,
  'bolt' => l10n.categoryIcon_bolt,
  'phone' => l10n.categoryIcon_phone,
  'users' => l10n.categoryIcon_users,
  'dumbbell' => l10n.categoryIcon_dumbbell,
  'plane' => l10n.categoryIcon_plane,
  'gift' => l10n.categoryIcon_gift,
  'coffee' => l10n.categoryIcon_coffee,
  'paw' => l10n.categoryIcon_paw,
  'wrench' => l10n.categoryIcon_wrench,
  'music' => l10n.categoryIcon_music,
  'briefcase' => l10n.categoryIcon_briefcase,
  'laptop' => l10n.categoryIcon_laptop,
  'store' => l10n.categoryIcon_store,
  'trend' => l10n.categoryIcon_trend,
  _ => l10n.categoryIcon_other,
};

/// Nom d'une des 11 couleurs de la palette (E17).
String categoryColorName(AppLocalizations l10n, String key) => switch (key) {
  'orange' => l10n.categoryColor_orange,
  'blue' => l10n.categoryColor_blue,
  'pink' => l10n.categoryColor_pink,
  'teal' => l10n.categoryColor_teal,
  'violet' => l10n.categoryColor_violet,
  'yellow' => l10n.categoryColor_yellow,
  'green' => l10n.categoryColor_green,
  'cyan' => l10n.categoryColor_cyan,
  'indigo' => l10n.categoryColor_indigo,
  'brown' => l10n.categoryColor_brown,
  _ => l10n.categoryColor_slate,
};
