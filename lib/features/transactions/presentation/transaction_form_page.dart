import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_insights.dart';
import '../../budgets/domain/budget_providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/amount_entry.dart';
import '../domain/transaction.dart';
import '../domain/transaction_prefill.dart';
import '../domain/transaction_providers.dart';
import 'category_display.dart';
import 'category_picker_sheet.dart';
import 'date_picker_sheet.dart';
import 'transaction_form_controller.dart';

/// Création d'une catégorie depuis une saisie (E11 → E17).
typedef CreateCategoryFromEntry =
    Future<({String categoryId, String message})?> Function(
      FlowType type,
      String name,
    );

/// Formulaire de transaction (E09), en création ou en modification
/// ([editId]). Se ferme avec le message du toast à afficher par l'écran
/// d'origine, complété du statut du budget (§3.2), ou `null` (bouton
/// Fermer, retour).
class TransactionFormPage extends ConsumerStatefulWidget {
  const TransactionFormPage({
    required this.onCreateCategory,
    this.editId,
    this.prefill,
    this.onDictate,
    super.key,
  });

  /// Formulaire prérempli (saisie vocale, §4.4).
  final TransactionPrefill? prefill;

  /// Micro d'une nouvelle saisie : passe à la saisie vocale (§4.2) ; absent
  /// si la dictée n'est pas disponible (D-52).
  final VoidCallback? onDictate;

  /// Transaction à modifier ; `null` pour une nouvelle saisie.
  final String? editId;

  /// Crée une catégorie depuis la saisie (E17, type imposé, nom prérempli) ;
  /// renvoie la catégorie à sélectionner et le message du toast, ou `null`
  /// si E17 est fermé.
  final CreateCategoryFromEntry onCreateCategory;

  @override
  ConsumerState<TransactionFormPage> createState() =>
      _TransactionFormPageState();
}

class _TransactionFormPageState extends ConsumerState<TransactionFormPage> {
  final _description = TextEditingController();
  final _categoryScroll = ScrollController();
  late final CivilDate _today = ref.read(clockProvider).today();

  /// Catégorie de la transaction modifiée, même archivée **[V]** (§3.3).
  Category? _editedCategory;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final editId = widget.editId;
    final TransactionFormState initial;
    final prefill = widget.prefill;
    if (editId == null) {
      final currency = await ref
          .read(settingsRepositoryProvider)
          .watchMainCurrency()
          .first;
      final amount = prefill?.amount;
      initial = prefill == null
          ? TransactionFormState.create(currency: currency, today: _today)
          : TransactionFormState(
              type: prefill.type,
              entry: amount == null
                  ? AmountEntry.empty(currency)
                  : AmountEntry.of(amount),
              date: prefill.date,
              categoryId: prefill.categoryId,
              description: prefill.description,
              fromVoice: prefill.fromVoice,
              time: prefill.time,
              suggestionId: prefill.suggestionId,
            );
    } else {
      final transaction = await ref
          .read(transactionRepositoryProvider)
          .watchById(editId)
          .first;
      if (!mounted) return;
      if (transaction == null) {
        Navigator.of(context).pop();
        return;
      }
      _editedCategory = await ref
          .read(categoryRepositoryProvider)
          .findById(transaction.categoryId);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      initial = TransactionFormState.edit(
        transaction,
        title: transaction.description ?? _editedCategory?.label(l10n) ?? '',
      );
    }
    if (!mounted) return;
    _description.text = initial.description;
    ref.read(transactionFormControllerProvider.notifier).start(initial);
  }

  @override
  void dispose() {
    _description.dispose();
    _categoryScroll.dispose();
    super.dispose();
  }

  TransactionFormController get _controller =>
      ref.read(transactionFormControllerProvider.notifier);

  void _onKey(String key) => _controller.press(switch (key) {
    '000' => const ThousandKey(),
    ',' => const DecimalKey(),
    _ => DigitKey(int.parse(key)),
  });

  Future<void> _pickCategory(TransactionFormState form, String? current) async {
    final pick = await showCategoryPicker(
      context,
      type: form.type,
      selectedId: current,
    );
    if (!mounted) return;
    switch (pick) {
      case null:
        return;
      case PickedCategory(:final id):
        await _select(id);
      case NewCategoryRequested(:final name):
        final created = await widget.onCreateCategory(form.type, name);
        if (!mounted) return;
        if (created == null) {
          // E17 fermé : retour au sélecteur, comme le prototype.
          final latest = ref.read(transactionFormControllerProvider);
          if (latest != null) await _pickCategory(latest, current);
          return;
        }
        await _select(created.categoryId);
        if (created.message.isNotEmpty && mounted) {
          PdgToast.show(context, created.message, aboveTabBar: false);
        }
    }
  }

  Future<void> _select(String id) async {
    _controller.selectCategory(id);
    // La catégorie choisie passe en tête de la rangée : on y revient.
    if (_categoryScroll.hasClients) {
      await _categoryScroll.animateTo(
        0,
        duration: PdgMotion.toggle,
        curve: PdgMotion.toggleCurve,
      );
    }
  }

  Future<void> _pickDate(TransactionFormState form) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final date = await showDatePickerSheet(
      context,
      selected: form.date,
      today: _today,
    );
    if (date != null) _controller.setDate(date);
  }

  /// Effet de la saisie sur le budget de sa catégorie (D-35, D-36) ; `null`
  /// pour un revenu ou sans budget concerné.
  BudgetImpact? _impact(TransactionFormState form, String? categoryId) {
    if (categoryId == null || form.type != FlowType.expense) return null;
    final usage = budgetForExpense(
      monthly: ref.watch(budgetUsageProvider(PeriodKind.monthly)).value ?? [],
      weekly: ref.watch(budgetUsageProvider(PeriodKind.weekly)).value ?? [],
      categoryId: categoryId,
      currency: form.entry.currency,
      date: form.date,
      today: _today,
    );
    if (usage == null) return null;
    final edited = form.editing?.transaction;
    return BudgetImpact.of(
      usage,
      form.entry.amount,
      today: _today,
      replaced: edited == null || edited.type != FlowType.expense
          ? null
          : (
              categoryId: edited.categoryId,
              amount: edited.amount,
              date: edited.occurredOn,
            ),
    );
  }

  Future<void> _save(
    String? categoryId,
    BudgetImpact? impact,
    String categoryName,
  ) async {
    if (categoryId == null) return;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final editing = ref.read(transactionFormControllerProvider)!.isEditing;
    final saved = await _controller.save(categoryId: categoryId);
    if (saved == null || !mounted) return;
    final fromVoice = ref.read(transactionFormControllerProvider)!.fromVoice;
    final text = _toastFor(saved, editing, l10n, labels);
    // Statut du budget à partir de 80 % (§3.2) ; l'impact a été calculé
    // sur ce qui vient d'être enregistré.
    final PdgToastMessage message = switch (impact?.statusAfter) {
      BudgetStatus.warn => (
        text: l10n.toastWithBudgetWarn(
          text,
          categoryName,
          '${impact!.percentAfter}',
        ),
        tone: PdgToastTone.warn,
      ),
      BudgetStatus.over => (
        text: l10n.toastWithBudgetOver(
          text,
          categoryName,
          '${impact!.percentAfter}',
        ),
        tone: PdgToastTone.over,
      ),
      _ => (text: text, tone: PdgToastTone.ok),
    };
    // « … par la voix » (prototype).
    Navigator.of(context).pop<PdgToastMessage>(
      fromVoice
          ? (text: l10n.voiceSavedToast(message.text), tone: message.tone)
          : message,
    );
  }

  String _toastFor(
    Transaction saved,
    bool editing,
    AppLocalizations l10n,
    DateLabels labels,
  ) {
    final isExpense = saved.type == FlowType.expense;
    // Une opération planifiée n'apparaît pas encore dans l'historique : le
    // toast le dit (proposition, D-22 et D-24).
    if (saved.occurredOn.isAfter(_today)) {
      final date = labels.shortDay(saved.occurredOn, today: _today);
      return isExpense
          ? l10n.toastExpensePlanned(date)
          : l10n.toastIncomePlanned(date);
    }
    if (editing) return l10n.toastTransactionUpdated;
    return isExpense ? l10n.toastExpenseSaved : l10n.toastIncomeSaved;
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(transactionFormControllerProvider);
    final c = context.pdg;
    if (form == null) return ColoredBox(color: c.bg);

    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final insets = MediaQuery.paddingOf(context);
    final active =
        ref.watch(activeCategoriesProvider(form.type)).value ??
        const <Category>[];
    final categoryId = form.categoryIn(active);
    final selected =
        active.where((category) => category.id == categoryId).firstOrNull ??
        (_editedCategory?.id == categoryId ? _editedCategory : null);
    final tiles = visibleFormCategories(active, selected);
    final isExpense = form.type == FlowType.expense;

    final String? hint = switch (form.error) {
      TransactionFormError.amountMissing => l10n.formAmountMissing,
      TransactionFormError.saveFailed => l10n.formSaveFailed,
      null =>
        form.editing == null ? null : l10n.formEditing(form.editing!.title),
    };

    final header = Row(
      children: [
        PdgIconButton(
          icon: PdgUiIcon.close,
          iconSize: 18,
          strokeWidth: 2.2,
          semanticLabel: l10n.formClose,
          onPressed: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: Center(
            child: SizedBox(
              width: 210,
              child: PdgSegmented<FlowType>(
                semanticLabel: l10n.formTypeGroup,
                selected: form.type,
                onChanged: _controller.setType,
                segments: [
                  PdgSegment(value: FlowType.expense, label: l10n.typeExpense),
                  PdgSegment(value: FlowType.income, label: l10n.typeIncome),
                ],
              ),
            ),
          ),
        ),
        if (form.isEditing || form.fromVoice || widget.onDictate == null)
          const SizedBox(width: PdgSize.touchMin)
        else
          PdgIconButton(
            icon: PdgUiIcon.mic,
            semanticLabel: l10n.formToVoice,
            iconColor: c.accent,
            onPressed: widget.onDictate,
          ),
      ],
    );

    final amount = Semantics(
      label: l10n.formAmount,
      value: '${form.entry.display} ${form.entry.currency.suffix}',
      child: ExcludeSemantics(
        excluding: form.error == null,
        child: PdgAmountDisplay(
          amount: form.entry.display,
          currency: form.entry.currency.suffix,
          empty: form.entry.isEmpty,
          hint: hint,
          error: form.error != null,
          errorCount: form.errorCount,
        ),
      ),
    );

    // Défilement jusqu'au bord droit de l'écran (`margin-right: -20px`) :
    // seule cette rangée n'a pas de marge à droite.
    final categoryRow = Semantics(
      label: l10n.formCategories,
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: PdgSize.categoryTile.height + 4,
        child: ListView(
          controller: _categoryScroll,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(0, 2, context.pdgGutter, 2),
          children: [
            for (final category in tiles) ...[
              PdgCategoryTile(
                width: PdgSize.categoryTile.width,
                icon: category.icon,
                color: category.color(c),
                label: category.label(l10n),
                selected: category.id == categoryId,
                onPressed: () => _controller.selectCategory(category.id),
              ),
              const SizedBox(width: 8),
            ],
            PdgDashedTile(
              width: PdgSize.categoryTile.width,
              label: l10n.formAllCategories,
              categoryIcon: PdgCategoryIcon.grid,
              onPressed: () => _pickCategory(form, categoryId),
            ),
          ],
        ),
      ),
    );

    final yesterday = _today.addDays(-1);
    final isOther = form.date != _today && form.date != yesterday;
    final dateRow = Row(
      children: [
        Expanded(
          child: PdgTextField(
            controller: _description,
            hint: l10n.formDescriptionHint,
            semanticLabel: l10n.formDescription,
            height: 46,
            textInputAction: TextInputAction.done,
            onChanged: _controller.setDescription,
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          label: l10n.formDateGroup,
          container: true,
          explicitChildNodes: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DateChip(
                label: l10n.formToday,
                selected: form.date == _today,
                onPressed: () => _controller.setDate(_today),
              ),
              const SizedBox(width: 8),
              _DateChip(
                label: l10n.formYesterday,
                selected: form.date == yesterday,
                onPressed: () => _controller.setDate(yesterday),
              ),
              const SizedBox(width: 8),
              _DateChip(
                label: isOther
                    ? labels.shortDay(form.date, today: _today)
                    : l10n.formOtherDate,
                selected: isOther,
                onPressed: () => _pickDate(form),
              ),
            ],
          ),
        ),
      ],
    );

    final impact = _impact(form, categoryId);
    final categoryName = selected?.label(l10n) ?? '';

    final saveLabel = form.isEditing
        ? l10n.formSaveChanges
        : form.fromVoice
        ? (isExpense ? l10n.voiceConfirmExpense : l10n.voiceConfirmIncome)
        : (isExpense ? l10n.formSaveExpense : l10n.formSaveIncome);

    final content = <Widget>[
      header,
      amount,
      categoryRow,
      dateRow,
      if (impact != null)
        _BudgetImpactPreview(impact: impact, category: categoryName),
    ];
    final bottom = <Widget>[
      PdgAmountKeypad(
        decimal: form.entry.hasDecimalKey,
        onDigits: _onKey,
        onBackspace: () => _controller.press(const BackspaceKey()),
      ),
      PdgButton(
        label: saveLabel,
        loading: form.saving,
        onPressed: categoryId == null
            ? null
            : () => _save(categoryId, impact, categoryName),
      ),
    ];

    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          Padding(
            padding: EdgeInsets.only(
              left: context.pdgGutter,
              right: identical(child, categoryRow) ? 0 : context.pdgGutter,
            ),
            child: child,
          ),
        ],
      ],
    );

    return ColoredBox(
      color: c.bg,
      // Le contenu se réduit au-dessus du clavier de la description : rien ne
      // reste caché dessous (sans `Scaffold`, rien d'autre n'en tient compte).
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
              // Pavé et bouton en bas de l'écran (`margin-top: auto`).
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  column(content),
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: column(bottom),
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

/// Puce de date de E09 : hauteur 46, marges 10.
class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PdgChip(
    label: label,
    selected: selected,
    height: 46,
    horizontalPadding: 10,
    onPressed: onPressed,
  );
}

/// Aperçu de l'effet sur le budget (E09) : fond `surface`, ambre à 80 % ou
/// corail à 100 %, rayon 12, marges 10 / 12 ; barre de 6 (la part déjà
/// dépensée à 50 % d'opacité, puis la saisie) et « Alimentation : 62 % →
/// 86 % » 12 dans la couleur du statut ; en dépassement, « Dépassement de
/// … Vous pouvez quand même enregistrer. ».
class _BudgetImpactPreview extends StatelessWidget {
  const _BudgetImpactPreview({required this.impact, required this.category});

  final BudgetImpact impact;
  final String category;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final status = switch (impact.statusAfter) {
      BudgetStatus.ok => PdgBudgetStatus.ok,
      BudgetStatus.warn => PdgBudgetStatus.warn,
      BudgetStatus.over => PdgBudgetStatus.over,
    };
    final color = c.budgetStatus(status);
    final text = l10n.formImpact(
      category,
      '${impact.percentBefore}',
      '${impact.percentAfter}',
    );
    final over = status == PdgBudgetStatus.over
        ? l10n.formImpactOver(formatAmount(impact.overBy).text)
        : null;
    return Semantics(
      container: true,
      liveRegion: true,
      label: [text, ?over].join('. '),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: switch (status) {
              PdgBudgetStatus.over => c.statusOverBg,
              PdgBudgetStatus.warn => c.statusWarnBg,
              PdgBudgetStatus.ok => c.surface,
            },
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: PdgBudgetBar(
                      ratio: impact.ratioAfter,
                      hatchOverflow: false,
                      priorRatio: impact.ratioBefore.clamp(0, 1),
                      status: status,
                      height: 6,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Un nom long se coupe avant d'écraser la barre.
                  Flexible(
                    flex: 3,
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.text(
                        PdgTextSize.s12,
                        tabular: true,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              if (over != null) ...[
                const SizedBox(height: 6),
                Text(
                  over,
                  style: t.text(PdgTextSize.s12, color: c.statusOverText),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
