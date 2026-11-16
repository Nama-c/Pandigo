// Pandigo — thème unifié iOS / Android.
//
// Principe : on n’utilise ni l’apparence Material ni Cupertino par défaut.
// MaterialApp sert uniquement de conteneur (navigation, localisation) ;
// chaque composant Pdg* lit ses couleurs via `context.pdg` et ses styles via `context.pdgText`.

import 'package:flutter/material.dart';

import 'pandigo_tokens.dart';

enum BudgetStatus { ok, warn, over }

enum PdgCategoryKey {
  food,
  transport,
  leisure,
  bills,
  shopping,
  health,
  communication,
  income,
  rest,
}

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
    required this.categories,
    required this.cardShadow,
  });

  final Color bg, surface, surface2, segTrack, line, line2, track;
  final Color text, text2, text3, text4, placeholder;
  final Color primary, onPrimary, accent, chipBg, chipFg, spark, onSpark;
  final Color income, expenseBar;
  final Color statusOk,
      statusWarn,
      statusWarnBg,
      statusOver,
      statusOverText,
      statusOverBg,
      statusOverLine,
      hatch,
      goodBg;
  final Color segOn, segOnFg, toastBg, toastFg, skeleton, skeletonHighlight;
  final Map<PdgCategoryKey, Color> categories;
  final List<BoxShadow> cardShadow;

  Color category(PdgCategoryKey key) => categories[key]!;
  Color categoryTint(PdgCategoryKey key, {double opacity = 0.16}) =>
      category(key).withValues(alpha: opacity);

  Color status(BudgetStatus s) => switch (s) {
    BudgetStatus.ok => statusOk,
    BudgetStatus.warn => statusWarn,
    BudgetStatus.over => statusOver,
  };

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
    categories: {
      PdgCategoryKey.food: Color(0xFFF59E5B),
      PdgCategoryKey.transport: Color(0xFF4FA3F7),
      PdgCategoryKey.leisure: Color(0xFFE66BA8),
      PdgCategoryKey.bills: Color(0xFF3CC6B0),
      PdgCategoryKey.shopping: Color(0xFFA78BFA),
      PdgCategoryKey.health: Color(0xFFF4D35E),
      PdgCategoryKey.communication: Color(0xFF8A93A6),
      PdgCategoryKey.income: Color(0xFF57D9A3),
      PdgCategoryKey.rest: Color(0xFF4A4A5A),
    },
    cardShadow: [],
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
    categories: {
      PdgCategoryKey.food: Color(0xFFE0782A),
      PdgCategoryKey.transport: Color(0xFF2F7FD6),
      PdgCategoryKey.leisure: Color(0xFFCF4A8D),
      PdgCategoryKey.bills: Color(0xFF169C86),
      PdgCategoryKey.shopping: Color(0xFF7B5BE0),
      PdgCategoryKey.health: Color(0xFFB8930A),
      PdgCategoryKey.communication: Color(0xFF677085),
      PdgCategoryKey.income: Color(0xFF14855A),
      PdgCategoryKey.rest: Color(0xFFB4B4C2),
    },
    cardShadow: [
      BoxShadow(color: Color(0x0D0E0E14), blurRadius: 2, offset: Offset(0, 1)),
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
      categories: {
        for (final k in PdgCategoryKey.values)
          k: l(category(k), other.category(k)),
      },
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
    );
  }
}

@immutable
class PdgTextStyles extends ThemeExtension<PdgTextStyles> {
  const PdgTextStyles(this.c);

  final PdgColors c;

  static const _tabular = [FontFeature.tabularFigures()];

  TextStyle get amountHero => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 56,
    height: 1.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.68,
    color: c.text,
    fontFeatures: _tabular,
  );
  TextStyle get amountXL => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 38,
    height: 1.05,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.76,
    color: c.text,
    fontFeatures: _tabular,
  );
  TextStyle get titleLarge => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 32,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.64,
    color: c.text,
  );
  TextStyle get titleOnboarding => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.56,
    color: c.text,
  );
  TextStyle get titleMedium => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: c.text,
  );
  TextStyle get amountMedium => TextStyle(
    fontFamily: PdgFonts.display,
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: c.text,
    fontFeatures: _tabular,
  );
  TextStyle get body => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 15,
    height: 1.47,
    fontWeight: FontWeight.w500,
    color: c.text,
  );
  TextStyle get bodyRegular => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: c.text3,
  );
  TextStyle get subtle => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 13,
    height: 1.38,
    fontWeight: FontWeight.w400,
    color: c.text3,
  );
  TextStyle get button => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    color: c.onPrimary,
  );
  TextStyle get overline => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 11,
    height: 1.27,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.88,
    color: c.text3,
  );
  TextStyle get tabLabel => TextStyle(
    fontFamily: PdgFonts.text,
    fontSize: 10,
    height: 1.2,
    fontWeight: FontWeight.w500,
    color: c.text4,
  );

  @override
  PdgTextStyles copyWith({PdgColors? c}) => PdgTextStyles(c ?? this.c);

  @override
  PdgTextStyles lerp(ThemeExtension<PdgTextStyles>? other, double t) =>
      other is PdgTextStyles ? PdgTextStyles(c.lerp(other.c, t)) : this;
}

abstract final class PandigoTheme {
  static ThemeData dark() => _build(Brightness.dark, PdgColors.dark);
  static ThemeData light() => _build(Brightness.light, PdgColors.light);

  static ThemeData _build(Brightness b, PdgColors c) {
    return ThemeData(
      brightness: b,
      useMaterial3: true,
      fontFamily: PdgFonts.text,
      scaffoldBackgroundColor: c.bg,
      // Neutralise les effets Material visibles (ripple, splash) : feedback par opacité dans les composants Pdg.
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: b,
        primary: c.primary,
        onPrimary: c.onPrimary,
        secondary: c.spark,
        onSecondary: c.onSpark,
        error: c.statusOver,
        onError: c.onPrimary,
        surface: c.surface,
        onSurface: c.text,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.spark,
        selectionColor: c.primary.withValues(alpha: 0.3),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // Même transition sur les deux plateformes.
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      extensions: [c, PdgTextStyles(c)],
    );
  }
}

extension PdgThemeContext on BuildContext {
  PdgColors get pdg => Theme.of(this).extension<PdgColors>()!;
  PdgTextStyles get pdgText => Theme.of(this).extension<PdgTextStyles>()!;
}

/// Statut d’un budget à partir du ratio dépensé / limite.
BudgetStatus budgetStatus(int spent, int limit) {
  if (limit <= 0) return BudgetStatus.ok;
  final r = spent / limit;
  if (r >= PdgBudgetRules.overThreshold) return BudgetStatus.over;
  if (r >= PdgBudgetRules.warnThreshold) return BudgetStatus.warn;
  return BudgetStatus.ok;
}
