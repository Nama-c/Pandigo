import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../budgets/domain/budget_providers.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/category.dart';
import '../domain/category_name.dart';
import '../domain/category_providers.dart';
import '../domain/category_repository.dart';
import 'archive_sheet.dart';
import 'category_display.dart';
import 'category_labels.dart';

/// Résultat de E17, rendu à l'écran d'origine qui affiche le toast.
typedef CategoryEditOutcome = ({
  /// Catégorie créée, modifiée, restaurée ou réutilisée.
  String categoryId,
  FlowType type,
  String message,

  /// La catégorie vient d'être archivée (E16 déplie ses archivées).
  bool archived,
});

/// Créer ou modifier une catégorie (E17).
///
/// - Création depuis E16 : type libre, préréglé sur l'onglet ([type]).
/// - Création depuis une saisie ([fromEntry]) : type imposé, nom prérempli
///   avec le texte cherché ; en cas de doublon actif, « Utiliser « … » ».
/// - Modification ([editId]) : type affiché, nom verrouillé pour une
///   catégorie Pandigo, « Archiver la catégorie » (E18).
class CategoryEditPage extends ConsumerStatefulWidget {
  const CategoryEditPage({
    required this.type,
    this.editId,
    this.fromEntry = false,
    this.initialName = '',
    super.key,
  });

  final FlowType type;
  final String? editId;
  final bool fromEntry;
  final String initialName;

  @override
  ConsumerState<CategoryEditPage> createState() => _CategoryEditPageState();
}

/// Erreur du nom : vide, ou doublon (avec la catégorie existante).
sealed class _NameError {
  const _NameError();
}

final class _Empty extends _NameError {
  const _Empty();
}

final class _Taken extends _NameError {
  const _Taken(this.existing);
  final Category existing;
}

final class _Failed extends _NameError {
  const _Failed();
}

class _CategoryEditPageState extends ConsumerState<CategoryEditPage> {
  // Le texte cherché est tronqué à 24 caractères, comme le prototype.
  late final _name = TextEditingController(
    text: String.fromCharCodes(
      widget.initialName.trim().runes.take(categoryNameMaxLength),
    ),
  );
  late FlowType _type = widget.type;
  late String _icon = _defaultIcon(widget.type);
  late String _color = _defaultColor(widget.type);
  Category? _editing;
  _NameError? _error;
  bool _saving = false;

  bool get _isEdit => widget.editId != null;

  /// Valeurs par défaut **[V]** (§5.2) : dépense = Courses et Indigo ;
  /// revenu = Travail et Vert.
  static String _defaultIcon(FlowType type) =>
      type == FlowType.expense ? 'food' : 'briefcase';
  static String _defaultColor(FlowType type) =>
      type == FlowType.expense ? 'indigo' : 'green';

  @override
  void initState() {
    super.initState();
    final id = widget.editId;
    if (id != null) _load(id);
  }

  Future<void> _load(String id) async {
    final category = await ref.read(categoryRepositoryProvider).findById(id);
    if (!mounted) return;
    if (category == null) {
      Navigator.of(context).pop();
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _editing = category;
      _type = category.type;
      _icon = category.iconKey;
      _color = category.colorKey;
      _name.text = category.label(l10n);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pop(String id, String message, {bool archived = false}) =>
      Navigator.of(context).pop<CategoryEditOutcome>((
        categoryId: id,
        type: _type,
        message: message,
        archived: archived,
      ));

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(categoryRepositoryProvider);
    final name = cleanCategoryName(_name.text);
    final editing = _editing;
    final nameEditable = editing == null || editing.isCustom;
    if (nameEditable && name.isEmpty) {
      setState(() => _error = const _Empty());
      return;
    }
    setState(() => _saving = true);
    final result = editing == null
        ? await repository.create(
            name: name,
            type: _type,
            iconKey: _icon,
            colorKey: _color,
          )
        : await repository.update(
            editing.id,
            name: editing.isCustom ? name : null,
            iconKey: _icon,
            colorKey: _color,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok(:final value):
        _pop(
          value.id,
          editing == null
              ? l10n.toastCategoryCreated(value.label(l10n))
              : l10n.toastCategoryUpdated,
        );
      case Err(failure: CategoryNameTaken(:final existing)):
        setState(() => _error = _Taken(existing));
      case Err(failure: CategoryNameEmpty()):
        setState(() => _error = const _Empty());
      case Err():
        setState(() => _error = const _Failed());
    }
  }

  /// « Restaurer « … » plutôt » : sort le doublon archivé des archives.
  Future<void> _restoreDuplicate(Category existing) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(categoryRepositoryProvider)
        .unarchive(existing.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        _pop(existing.id, l10n.toastCategoryRestored(existing.label(l10n)));
      case Err():
        setState(() => _error = const _Failed());
    }
  }

  Future<void> _archive() async {
    final editing = _editing;
    if (editing == null) return;
    final l10n = AppLocalizations.of(context);
    final today = ref.read(clockProvider).today();
    final counts = await ref
        .read(transactionRepositoryProvider)
        .watchCountsByCategory()
        .first;
    final budgets = ref.read(budgetRepositoryProvider);
    final usages = [
      ...await budgets.watchUsage(PeriodKind.monthly, today: today).first,
      ...await budgets.watchUsage(PeriodKind.weekly, today: today).first,
    ];
    if (!mounted) return;
    final confirmed = await showArchiveCategorySheet(
      context,
      name: editing.label(l10n),
      operations: counts[editing.id] ?? 0,
      hasBudget: usages.any((u) => u.budget.categoryId == editing.id),
    );
    if (confirmed != true || !mounted) return;
    final result = await ref
        .read(categoryRepositoryProvider)
        .archive(editing.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        _pop(
          editing.id,
          l10n.toastCategoryArchived(editing.label(l10n)),
          archived: true,
        );
      case Err():
        setState(() => _error = const _Failed());
    }
  }

  String? _errorText(AppLocalizations l10n) => switch (_error) {
    null => null,
    _Empty() => l10n.categoryNameEmpty,
    _Failed() => l10n.categorySaveFailed,
    _Taken(:final existing) => switch ((existing.isArchived, _type)) {
      (false, FlowType.expense) => l10n.categoryNameTakenExpense(
        existing.label(l10n),
      ),
      (false, FlowType.income) => l10n.categoryNameTakenIncome(
        existing.label(l10n),
      ),
      (true, FlowType.expense) => l10n.categoryNameTakenArchivedExpense(
        existing.label(l10n),
      ),
      (true, FlowType.income) => l10n.categoryNameTakenArchivedIncome(
        existing.label(l10n),
      ),
    },
  };

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final editing = _editing;
    if (_isEdit && editing == null) return ColoredBox(color: c.bg);

    final color = categoryColorOf(c, _color);
    final isExpense = _type == FlowType.expense;
    final typeLabel = isExpense ? l10n.typeExpense : l10n.typeIncome;
    final nameLocked = editing != null && editing.isPreset;
    final typeLocked = editing != null || widget.fromEntry;
    final name = _name.text.trim();
    final error = _error;

    Widget overline(String text) => Text(text.toUpperCase(), style: t.overline);

    final header = SizedBox(
      height: 44,
      child: Row(
        children: [
          PdgIconButton(
            icon: PdgUiIcon.close,
            iconSize: 18,
            strokeWidth: 2.2,
            semanticLabel: l10n.formClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                _isEdit ? l10n.categoryEditTitle : l10n.categoryNewTitle,
                textAlign: TextAlign.center,
                style: t.text(PdgTextSize.s15, weight: 600),
              ),
            ),
          ),
          const SizedBox(width: PdgSize.touchMin),
        ],
      ),
    );

    // Aperçu en direct : pastille de 68 (teinte à 16 %), nom, badge du type.
    final preview = ExcludeSemantics(
      child: Column(
        children: [
          AnimatedContainer(
            duration: PdgMotion.toggle,
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: PdgCategoryTint.iconBackground),
              borderRadius: BorderRadius.circular(20),
            ),
            child: PdgIcon.category(
              categoryIconOf(_icon),
              size: 32,
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name.isEmpty ? l10n.categoryNamePlaceholder : name,
            textAlign: TextAlign.center,
            style: t.display(
              PdgDisplaySize.s20,
              weight: 600,
              color: name.isEmpty ? c.text4 : c.text,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isExpense ? c.surface2 : c.goodBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              typeLabel,
              style: t.text(
                PdgTextSize.s12,
                weight: 600,
                color: isExpense ? c.text2 : c.income,
              ),
            ),
          ),
        ],
      ),
    );

    final type = typeLocked
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: PdgIcon(PdgUiIcon.lock, size: 16, color: c.text3),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.categoryTypeLocked(
                      typeLabel,
                      editing != null
                          ? l10n.categoryTypeLockedEdit
                          : l10n.categoryTypeLockedEntry,
                    ),
                    style: t.text(
                      PdgTextSize.s13,
                      height: 1.45,
                      color: c.text3,
                    ),
                  ),
                ),
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              overline(l10n.categoryType),
              const SizedBox(height: 8),
              PdgSegmented<FlowType>(
                semanticLabel: l10n.categoryType,
                selected: _type,
                onChanged: (value) => setState(() {
                  _type = value;
                  _error = null;
                }),
                segments: [
                  PdgSegment(value: FlowType.expense, label: l10n.typeExpense),
                  PdgSegment(value: FlowType.income, label: l10n.typeIncome),
                ],
              ),
            ],
          );

    final taken = error is _Taken ? error.existing : null;
    final nameField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.categoryName),
        const SizedBox(height: 8),
        if (nameLocked) ...[
          PdgTextField(
            controller: _name,
            semanticLabel: l10n.categoryName,
            large: true,
            filled: true,
            enabled: false,
          ),
          const SizedBox(height: 8),
          Text(l10n.categoryNameLocked, style: t.subtle),
        ] else ...[
          PdgTextField(
            controller: _name,
            semanticLabel: l10n.categoryName,
            hint: l10n.categoryNameHint,
            large: true,
            maxLength: categoryNameMaxLength,
            errorText: _errorText(l10n),
            counter: l10n.categoryNameCount(nameLength(_name.text)),
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() => _error = null),
          ),
          if (taken != null && taken.isArchived)
            _DuplicateAction(
              label: l10n.categoryRestoreDuplicate(taken.label(l10n)),
              onPressed: () => _restoreDuplicate(taken),
            )
          else if (taken != null && widget.fromEntry)
            _DuplicateAction(
              label: l10n.categoryUseDuplicate(taken.label(l10n)),
              onPressed: () => _pop(taken.id, ''),
            ),
        ],
      ],
    );

    final icons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.categoryIcon),
        const SizedBox(height: 10),
        Semantics(
          label: l10n.categoryIcon,
          container: true,
          explicitChildNodes: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 5 * 8) / 6;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final key in customCategoryIcons)
                    _IconChoice(
                      width: width,
                      icon: categoryIconOf(key),
                      label: categoryIconName(l10n, key),
                      color: color,
                      selected: key == _icon,
                      onPressed: () => setState(() => _icon = key),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );

    final colors = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        overline(l10n.categoryColor),
        const SizedBox(height: 12),
        Semantics(
          label: l10n.categoryColor,
          container: true,
          explicitChildNodes: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final key in categoryColors)
                  _ColorChoice(
                    color: categoryColorOf(c, key),
                    label: categoryColorName(l10n, key),
                    selected: key == _color,
                    onPressed: () => setState(() => _color = key),
                  ),
              ],
            ),
          ),
        ),
      ],
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PdgButton(
          label: _isEdit ? l10n.categorySaveAction : l10n.categoryCreateAction,
          loading: _saving,
          onPressed: _save,
        ),
        if (_isEdit) ...[
          const SizedBox(height: 4),
          PdgButton(
            variant: PdgButtonVariant.destructiveText,
            icon: PdgUiIcon.archive,
            label: l10n.categoryArchiveAction,
            onPressed: _archive,
          ),
        ],
      ],
    );

    final content = [header, preview, type, nameField, icons, colors];
    return ColoredBox(
      color: c.bg,
      child: Padding(
        // Au-dessus du clavier du nom (aucun `Scaffold` ne le gère).
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              PdgSpace.screenGutter,
              insets.top + 10,
              PdgSpace.screenGutter,
              insets.bottom + 32,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    constraints.maxHeight - insets.top - insets.bottom - 42,
              ),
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
                    padding: const EdgeInsets.only(top: 26),
                    child: actions,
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

/// Bouton sous le nom en cas de doublon : 40, rayon 12, `chipBg` /
/// `chipFg` 14/600, aligné à gauche.
class _DuplicateAction extends StatelessWidget {
  const _DuplicateAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Align(
      alignment: Alignment.centerLeft,
      child: PdgPressable(
        onPressed: onPressed,
        semanticLabel: label,
        child: SizedBox(
          height: PdgSize.touchMin,
          child: Center(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.chipBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                label,
                style: t.text(PdgTextSize.s14, weight: 600, color: c.chipFg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icône de la grille : hauteur 48, rayon 12, bordure de 2 dans la couleur
/// choisie et fond teinté à 14 % quand elle est sélectionnée, sinon
/// `surface` ; icône de 20 (`text2` non sélectionnée).
class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.width,
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final double width;
  final PdgCategoryIcon icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return PdgPressable(
      onPressed: onPressed,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: PdgMotion.toggle,
        width: width,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0),
            width: 2,
          ),
          boxShadow: c.cardShadow,
        ),
        child: PdgIcon.category(
          icon,
          size: 20,
          color: selected ? color : c.text2,
        ),
      ),
    );
  }
}

/// Pastille de couleur : 36 (cible de 44), anneau `bg` de 3 puis couleur de
/// 2 quand elle est choisie, coche blanche de 16.
class _ColorChoice extends StatelessWidget {
  const _ColorChoice({
    required this.color,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return PdgPressable(
      onPressed: onPressed,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      semanticLabel: label,
      child: SizedBox(
        width: PdgSize.touchMin,
        height: PdgSize.touchMin,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: selected
                  ? [
                      BoxShadow(color: c.bg, spreadRadius: 3),
                      BoxShadow(color: color, spreadRadius: 5),
                    ]
                  : null,
            ),
            child: selected
                ? const PdgIcon(
                    PdgUiIcon.check,
                    size: 16,
                    strokeWidth: 3,
                    color: Color(0xFFFFFFFF),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
