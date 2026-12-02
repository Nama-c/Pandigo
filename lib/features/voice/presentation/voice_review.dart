import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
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
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../../transactions/domain/transaction_rules.dart';
import '../domain/voice_session.dart';
import 'voice_display.dart';
import 'voice_widgets.dart';

/// Choix d'une catégorie dans le sélecteur E11 (« Toutes »), ouvert depuis
/// [context], celui de l'écran de vérification (sous le navigateur).
typedef VoicePickCategory =
    Future<String?> Function(
      BuildContext context,
      FlowType type,
      String? selectedId,
    );

/// Vérification (E10, §4.4) : citation de la phrase, type et montant en 48
/// (toucher le montant ouvre E09), carte des champs (type, catégorie avec
/// sa raison, description, date, devise), effet sur le budget, « Rien n'est
/// enregistré avant votre confirmation. », « Modifier » et « Confirmer ».
class VoiceReviewView extends ConsumerStatefulWidget {
  const VoiceReviewView({
    required this.review,
    required this.onClose,
    required this.onRestart,
    required this.onEdit,
    required this.onChange,
    required this.pickCategory,
    required this.onSaved,
    super.key,
  });

  final VoiceReview review;
  final VoidCallback onClose;
  final VoidCallback onRestart;
  final ValueChanged<VoiceDraft> onEdit;
  final void Function(VoiceDraft Function(VoiceDraft draft)) onChange;
  final VoicePickCategory pickCategory;
  final ValueChanged<PdgToastMessage> onSaved;

  @override
  ConsumerState<VoiceReviewView> createState() => _VoiceReviewViewState();
}

class _VoiceReviewViewState extends ConsumerState<VoiceReviewView> {
  late final _description = TextEditingController(
    text: widget.review.draft.description,
  );
  bool _saving = false;
  bool _failed = false;

  VoiceDraft get _draft => widget.review.draft;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  BudgetImpact? _impact(CivilDate today, String? categoryId) {
    if (categoryId == null || _draft.type != FlowType.expense) return null;
    final usage = budgetForExpense(
      monthly: ref.watch(budgetUsageProvider(PeriodKind.monthly)).value ?? [],
      weekly: ref.watch(budgetUsageProvider(PeriodKind.weekly)).value ?? [],
      categoryId: categoryId,
      currency: _draft.amount.currency,
      date: _draft.date,
      today: today,
    );
    return usage == null
        ? null
        : BudgetImpact.of(usage, _draft.amount, today: today);
  }

  Future<void> _confirm(
    String categoryId,
    BudgetImpact? impact,
    String categoryName,
  ) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _failed = false;
    });
    final result = await ref
        .read(transactionRepositoryProvider)
        .create(
          TransactionDraft(
            type: _draft.type,
            amount: _draft.amount,
            categoryId: categoryId,
            description: cleanDescription(_description.text),
            occurredOn: _draft.date,
            occurredTime: CivilTime.fromDateTime(ref.read(clockProvider).now()),
            source: TransactionSource.voice,
          ),
        );
    if (!mounted) return;
    if (result is Err) {
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    final base = _draft.type == FlowType.expense
        ? l10n.toastExpenseSaved
        : l10n.toastIncomeSaved;
    final PdgToastMessage message = switch (impact?.statusAfter) {
      BudgetStatus.warn => (
        text: l10n.toastWithBudgetWarn(
          base,
          categoryName,
          '${impact!.percentAfter}',
        ),
        tone: PdgToastTone.warn,
      ),
      BudgetStatus.over => (
        text: l10n.toastWithBudgetOver(
          base,
          categoryName,
          '${impact!.percentAfter}',
        ),
        tone: PdgToastTone.over,
      ),
      _ => (text: base, tone: PdgToastTone.ok),
    };
    widget.onSaved((
      text: l10n.voiceSavedToast(message.text),
      tone: message.tone,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final today = CivilDate.today(ref.watch(clockProvider));
    final draft = _draft;
    final isExpense = draft.type == FlowType.expense;
    final active =
        ref.watch(activeCategoriesProvider(draft.type)).value ??
        const <Category>[];
    final all = ref.watch(voiceCategoriesProvider).value ?? const <Category>[];
    // Comme E09 : sans catégorie choisie (après un changement de type), la
    // première catégorie active du type (§3.2).
    final categoryId =
        draft.categoryId ?? (active.isEmpty ? null : active.first.id);
    final selected = all.where((cat) => cat.id == categoryId).firstOrNull;
    // 5 puces, la catégorie choisie toujours visible.
    final chips = [
      ?selected,
      ...active.where((cat) => cat.id != selected?.id),
    ].take(5).toList();
    final impact = _impact(today, categoryId);
    final categoryName = selected == null
        ? ''
        : voiceCategoryLabel(l10n, selected);
    final amount = formatAmount(draft.amount);

    Widget fieldLabel(String text) =>
        Text(text, style: t.text(PdgTextSize.s14, color: c.text3));
    Widget divider() => Container(height: 1, color: c.line);

    final fields = PdgCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Row(
              children: [
                fieldLabel(l10n.voiceFieldType),
                const Spacer(),
                SizedBox(
                  width: 196,
                  child: PdgSegmented<FlowType>(
                    semanticLabel: l10n.voiceFieldType,
                    trackColor: c.surface2,
                    selected: draft.type,
                    onChanged: (type) =>
                        widget.onChange((d) => d.copyWith(type: type)),
                    segments: [
                      PdgSegment(
                        value: FlowType.expense,
                        label: l10n.typeExpense,
                      ),
                      PdgSegment(
                        value: FlowType.income,
                        label: l10n.typeIncome,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    fieldLabel(l10n.voiceFieldCategory),
                    const Spacer(),
                    if (draft.keyword != null)
                      Flexible(
                        child: Text(
                          l10n.voiceReason(draft.keyword!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.text(PdgTextSize.s12, color: c.text4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in chips)
                      PdgCategoryChip(
                        icon: voiceCategoryIcon(cat),
                        color: voiceCategoryColor(c, cat),
                        label: voiceCategoryLabel(l10n, cat),
                        selected: cat.id == categoryId,
                        onPressed: () => widget.onChange(
                          (d) => d.copyWith(categoryId: () => cat.id),
                        ),
                      ),
                    PdgChip(
                      label: l10n.voiceAllCategories,
                      leading: PdgIcon.category(
                        PdgCategoryIcon.grid,
                        size: 16,
                        color: c.accent,
                      ),
                      onPressed: () async {
                        final id = await widget.pickCategory(
                          context,
                          draft.type,
                          categoryId,
                        );
                        if (id != null) {
                          widget.onChange(
                            (d) => d.copyWith(categoryId: () => id),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: PdgTextField(
              controller: _description,
              label: l10n.voiceFieldDescription,
              filled: true,
              height: 46,
              onChanged: (text) =>
                  widget.onChange((d) => d.copyWith(description: text)),
            ),
          ),
          divider(),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Row(
              children: [
                fieldLabel(l10n.voiceFieldDate),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      // Une date dite (« le 19 de ce mois ») reste visible
                      // et choisie à côté des raccourcis.
                      if (draft.date.isBefore(today.addDays(-2)) ||
                          draft.date.isAfter(today))
                        PdgChip(
                          label: DateLabels(
                            l10n,
                          ).shortDay(draft.date, today: today),
                          height: 34,
                          horizontalPadding: 10,
                          selected: true,
                          onPressed: () {},
                        ),
                      for (final (offset, label) in [
                        (0, l10n.formToday),
                        (-1, l10n.formYesterday),
                        (-2, l10n.voiceDayBefore),
                      ])
                        PdgChip(
                          label: label,
                          height: 34,
                          horizontalPadding: 10,
                          selected: draft.date == today.addDays(offset),
                          onPressed: () => widget.onChange(
                            (d) => d.copyWith(date: today.addDays(offset)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          divider(),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                fieldLabel(l10n.voiceFieldCurrency),
                const Spacer(),
                Text(switch (draft.amount.currency.code) {
                  'XOF' => l10n.currencyXofShort,
                  'XAF' => l10n.currencyXafShort,
                  'EUR' => l10n.currencyEurShort,
                  _ => l10n.currencyUsdShort,
                }, style: t.text(PdgTextSize.s15, weight: 500)),
              ],
            ),
          ),
        ],
      ),
    );

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.pdgGutter,
              insets.top + 10,
              context.pdgGutter,
              insets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      PdgIconButton(
                        icon: PdgUiIcon.close,
                        iconSize: 18,
                        strokeWidth: 2.2,
                        semanticLabel: l10n.voiceReviewCancelA11y,
                        onPressed: widget.onClose,
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l10n.voiceReviewTitle,
                            textAlign: TextAlign.center,
                            style: t.text(PdgTextSize.s15, weight: 600),
                          ),
                        ),
                      ),
                      PdgIconButton(
                        icon: PdgUiIcon.mic,
                        semanticLabel: l10n.voiceRestartA11y,
                        iconColor: c.accent,
                        onPressed: widget.onRestart,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PdgCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: PdgIcon(
                          PdgUiIcon.mic,
                          size: 18,
                          color: c.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: VoiceTranscript(
                          text: widget.review.parse.text,
                          spans: widget.review.parse.spans,
                          size: 15,
                          color: c.text2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  (isExpense ? l10n.typeExpense : l10n.typeIncome)
                      .toUpperCase(),
                  textAlign: TextAlign.center,
                  style: t.overline.copyWith(
                    color: isExpense ? c.text3 : c.income,
                  ),
                ),
                const SizedBox(height: 6),
                PdgPressable(
                  semanticLabel: '${l10n.voiceAmountA11y}, ${amount.text}',
                  onPressed: () => widget.onEdit(
                    draft.copyWith(description: _description.text),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: amount.number,
                          style: t
                              .display(
                                PdgDisplaySize.s48,
                                weight: 600,
                                tabular: true,
                                color: isExpense ? c.text : c.income,
                              )
                              .copyWith(letterSpacing: -1.44, height: 1),
                        ),
                        TextSpan(
                          text: ' ${amount.suffix}',
                          style: t.text(PdgTextSize.s18, color: c.text3),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.voiceAmountHint,
                  textAlign: TextAlign.center,
                  style: t.subtle,
                ),
                if (draft.severalAmounts) ...[
                  const SizedBox(height: 10),
                  Text(
                    l10n.voiceSeveralAmounts,
                    textAlign: TextAlign.center,
                    style: t.text(PdgTextSize.s13, color: c.statusWarn),
                  ),
                ],
                const SizedBox(height: 16),
                fields,
                if (impact != null) ...[
                  const SizedBox(height: 16),
                  _Impact(impact: impact, category: categoryName),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PdgIcon(PdgUiIcon.shield, size: 15, color: c.text3),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.voiceNothingSaved,
                        style: t.text(PdgTextSize.s13, color: c.text3),
                      ),
                    ),
                  ],
                ),
                if (_failed) ...[
                  const SizedBox(height: 10),
                  Text(
                    l10n.formSaveFailed,
                    textAlign: TextAlign.center,
                    style: t.text(PdgTextSize.s13, color: c.statusOverText),
                  ),
                ],
                const SizedBox(height: 16),
                _Actions(
                  edit: PdgButton(
                    variant: PdgButtonVariant.secondary,
                    label: l10n.voiceEdit,
                    onPressed: () => widget.onEdit(
                      draft.copyWith(description: _description.text),
                    ),
                  ),
                  confirmLabel: isExpense
                      ? l10n.voiceConfirmExpense
                      : l10n.voiceConfirmIncome,
                  confirm: PdgButton(
                    label: isExpense
                        ? l10n.voiceConfirmExpense
                        : l10n.voiceConfirmIncome,
                    loading: _saving,
                    onPressed: categoryId == null
                        ? null
                        : () => _confirm(categoryId, impact, categoryName),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Effet sur le budget, comme l'aperçu de E09 (§3.2).
class _Impact extends StatelessWidget {
  const _Impact({required this.impact, required this.category});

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

/// « Modifier » et « Confirmer » côte à côte (prototype), l'un sous l'autre
/// quand le libellé de confirmation ne tient pas (grande police, écran
/// étroit) : jamais tronqué.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.edit,
    required this.confirm,
    required this.confirmLabel,
  });

  final Widget edit;
  final Widget confirm;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: confirmLabel, style: context.pdgText.button),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final width = painter.width;
        painter.dispose();
        // Largeur du bouton côte à côte (flex 16 sur 26), moins son padding.
        final available = (constraints.maxWidth - 10) * 16 / 26 - 32;
        if (width <= available) {
          return Row(
            children: [
              Expanded(flex: 10, child: edit),
              const SizedBox(width: 10),
              Expanded(flex: 16, child: confirm),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [confirm, const SizedBox(height: 10), edit],
        );
      },
    );
  }
}
