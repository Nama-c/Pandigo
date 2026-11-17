import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/category.dart';
import '../domain/category_providers.dart';
import 'category_display.dart';
import 'category_edit_page.dart';

/// Toutes les catégories, archivées comprises, dans l'ordre de référence.
final allCategoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// Nombre de transactions actives par catégorie.
final categoryCountsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchCountsByCategory(),
);

/// Ouvre E17 : en création (type de l'onglet) si [editId] est nul.
typedef OpenCategoryEditor =
    Future<CategoryEditOutcome?> Function({
      required FlowType type,
      String? editId,
    });

/// Gestion des catégories (E16) : onglets Dépenses / Revenus, « Mes
/// catégories », « Catégories Pandigo », « Archivées » repliables avec
/// « Restaurer ».
class CategoriesPage extends ConsumerStatefulWidget {
  const CategoriesPage({required this.openEditor, super.key});

  final OpenCategoryEditor openEditor;

  @override
  ConsumerState<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends ConsumerState<CategoriesPage> {
  FlowType _tab = FlowType.expense;
  bool _showArchived = false;

  Future<void> _open({String? editId}) async {
    final outcome = await widget.openEditor(type: _tab, editId: editId);
    if (outcome == null || !mounted) return;
    setState(() {
      _tab = outcome.type;
      if (outcome.archived) _showArchived = true;
    });
    if (outcome.message.isEmpty) return;
    PdgToast.show(
      context,
      outcome.message,
      tone: outcome.archived ? PdgToastTone.neutral : PdgToastTone.ok,
      aboveTabBar: false,
    );
  }

  Future<void> _restore(Category category) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(categoryRepositoryProvider)
        .unarchive(category.id);
    if (!mounted) return;
    PdgToast.show(
      context,
      result is Ok
          ? l10n.toastCategoryRestored(category.label(l10n))
          : l10n.toastActionFailed,
      tone: result is Ok ? PdgToastTone.ok : PdgToastTone.over,
      aboveTabBar: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final all = ref.watch(allCategoriesProvider).value ?? const <Category>[];
    final counts = ref.watch(categoryCountsProvider).value ?? const {};

    int activeOf(FlowType type) =>
        all.where((cat) => cat.type == type && !cat.isArchived).length;
    final ofTab = all.where((cat) => cat.type == _tab).toList();
    final custom = ofTab.where((cat) => cat.isCustom && !cat.isArchived);
    final presets = ofTab.where((cat) => cat.isPreset && !cat.isArchived);
    final archived = ofTab.where((cat) => cat.isArchived).toList();
    final isExpense = _tab == FlowType.expense;

    Widget overline(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
      child: Text(text.toUpperCase(), style: t.overline),
    );

    Widget list(Iterable<Category> categories) => PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          for (final (i, category) in categories.indexed)
            _CategoryRow(
              category: category,
              subtitle: category.isCustom
                  ? l10n.categoriesCustomCount(counts[category.id] ?? 0)
                  : l10n.categoriesCount(counts[category.id] ?? 0),
              divider: i > 0,
              onPressed: () => _open(editId: category.id),
            ),
        ],
      ),
    );

    final items = <Widget>[
      SizedBox(
        height: 44,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            PdgIconButton(
              icon: PdgUiIcon.chevronLeft,
              semanticLabel: l10n.detailBack,
              strokeWidth: 2.2,
              onPressed: () => Navigator.of(context).pop(),
            ),
            PdgIconButton(
              icon: PdgUiIcon.plus,
              primary: true,
              strokeWidth: 2.4,
              semanticLabel: l10n.categoriesNew,
              onPressed: _open,
            ),
          ],
        ),
      ),
      Semantics(
        header: true,
        child: Text(l10n.categoriesTitle, style: t.titleLarge),
      ),
      PdgSegmented<FlowType>(
        selected: _tab,
        onChanged: (type) => setState(() => _tab = type),
        segments: [
          PdgSegment(
            value: FlowType.expense,
            label: l10n.categoriesTabExpense(activeOf(FlowType.expense)),
          ),
          PdgSegment(
            value: FlowType.income,
            label: l10n.categoriesTabIncome(activeOf(FlowType.income)),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          isExpense ? l10n.categoriesHintExpense : l10n.categoriesHintIncome,
          style: t.subtle,
        ),
      ),
      overline(l10n.categoriesMine),
      if (custom.isEmpty)
        PdgEmptyState(
          compact: true,
          icon: PdgUiIcon.plus,
          title: l10n.categoriesNoCustom,
          body: isExpense
              ? l10n.categoriesNoCustomExpense
              : l10n.categoriesNoCustomIncome,
          actionLabel: l10n.categoriesCreate,
          onAction: _open,
        )
      else
        list(custom),
      overline(l10n.categoriesPandigo),
      list(presets),
      if (archived.isNotEmpty) ...[
        PdgPressable(
          onPressed: () => setState(() => _showArchived = !_showArchived),
          semanticLabel:
              '${l10n.categoriesArchived(archived.length)}, '
              '${_showArchived ? l10n.categoriesHide : l10n.categoriesShow}',
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PdgSize.touchMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.categoriesArchived(archived.length).toUpperCase(),
                      style: t.overline,
                    ),
                  ),
                  Text(
                    _showArchived ? l10n.categoriesHide : l10n.categoriesShow,
                    style: t.text(
                      PdgTextSize.s14,
                      weight: 500,
                      color: c.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_showArchived)
          PdgCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                for (final (i, category) in archived.indexed)
                  _ArchivedRow(
                    category: category,
                    subtitle: l10n.categoriesArchivedCount(
                      counts[category.id] ?? 0,
                    ),
                    divider: i > 0,
                    onRestore: () => _restore(category),
                  ),
              ],
            ),
          ),
      ],
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            PdgSpace.screenGutter,
            insets.top + 10,
            PdgSpace.screenGutter,
            insets.bottom + 40,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => items[i],
        ),
      ),
    );
  }
}

/// Ligne de catégorie (`.row`) : pastille, nom 15/500, sous-titre, chevron.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.subtitle,
    required this.divider,
    required this.onPressed,
  });

  final Category category;
  final String subtitle;
  final bool divider;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final name = category.label(l10n);
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: '$name, $subtitle',
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            PdgCategoryBadge(icon: category.icon, color: category.color(c)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: t.body),
                  const SizedBox(height: 2),
                  Text(subtitle, style: t.subtle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            PdgIcon(
              PdgUiIcon.chevronRight,
              size: 16,
              strokeWidth: 2.4,
              color: c.text3,
            ),
          ],
        ),
      ),
    );
  }
}

/// Catégorie archivée : pastille grise (`text4` sur `surface2`), nom
/// `text2`, « N opérations conservées », « Restaurer » (36, rayon 10,
/// `chipBg` / `chipFg` 13/600).
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({
    required this.category,
    required this.subtitle,
    required this.divider,
    required this.onRestore,
  });

  final Category category;
  final String subtitle;
  final bool divider;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final name = category.label(l10n);
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      decoration: divider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            )
          : null,
      child: Row(
        children: [
          PdgCategoryBadge(
            icon: category.icon,
            color: c.text4,
            background: c.surface2,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: t.body.copyWith(color: c.text2)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: t.subtle),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          PdgPressable(
            onPressed: onRestore,
            semanticLabel: l10n.categoriesRestoreItem(name),
            child: SizedBox(
              height: PdgSize.touchMin,
              child: Center(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.chipBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    l10n.categoriesRestore,
                    style: t.text(
                      PdgTextSize.s13,
                      weight: 600,
                      color: c.chipFg,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
