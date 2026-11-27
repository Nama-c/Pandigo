import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/budget.dart';
import '../domain/budget_insights.dart';
import '../domain/budget_providers.dart';
import 'budget_labels.dart';
import 'new_budget_controller.dart';

/// Fin de E13 : la période du budget créé (E12 s'y place) et le toast.
typedef NewBudgetOutcome = ({PeriodKind period, String message});

/// Catégories de dépense, archivées comprises (un budget garde sa catégorie
/// archivée, §5).
final _allExpenseCategoriesProvider =
    StreamProvider.autoDispose<List<Category>>(
      (ref) => ref
          .watch(categoryRepositoryProvider)
          .watchAll()
          .map(
            (all) => [
              for (final c in all)
                if (c.type == FlowType.expense) c,
            ],
          ),
    );

/// Raccourcis de limite du prototype, en unités principales (XOF, XAF).
const _quickLimits = [10000, 25000, 50000, 75000];

/// Nouveau budget (E13), feuille plein écran ouverte sur la période de E12.
/// Avec [editing], modification de la limite d'un budget (D-62) : la
/// catégorie et la période sont rappelées, pas modifiables. Se ferme avec un
/// [NewBudgetOutcome], ou `null` (X, retour).
class NewBudgetPage extends ConsumerStatefulWidget {
  const NewBudgetPage({required this.period, this.editing, super.key});

  final PeriodKind period;
  final Budget? editing;

  @override
  ConsumerState<NewBudgetPage> createState() => _NewBudgetPageState();
}

class _NewBudgetPageState extends ConsumerState<NewBudgetPage> {
  final _limit = TextEditingController();

  NewBudgetController get _controller =>
      ref.read(newBudgetControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final currency = await ref
        .read(settingsRepositoryProvider)
        .watchMainCurrency()
        .first;
    if (!mounted) return;
    final editing = widget.editing;
    if (editing != null) {
      final limit = editing.limit;
      final per = limit.currency.minorPerMajor;
      _limit.text = limit.currency.minorDigits == 0
          ? PdgDigitsFormatter.format(limit.minor)
          : '${PdgDigitsFormatter.format(limit.minor ~/ per)},'
                '${(limit.minor % per).toString().padLeft(limit.currency.minorDigits, '0')}';
      await _controller.startEdit(editing);
      return;
    }
    await _controller.start(widget.period, currency);
  }

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save(String categoryName) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context);
    final editing = ref.read(newBudgetControllerProvider)!.isEditing;
    final budget = await _controller.save();
    if (budget == null || !mounted) return;
    final limit = formatAmount(budget.limit).text;
    Navigator.of(context).pop<NewBudgetOutcome>((
      period: budget.period,
      message: editing
          ? l10n.toastBudgetLimitChanged(
              categoryName,
              limit,
              budget.period.name,
            )
          : l10n.toastBudgetCreated(categoryName, limit, budget.period.name),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(newBudgetControllerProvider);
    final c = context.pdg;
    final t = context.pdgText;
    if (form == null) return ColoredBox(color: c.bg);

    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final categories =
        ref.watch(activeCategoriesProvider(FlowType.expense)).value ??
        const <Category>[];
    // Catégories qui ont déjà un budget sur cette période (« déjà suivi »).
    final taken = {
      for (final u
          in ref.watch(budgetUsageProvider(form.period)).value ??
              const <BudgetUsage>[])
        u.budget.categoryId,
    };
    // En modification, la catégorie peut être archivée : on la cherche
    // parmi toutes.
    final all = ref.watch(_allExpenseCategoriesProvider).value ?? const [];
    final selected =
        categories.where((cat) => cat.id == form.categoryId).firstOrNull ??
        all.where((cat) => cat.id == form.categoryId).firstOrNull;
    final decimals = form.currency.minorDigits;

    Widget overline(String text) => Text(text.toUpperCase(), style: t.overline);

    final header = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.close,
            iconSize: 18,
            strokeWidth: 2.2,
            semanticLabel: l10n.newBudgetClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                form.isEditing ? l10n.editBudgetTitle : l10n.budgetsNew,
                textAlign: TextAlign.center,
                style: t.text(PdgTextSize.s15, weight: 600),
              ),
            ),
          ),
          const SizedBox(width: PdgSize.touchMin),
        ],
      ),
    );

    final period = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.newBudgetPeriod),
        const SizedBox(height: 10),
        PdgSegmented<PeriodKind>(
          semanticLabel: l10n.newBudgetPeriod,
          selected: form.period,
          onChanged: _controller.setPeriod,
          segments: [
            PdgSegment(value: PeriodKind.weekly, label: l10n.periodWeekly),
            PdgSegment(value: PeriodKind.monthly, label: l10n.periodMonthly),
          ],
        ),
      ],
    );

    final grid = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.newBudgetCategory),
        const SizedBox(height: 10),
        Semantics(
          label: l10n.newBudgetCategory,
          container: true,
          explicitChildNodes: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 3 * 8) / 4;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in categories)
                    SizedBox(
                      width: width,
                      child: PdgCategoryTile(
                        variant: PdgCategoryTileVariant.budget,
                        icon: category.icon,
                        color: category.color(c),
                        label: category.label(l10n),
                        selected: category.id == form.categoryId,
                        unavailable: taken.contains(category.id),
                        note: taken.contains(category.id)
                            ? l10n.newBudgetTaken
                            : null,
                        onPressed: () =>
                            _controller.selectCategory(category.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );

    final limitField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.newBudgetLimit),
        const SizedBox(height: 10),
        PdgTextField(
          controller: _limit,
          semanticLabel: l10n.newBudgetLimit,
          hint: '0',
          amount: true,
          suffix: form.currency.suffix,
          keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
          inputFormatters: [PdgDigitsFormatter(decimalDigits: decimals)],
          onChanged: (text) => _controller.setLimit(
            PdgDigitsFormatter.parseMinor(text, decimalDigits: decimals),
          ),
        ),
        // Raccourcis pensés pour le franc CFA : masqués en EUR et en USD
        // (D-37).
        if (decimals == 0) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in _quickLimits)
                PdgChip(
                  label: groupDigits(value),
                  onPressed: () {
                    _limit.text = PdgDigitsFormatter.format(value);
                    _controller.setLimit(value * form.currency.minorPerMajor);
                  },
                ),
            ],
          ),
        ],
      ],
    );

    final limit = form.limit;
    final preview = selected != null && limit != null && limit.isPositive
        ? _Preview(period: form.period, spent: form.alreadySpent, limit: limit)
        : null;

    final error = switch (form.error) {
      NewBudgetError.categoryMissing => l10n.newBudgetCategoryMissing,
      NewBudgetError.limitMissing => l10n.newBudgetLimitMissing,
      NewBudgetError.taken => l10n.newBudgetTakenError,
      NewBudgetError.failed => l10n.newBudgetSaveFailed,
      null => null,
    };

    // Modification : rappel de la catégorie et de la période (D-62).
    final fixed = selected == null
        ? null
        : Row(
            children: [
              PdgCategoryBadge(icon: selected.icon, color: selected.color(c)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selected.label(l10n),
                  style: t.text(PdgTextSize.s15, weight: 600),
                ),
              ),
              Text(
                form.period == PeriodKind.weekly
                    ? l10n.periodWeekly
                    : l10n.periodMonthly,
                style: t.subtle,
              ),
            ],
          );

    final content = <Widget>[
      header,
      if (form.isEditing) ?fixed else ...[period, grid],
      limitField,
      ?preview,
      if (error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: t.text(PdgTextSize.s13, color: c.statusOverText),
          ),
        ),
    ];

    return ColoredBox(
      color: c.bg,
      child: Padding(
        // Au-dessus du clavier de la limite (aucun `Scaffold` ne le gère).
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.pdgGutter,
              insets.top + 10,
              context.pdgGutter,
              insets.bottom + 32,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    constraints.maxHeight - insets.top - insets.bottom - 42,
              ),
              // Bouton en bas de l'écran (`margin-top: auto`).
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, child) in content.indexed) ...[
                        if (i > 0) const SizedBox(height: 18),
                        child,
                      ],
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: PdgButton(
                      label: form.isEditing
                          ? l10n.editBudgetSave
                          : l10n.newBudgetSave,
                      loading: form.saving,
                      onPressed: () => _save(selected?.label(l10n) ?? ''),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aperçu de E13 : carte rayon 14, marges 14, barre dans la couleur du
/// statut, « Déjà dépensé ce mois-ci : X, soit Y % de cette limite. » 13
/// `text2`.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.period,
    required this.spent,
    required this.limit,
  });

  final PeriodKind period;
  final Money spent;
  final Money limit;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final status = pdgStatus(budgetStatus(spent, limit));
    final text = l10n.newBudgetPreview(
      period.name,
      formatAmount(spent).text,
      '${budgetPercent(spent, limit)}',
    );
    return Semantics(
      container: true,
      label: text,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PdgRadius.control,
            boxShadow: c.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgBudgetBar(
                ratio: spent.minor / limit.minor,
                hatchOverflow: false,
                status: status,
              ),
              const SizedBox(height: 10),
              Text(text, style: t.text(PdgTextSize.s13, color: c.text2)),
            ],
          ),
        ),
      ),
    );
  }
}
