// Pandigo — design tokens (générés depuis design-tokens.json).
// Ne pas modifier à la main sans mettre à jour design-tokens.json.

import 'package:flutter/widgets.dart';

/// Espacements (dp).
abstract final class PdgSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const double screenGutter = 20;
  static const double cardPadding = 16;
  static const double sectionGap = 16;
}

/// Rayons (dp).
abstract final class PdgRadius {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 20;
  static const double tabBar = 22;
  static const double pinKey = 36;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius control = BorderRadius.all(Radius.circular(md));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Tailles de composants (dp).
abstract final class PdgSize {
  static const double touchMin = 44;
  static const double iconButton = 44;
  static const double buttonHeight = 54;
  static const double fieldHeight = 50;
  static const double segmentedHeight = 44;
  static const double chipHeight = 36;
  static const double categoryIcon = 38;
  static const Size categoryTile = Size(74, 72);
  static const double keypadKey = 52;
  static const double pinKey = 72;
  static const double tabBarHeight = 66;
  static const double fab = 50;
  static const double progressBar = 8;
  static const double progressBarSummary = 10;
  static const double ringGauge = 78;
  static const double donut = 168;
}

/// Durées et courbes d’animation.
abstract final class PdgMotion {
  static const Duration screenEnter = Duration(milliseconds: 280);
  static const Duration sheetEnter = Duration(milliseconds: 340);
  static const Duration segmented = Duration(milliseconds: 200);
  static const Duration toastVisible = Duration(milliseconds: 2800);
  static const Duration pinShake = Duration(milliseconds: 420);
  static const Duration biometricPulse = Duration(milliseconds: 1000);
  static const Duration splashArc = Duration(milliseconds: 1100);
  static const Duration splashMinVisible = Duration(milliseconds: 1800);
  static const Duration skeletonShimmer = Duration(milliseconds: 1300);

  static const Curve enter = Curves.easeOut;
  static const Curve sheet = Cubic(0.2, 0.8, 0.2, 1);
}

/// Règles budget (limites souples).
abstract final class PdgBudgetRules {
  static const double warnThreshold = 0.80;
  static const double overThreshold = 1.00;
}

/// Couleurs de marque (identiques en clair et en sombre).
abstract final class PdgBrand {
  static const Color indigo = Color(0xFF5E55F2);
  static const Color lime = Color(0xFFD4F25C);
  static const Color ink = Color(0xFF0A0A0F);
  static const Color white = Color(0xFFFFFFFF);
}

/// Familles de polices (à déclarer dans pubspec.yaml, fichiers dans assets/fonts/).
abstract final class PdgFonts {
  static const String display = 'SpaceGrotesk';
  static const String text = 'Inter';
}
