// GÉNÉRÉ par tool/generate_tokens.dart depuis design/design-tokens.json.
// Ne pas modifier à la main : corriger le JSON puis relancer
// `dart run tool/generate_tokens.dart`.

import 'package:flutter/material.dart';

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
  static const double pill = 999;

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
  static const double ringGauge = 46;
  static const double donut = 168;
}

/// Durées, courbes et décalages d’animation.
abstract final class PdgMotion {
  static const Duration screenEnter = Duration(milliseconds: 280);
  static const Curve screenEnterCurve = Curves.easeOut;
  static const double screenEnterOffsetY = 6;
  static const Duration sheetEnter = Duration(milliseconds: 340);
  static const Curve sheetEnterCurve = Cubic(0.2, 0.8, 0.2, 1);
  static const double sheetEnterOffsetY = 48;
  static const Duration segmented = Duration(milliseconds: 200);
  static const Curve segmentedCurve = Curves.easeInOut;
  static const Duration toastVisible = Duration(milliseconds: 2800);
  static const Duration toastWithAction = Duration(milliseconds: 5000);
  static const Duration pinShake = Duration(milliseconds: 420);
  static const Duration biometricScanPulse = Duration(milliseconds: 1000);
  static const Duration splashArcDraw = Duration(milliseconds: 1100);
  static const Duration splashAutoAdvance = Duration(milliseconds: 2200);
  static const Duration splashMinVisible = Duration(milliseconds: 1800);
  static const Duration skeletonShimmer = Duration(milliseconds: 1300);
  static const Duration spinner = Duration(milliseconds: 800);
  static const Curve spinnerCurve = Curves.linear;
  static const Duration toggle = Duration(milliseconds: 200);
  static const Curve toggleCurve = Curves.ease;
}

/// Opacités d’état (appui, désactivé).
abstract final class PdgState {
  static const double pressedOpacity = 0.7;
  static const double disabledOpacity = 0.45;
}

/// Seuils d’affichage des budgets (limites souples, jamais bloquantes).
abstract final class PdgBudgetRules {
  static const double warnThreshold = 0.8;
  static const double overThreshold = 1;
}

/// Couleurs de marque (identiques en clair et en sombre).
abstract final class PdgBrand {
  static const Color indigo = Color(0xFF5E55F2);
  static const Color lime = Color(0xFFD4F25C);
  static const Color ink = Color(0xFF0A0A0F);
  static const Color white = Color(0xFFFFFFFF);
}

/// Familles de polices déclarées dans pubspec.yaml (assets/fonts/).
abstract final class PdgFonts {
  static const String display = 'SpaceGrotesk';
  static const String text = 'Inter';

  /// Graisses embarquées pour chaque famille.
  static const List<int> displayWeights = [500, 600, 700];
  static const List<int> textWeights = [400, 500, 600];
}

/// Tailles de texte Inter utilisées par le prototype (DECISIONS_LOG D-09).
enum PdgTextSize {
  s9(9),
  s10(10),
  s11(11),
  s12(12),
  s13(13),
  s14(14),
  s15(15),
  s16(16),
  s17(17),
  s18(18),
  s20(20),
  s22(22),
  s26(26);

  const PdgTextSize(this.value);

  final double value;
}

/// Tailles de texte Space Grotesk utilisées par le prototype (DECISIONS_LOG D-09).
enum PdgDisplaySize {
  s12(12),
  s13(13),
  s14(14),
  s15(15),
  s16(16),
  s17(17),
  s18(18),
  s19(19),
  s20(20),
  s22(22),
  s24(24),
  s26(26),
  s28(28),
  s30(30),
  s32(32),
  s40(40),
  s44(44),
  s48(48),
  s56(56);

  const PdgDisplaySize(this.value);

  final double value;
}

/// Clés de la palette des catégories ; la base stocke `name`.
enum PdgCategoryColor {
  orange,
  blue,
  pink,
  teal,
  violet,
  yellow,
  green,
  cyan,
  indigo,
  brown,
  slate,
}

/// Opacités des teintes de catégorie.
abstract final class PdgCategoryTint {
  static const double iconBackground = 0.16;
  static const double selectedTile = 0.12;
}

/// Couleurs et ombres d’un thème, lues par `context.pdg`.
@immutable
class PdgColors extends ThemeExtension<PdgColors> {
  const PdgColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.segTrack,
    required this.line,
    required this.line2,
    required this.track,
    required this.text,
    required this.text2,
    required this.text3,
    required this.text4,
    required this.placeholder,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.chipBg,
    required this.chipFg,
    required this.spark,
    required this.onSpark,
    required this.income,
    required this.expenseBar,
    required this.statusOk,
    required this.statusWarn,
    required this.statusWarnBg,
    required this.statusOver,
    required this.statusOverText,
    required this.statusOverBg,
    required this.statusOverLine,
    required this.hatch,
    required this.goodBg,
    required this.segOn,
    required this.segOnFg,
    required this.toastBg,
    required this.toastFg,
    required this.skeleton,
    required this.skeletonHighlight,
    required this.deco1,
    required this.deco2,
    required this.categoryRest,
    required this.scrim,
    required this.palette,
    required this.cardShadow,
    required this.segOnShadow,
    required this.toastShadow,
    required this.sheetShadow,
    required this.switchThumbShadow,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color segTrack;
  final Color line;
  final Color line2;
  final Color track;
  final Color text;
  final Color text2;
  final Color text3;
  final Color text4;
  final Color placeholder;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color chipBg;
  final Color chipFg;
  final Color spark;
  final Color onSpark;
  final Color income;
  final Color expenseBar;
  final Color statusOk;
  final Color statusWarn;
  final Color statusWarnBg;
  final Color statusOver;
  final Color statusOverText;
  final Color statusOverBg;
  final Color statusOverLine;
  final Color hatch;
  final Color goodBg;
  final Color segOn;
  final Color segOnFg;
  final Color toastBg;
  final Color toastFg;
  final Color skeleton;
  final Color skeletonHighlight;
  final Color deco1;
  final Color deco2;
  final Color categoryRest;
  final Color scrim;

  /// Les 11 couleurs proposées aux catégories.
  final Map<PdgCategoryColor, Color> palette;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> segOnShadow;
  final List<BoxShadow> toastShadow;
  final List<BoxShadow> sheetShadow;
  final List<BoxShadow> switchThumbShadow;

  Color category(PdgCategoryColor key) => palette[key]!;

  Color categoryTint(
    PdgCategoryColor key, {
    double opacity = PdgCategoryTint.iconBackground,
  }) => category(key).withValues(alpha: opacity);

  static const dark = PdgColors(
    bg: Color(0xFF0A0A0F),
    surface: Color(0xFF15151C),
    surface2: Color(0xFF1E1E27),
    segTrack: Color(0xFF15151C),
    line: Color(0xFF23232E),
    line2: Color(0xFF2A2A36),
    track: Color(0xFF2A2A36),
    text: Color(0xFFF3F3F7),
    text2: Color(0xFFC4C4D2),
    text3: Color(0xFFA3A3B3),
    text4: Color(0xFF868696),
    placeholder: Color(0xFF4A4A5A),
    primary: Color(0xFF5E55F2),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF9C96FF),
    chipBg: Color(0xFF2B2766),
    chipFg: Color(0xFFC9C6FF),
    spark: Color(0xFFD4F25C),
    onSpark: Color(0xFF0A0A0F),
    income: Color(0xFF57D9A3),
    expenseBar: Color(0xFF7C74FF),
    statusOk: Color(0xFF9C96FF),
    statusWarn: Color(0xFFF5B13D),
    statusWarnBg: Color(0xFF2A2213),
    statusOver: Color(0xFFFF6B5B),
    statusOverText: Color(0xFFFF8E81),
    statusOverBg: Color(0xFF2A1614),
    statusOverLine: Color(0xFF4A2622),
    hatch: Color(0xFF5A2A26),
    goodBg: Color(0xFF13261E),
    segOn: Color(0xFFF3F3F7),
    segOnFg: Color(0xFF0A0A0F),
    toastBg: Color(0xFFF3F3F7),
    toastFg: Color(0xFF0A0A0F),
    skeleton: Color(0xFF17171F),
    skeletonHighlight: Color(0xFF24242F),
    deco1: Color(0xFF14141E),
    deco2: Color(0xFF111119),
    categoryRest: Color(0xFF4A4A5A),
    scrim: Color(0x8C05050A),
    palette: {
      PdgCategoryColor.orange: Color(0xFFF59E5B),
      PdgCategoryColor.blue: Color(0xFF4FA3F7),
      PdgCategoryColor.pink: Color(0xFFE66BA8),
      PdgCategoryColor.teal: Color(0xFF3CC6B0),
      PdgCategoryColor.violet: Color(0xFFA78BFA),
      PdgCategoryColor.yellow: Color(0xFFF4D35E),
      PdgCategoryColor.green: Color(0xFF57D9A3),
      PdgCategoryColor.cyan: Color(0xFF38BDF8),
      PdgCategoryColor.indigo: Color(0xFF8B85FF),
      PdgCategoryColor.brown: Color(0xFFC8946A),
      PdgCategoryColor.slate: Color(0xFF8A93A6),
    },
    cardShadow: [],
    segOnShadow: [],
    toastShadow: [
      BoxShadow(color: Color(0x4D000000), offset: Offset(0, 8), blurRadius: 24),
    ],
    sheetShadow: [
      BoxShadow(
        color: Color(0x40000000),
        offset: Offset(0, -8),
        blurRadius: 30,
      ),
    ],
    switchThumbShadow: [
      BoxShadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 2),
    ],
  );

  static const light = PdgColors(
    bg: Color(0xFFF5F5F8),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF0F0F5),
    segTrack: Color(0xFFE7E7EE),
    line: Color(0xFFECECF2),
    line2: Color(0xFFDCDCE5),
    track: Color(0xFFE6E6EE),
    text: Color(0xFF0E0E14),
    text2: Color(0xFF34343F),
    text3: Color(0xFF5B5B6B),
    text4: Color(0xFF6E6E7E),
    placeholder: Color(0xFFB4B4C2),
    primary: Color(0xFF5E55F2),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF4B42DE),
    chipBg: Color(0xFFE8E6FF),
    chipFg: Color(0xFF3F36C9),
    spark: Color(0xFFD4F25C),
    onSpark: Color(0xFF0A0A0F),
    income: Color(0xFF14855A),
    expenseBar: Color(0xFF6D64F5),
    statusOk: Color(0xFF5E55F2),
    statusWarn: Color(0xFFA86A00),
    statusWarnBg: Color(0xFFFFF4DD),
    statusOver: Color(0xFFD23F31),
    statusOverText: Color(0xFFC4382B),
    statusOverBg: Color(0xFFFDECEA),
    statusOverLine: Color(0xFFF5C7C1),
    hatch: Color(0xFFF7C9C3),
    goodBg: Color(0xFFE3F6EC),
    segOn: Color(0xFFFFFFFF),
    segOnFg: Color(0xFF0E0E14),
    toastBg: Color(0xFF0E0E14),
    toastFg: Color(0xFFF5F5F8),
    skeleton: Color(0xFFECECF2),
    skeletonHighlight: Color(0xFFF7F7FA),
    deco1: Color(0xFFE9E9F0),
    deco2: Color(0xFFEEEEF3),
    categoryRest: Color(0xFFB4B4C2),
    scrim: Color(0x8C05050A),
    palette: {
      PdgCategoryColor.orange: Color(0xFFE0782A),
      PdgCategoryColor.blue: Color(0xFF2F7FD6),
      PdgCategoryColor.pink: Color(0xFFCF4A8D),
      PdgCategoryColor.teal: Color(0xFF169C86),
      PdgCategoryColor.violet: Color(0xFF7B5BE0),
      PdgCategoryColor.yellow: Color(0xFFB8930A),
      PdgCategoryColor.green: Color(0xFF14855A),
      PdgCategoryColor.cyan: Color(0xFF0E8FC7),
      PdgCategoryColor.indigo: Color(0xFF5E55F2),
      PdgCategoryColor.brown: Color(0xFF9A6532),
      PdgCategoryColor.slate: Color(0xFF677085),
    },
    cardShadow: [
      BoxShadow(color: Color(0x0D0E0E14), offset: Offset(0, 1), blurRadius: 2),
    ],
    segOnShadow: [
      BoxShadow(color: Color(0x1F0E0E14), offset: Offset(0, 1), blurRadius: 3),
    ],
    toastShadow: [
      BoxShadow(color: Color(0x4D000000), offset: Offset(0, 8), blurRadius: 24),
    ],
    sheetShadow: [
      BoxShadow(
        color: Color(0x40000000),
        offset: Offset(0, -8),
        blurRadius: 30,
      ),
    ],
    switchThumbShadow: [
      BoxShadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 2),
    ],
  );

  @override
  PdgColors copyWith() => this;

  @override
  PdgColors lerp(ThemeExtension<PdgColors>? other, double t) {
    if (other is! PdgColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return PdgColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      segTrack: l(segTrack, other.segTrack),
      line: l(line, other.line),
      line2: l(line2, other.line2),
      track: l(track, other.track),
      text: l(text, other.text),
      text2: l(text2, other.text2),
      text3: l(text3, other.text3),
      text4: l(text4, other.text4),
      placeholder: l(placeholder, other.placeholder),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      accent: l(accent, other.accent),
      chipBg: l(chipBg, other.chipBg),
      chipFg: l(chipFg, other.chipFg),
      spark: l(spark, other.spark),
      onSpark: l(onSpark, other.onSpark),
      income: l(income, other.income),
      expenseBar: l(expenseBar, other.expenseBar),
      statusOk: l(statusOk, other.statusOk),
      statusWarn: l(statusWarn, other.statusWarn),
      statusWarnBg: l(statusWarnBg, other.statusWarnBg),
      statusOver: l(statusOver, other.statusOver),
      statusOverText: l(statusOverText, other.statusOverText),
      statusOverBg: l(statusOverBg, other.statusOverBg),
      statusOverLine: l(statusOverLine, other.statusOverLine),
      hatch: l(hatch, other.hatch),
      goodBg: l(goodBg, other.goodBg),
      segOn: l(segOn, other.segOn),
      segOnFg: l(segOnFg, other.segOnFg),
      toastBg: l(toastBg, other.toastBg),
      toastFg: l(toastFg, other.toastFg),
      skeleton: l(skeleton, other.skeleton),
      skeletonHighlight: l(skeletonHighlight, other.skeletonHighlight),
      deco1: l(deco1, other.deco1),
      deco2: l(deco2, other.deco2),
      categoryRest: l(categoryRest, other.categoryRest),
      scrim: l(scrim, other.scrim),
      palette: {
        for (final k in PdgCategoryColor.values)
          k: l(category(k), other.category(k)),
      },
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
      segOnShadow: BoxShadow.lerpList(segOnShadow, other.segOnShadow, t)!,
      toastShadow: BoxShadow.lerpList(toastShadow, other.toastShadow, t)!,
      sheetShadow: BoxShadow.lerpList(sheetShadow, other.sheetShadow, t)!,
      switchThumbShadow: BoxShadow.lerpList(
        switchThumbShadow,
        other.switchThumbShadow,
        t,
      )!,
    );
  }
}

/// Styles de texte, lus par `context.pdgText`.
///
/// Les styles nommés couvrent les usages récurrents du prototype ;
/// [text] et [display] donnent accès aux 22 tailles (D-09).
@immutable
class PdgTextStyles extends ThemeExtension<PdgTextStyles> {
  const PdgTextStyles(this.c);

  final PdgColors c;

  static const _tabular = [FontFeature.tabularFigures()];

  /// Space Grotesk 56/600.
  TextStyle get amountHero => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 56,
    fontWeight: FontWeight.w600,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -1.68,
    color: c.text,
    fontFeatures: _tabular,
  );

  /// Space Grotesk 40/600.
  TextStyle get amountXL => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 40,
    fontWeight: FontWeight.w600,
    height: 1.05,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.8,
    color: c.text,
    fontFeatures: _tabular,
  );

  /// Space Grotesk 44/600.
  TextStyle get wordmark => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 44,
    fontWeight: FontWeight.w600,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -1.54,
    color: c.text,
  );

  /// Space Grotesk 32/700.
  TextStyle get titleLarge => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.25,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.64,
    color: c.text,
  );

  /// Space Grotesk 28/700.
  TextStyle get titleOnboarding => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.15,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.56,
    color: c.text,
  );

  /// Space Grotesk 26/700.
  TextStyle get titleScreen => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2308,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.52,
    color: c.text,
  );

  /// Space Grotesk 18/600.
  TextStyle get titleMedium => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: c.text,
  );

  /// Space Grotesk 16/600.
  TextStyle get amountMedium => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: c.text,
    fontFeatures: _tabular,
  );

  /// Space Grotesk 28/500.
  TextStyle get pinKey => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 28,
    fontWeight: FontWeight.w500,
    color: c.text,
    fontFeatures: _tabular,
  );

  /// Space Grotesk 24/500.
  TextStyle get keypad => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 24,
    fontWeight: FontWeight.w500,
    color: c.text,
    fontFeatures: _tabular,
  );

  /// Inter 15/500.
  TextStyle get body => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: c.text,
  );

  /// Inter 15/400.
  TextStyle get bodyRegular => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    color: c.text3,
  );

  /// Inter 13/400.
  TextStyle get subtle => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: c.text3,
  );

  /// Inter 16/600.
  TextStyle get button => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: c.onPrimary,
  );

  /// Inter 14/500.
  TextStyle get segment => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: c.text3,
  );

  /// Inter 13/500.
  TextStyle get chip => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: c.text2,
  );

  /// Inter 11/600, à afficher en majuscules.
  TextStyle get overline => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.88,
    color: c.text3,
  );

  /// Inter 10/500.
  TextStyle get tabLabel => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: c.text4,
  );

  /// Style Inter de taille [size].
  ///
  /// [weight] : 400, 500, 600. [height] null : interligne de la police.
  /// [letterSpacingEm] : espacement en em. [tabular] : chiffres à chasse fixe.
  TextStyle text(
    PdgTextSize size, {
    int weight = 400,
    double? height,
    double letterSpacingEm = 0,
    bool tabular = false,
    Color? color,
  }) {
    assert(
      const [400, 500, 600].contains(weight),
      'Graisse $weight non embarquée',
    );
    return TextStyle(
      fontFamily: PdgFonts.text,
      fontSize: size.value,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: letterSpacingEm == 0 ? null : letterSpacingEm * size.value,
      color: color ?? c.text,
      fontFeatures: tabular ? _tabular : null,
    );
  }

  /// Style Space Grotesk de taille [size].
  ///
  /// [weight] : 500, 600, 700. [height] null : interligne de la police.
  /// [letterSpacingEm] : espacement en em. [tabular] : chiffres à chasse fixe.
  TextStyle display(
    PdgDisplaySize size, {
    int weight = 500,
    double? height,
    double letterSpacingEm = 0,
    bool tabular = false,
    Color? color,
  }) {
    assert(
      const [500, 600, 700].contains(weight),
      'Graisse $weight non embarquée',
    );
    return TextStyle(
      fontFamily: PdgFonts.display,
      fontSize: size.value,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: letterSpacingEm == 0 ? null : letterSpacingEm * size.value,
      color: color ?? c.text,
      fontFeatures: tabular ? _tabular : null,
    );
  }

  @override
  PdgTextStyles copyWith({PdgColors? c}) => PdgTextStyles(c ?? this.c);

  @override
  PdgTextStyles lerp(ThemeExtension<PdgTextStyles>? other, double t) =>
      other is PdgTextStyles ? PdgTextStyles(c.lerp(other.c, t)) : this;
}
