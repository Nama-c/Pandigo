import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/complete_setup.dart';
import 'setup_controller.dart';

/// Configuration facultative en 3 étapes (E03) ; chaque étape est passable
/// **[V]**. [onBack] ramène à la présentation (retour à l'étape 1) ;
/// [onFinished] reçoit le message du toast de bienvenue.
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({required this.onBack, required this.onFinished, super.key});

  final VoidCallback onBack;
  final ValueChanged<String> onFinished;

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  final _limit = TextEditingController();

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  SetupController get _controller => ref.read(setupControllerProvider.notifier);

  void _back() {
    if (!_controller.back()) widget.onBack();
  }

  Future<void> _finish({required bool createBudget}) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await _controller.finish(createBudget: createBudget);
    if (outcome == null || !mounted) return;
    final budget = outcome.budget;
    var message = l10n.toastWelcome;
    if (budget != null) {
      final categories =
          ref.read(activeCategoriesProvider(FlowType.expense)).value ?? [];
      final category = categories.where((c) => c.id == budget.categoryId);
      if (category.isNotEmpty) {
        message = l10n.toastWelcomeWithBudget(_name(l10n, category.first));
      }
    }
    widget.onFinished(message);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(setupControllerProvider);
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final (title, body) = switch (state.step) {
      0 => (l10n.setupCurrencyTitle, l10n.setupCurrencyBody),
      1 => (l10n.setupFavoritesTitle, l10n.setupFavoritesBody),
      _ => (l10n.setupBudgetTitle, l10n.setupBudgetBody),
    };

    final header = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.setupBack,
            strokeWidth: 2.2,
            onPressed: _back,
          ),
          Expanded(
            child: Text(
              l10n.setupStep(state.step + 1),
              textAlign: TextAlign.center,
              style: t.subtle,
            ),
          ),
          _TextLink(
            label: l10n.introSkip,
            onPressed: state.step < 2
                ? _controller.next
                : () => _finish(createBudget: false),
          ),
        ],
      ),
    );

    final content = <Widget>[
      header,
      const SizedBox(height: 12),
      PdgStepProgress(
        current: state.step + 1,
        semanticLabel: l10n.setupProgress,
      ),
      const SizedBox(height: 18),
      Semantics(
        header: true,
        child: Text(
          title,
          // `.ttl` à 28/34 (E03).
          style: t.display(
            PdgDisplaySize.s28,
            weight: 700,
            height: 34 / 28,
            letterSpacingEm: -0.02,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(body, style: t.text(PdgTextSize.s15, height: 1.5, color: c.text3)),
      const SizedBox(height: 18),
      ...switch (state.step) {
        0 => _currencyStep(state),
        1 => _favoritesStep(state),
        _ => _budgetStep(state),
      },
    ];
    final actions = <Widget>[
      const SizedBox(height: 18),
      PdgButton(
        label: state.step < 2 ? l10n.setupContinue : l10n.setupBudgetCreate,
        loading: state.saving,
        onPressed: state.step < 2
            ? _controller.next
            : () => _finish(createBudget: true),
      ),
      if (state.step != 1) ...[
        const SizedBox(height: 4),
        PdgButton(
          variant: PdgButtonVariant.text,
          label: state.step == 0 ? l10n.setupSkipAll : l10n.setupBudgetSkip,
          onPressed: () => _finish(createBudget: false),
        ),
      ],
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: ColoredBox(
        color: c.bg,
        // Le contenu se réduit au-dessus du clavier : les boutons restent
        // accessibles pendant la saisie de la limite (sans `Scaffold`, rien
        // d'autre ne tient compte du clavier). `paddingOf` vaut alors 0 en bas.
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.only(
                top: insets.top + 10,
                bottom: insets.bottom + 32,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      constraints.maxHeight - insets.top - insets.bottom - 42,
                ),
                // Boutons en bas de l'écran (`margin-top: auto`), sans mesure
                // intrinsèque : la colonne fait au moins la hauteur visible.
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: content.map(_Bleed.pad).toList(),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: actions.map(_Bleed.pad).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Étape 1

  List<Widget> _currencyStep(SetupState state) {
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final theme = ref.watch(themePreferenceProvider).value;
    return [
      PdgRadioList<Currency>(
        semanticLabel: l10n.setupCurrencyGroup,
        selected: state.currency,
        onChanged: _controller.selectCurrency,
        options: [
          for (final currency in Currency.values)
            PdgRadioOption(
              value: currency,
              label: _currencyLabel(l10n, currency).$1,
              subtitle: _currencyLabel(l10n, currency).$2,
            ),
        ],
      ),
      const SizedBox(height: 18),
      Text(l10n.appearanceTitle.toUpperCase(), style: t.overline),
      const SizedBox(height: 10),
      PdgSegmented<ThemePreference>(
        semanticLabel: l10n.appearanceTitle,
        // Sombre tant que rien n'est choisi (D-19).
        selected: theme ?? ThemePreference.dark,
        onChanged: (preference) =>
            ref.read(settingsRepositoryProvider).setThemePreference(preference),
        segments: [
          PdgSegment(value: ThemePreference.dark, label: l10n.appearanceDark),
          PdgSegment(value: ThemePreference.light, label: l10n.appearanceLight),
          PdgSegment(
            value: ThemePreference.system,
            label: l10n.appearanceSystem,
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(l10n.appearanceHint, style: t.subtle),
    ];
  }

  static (String, String) _currencyLabel(
    AppLocalizations l10n,
    Currency currency,
  ) => switch (currency.code) {
    'XOF' => (l10n.currencyXofLabel, l10n.currencyXofDetail),
    'XAF' => (l10n.currencyXafLabel, l10n.currencyXafDetail),
    'EUR' => (l10n.currencyEurLabel, l10n.currencyEurDetail),
    _ => (l10n.currencyUsdLabel, l10n.currencyUsdDetail),
  };

  // ------------------------------------------------------------ Étape 2

  List<Widget> _favoritesStep(SetupState state) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final categories =
        ref.watch(activeCategoriesProvider(FlowType.expense)).value ?? [];
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 2 * 10) / 3;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final category in categories)
                PdgCategoryTile(
                  width: width,
                  variant: PdgCategoryTileVariant.preference,
                  icon: _icon(category),
                  color: _color(c, category),
                  label: _name(l10n, category),
                  selected: state.favorites.contains(category.id),
                  onPressed: () => _controller.toggleFavorite(category.id),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 18),
      Semantics(
        liveRegion: true,
        child: Text(
          l10n.setupFavoritesCount(state.favorites.length),
          textAlign: TextAlign.center,
          style: t.subtle,
        ),
      ),
    ];
  }

  // ------------------------------------------------------------ Étape 3

  List<Widget> _budgetStep(SetupState state) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final categories = [
      ...ref.watch(activeCategoriesProvider(FlowType.expense)).value ?? [],
    ];
    // Favorites choisies à l'étape 2 d'abord, puis l'ordre de référence.
    categories.sort((a, b) {
      final fa = state.favorites.contains(a.id) ? 0 : 1;
      final fb = state.favorites.contains(b.id) ? 0 : 1;
      return fa != fb ? fa - fb : a.sortOrder - b.sortOrder;
    });
    final failure = state.failure;
    final error = switch (failure) {
      SetupBudgetCategoryMissing() => l10n.setupBudgetCategoryMissing,
      SetupBudgetLimitMissing() ||
      SetupBudgetRejected() => l10n.setupBudgetLimitMissing,
      null => null,
    };
    return [
      PdgSegmented<PeriodKind>(
        selected: state.period,
        onChanged: _controller.selectPeriod,
        segments: [
          PdgSegment(value: PeriodKind.weekly, label: l10n.periodWeekly),
          PdgSegment(value: PeriodKind.monthly, label: l10n.periodMonthly),
        ],
      ),
      const SizedBox(height: 18),
      Text(l10n.setupBudgetCategory.toUpperCase(), style: t.overline),
      const SizedBox(height: 10),
      // Défilement horizontal jusqu'au bord droit de l'écran
      // (`margin-right: -24px`).
      _Bleed(
        child: SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(0, 2, 24, 2),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final category = categories[i];
              return PdgCategoryChip(
                icon: _icon(category),
                color: _color(c, category),
                label: _name(l10n, category),
                selected: state.budgetCategoryId == category.id,
                onPressed: () => _controller.selectBudgetCategory(category.id),
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(l10n.setupBudgetLimit.toUpperCase(), style: t.overline),
      const SizedBox(height: 10),
      PdgTextField(
        controller: _limit,
        semanticLabel: l10n.setupBudgetLimit,
        hint: '0',
        amount: true,
        suffix: state.currency.suffix,
        keyboardType: TextInputType.number,
        inputFormatters: const [PdgDigitsFormatter()],
        onChanged: (text) =>
            _controller.setLimit(PdgDigitsFormatter.parse(text)),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in const [25000, 50000, 75000, 100000])
            PdgChip(
              label: groupDigits(value),
              onPressed: () {
                _limit.text = PdgDigitsFormatter.format(value);
                _controller.setLimit(value);
              },
            ),
        ],
      ),
      if (error != null) ...[
        const SizedBox(height: 18),
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: t.text(PdgTextSize.s13, color: c.statusOverText),
          ),
        ),
      ],
    ];
  }

  // ------------------------------------------------------------ Outils

  static String _name(AppLocalizations l10n, Category category) =>
      (category.presetKey == null
          ? null
          : presetCategoryName(l10n, category.presetKey!)) ??
      category.name;

  static PdgCategoryIcon _icon(Category category) =>
      PdgCategoryIcon.values.asNameMap()[category.iconKey] ??
      PdgCategoryIcon.other;

  static Color _color(PdgColors c, Category category) {
    final key = PdgCategoryColor.values.asNameMap()[category.colorKey];
    return key == null ? c.categoryRest : c.category(key);
  }
}

/// Lien texte de l'en-tête (« Passer ») : 15/500 `text3`, hauteur 44.
class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PdgPressable(
    onPressed: onPressed,
    semanticLabel: label,
    child: SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          child: Text(
            label,
            style: context.pdgText.text(
              PdgTextSize.s15,
              weight: 500,
              color: context.pdg.text3,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Bloc qui va jusqu'au bord droit de l'écran ; les autres blocs ont les
/// marges de 24 de la page.
class _Bleed extends StatelessWidget {
  const _Bleed({required this.child});

  final Widget child;

  static const double _margin = 24;

  /// Applique les marges de la page à [widget].
  static Widget pad(Widget widget) => widget is _Bleed
      ? Padding(
          padding: const EdgeInsets.only(left: _margin),
          child: widget,
        )
      : Padding(
          padding: const EdgeInsets.symmetric(horizontal: _margin),
          child: widget,
        );

  @override
  Widget build(BuildContext context) => child;
}
