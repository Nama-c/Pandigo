import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_name.dart';
import '../../categories/domain/category_providers.dart';
import 'category_display.dart';

/// Choix fait dans le sélecteur (E11).
sealed class CategoryPick {
  const CategoryPick();
}

/// Une catégorie existante.
final class PickedCategory extends CategoryPick {
  const PickedCategory(this.id);
  final String id;
}

/// « + Nouvelle » ou « Créer « texte » » : créer une catégorie (E17) du
/// type de la transaction, nommée [name] (le texte cherché).
final class NewCategoryRequested extends CategoryPick {
  const NewCategoryRequested(this.name);
  final String name;
}

/// Ouvre le sélecteur de catégorie (E11) pour une transaction de [type] ;
/// `null` si la feuille est fermée.
Future<CategoryPick?> showCategoryPicker(
  BuildContext context, {
  required FlowType type,
  String? selectedId,
}) => showPdgSheet<CategoryPick>(
  context,
  builder: (context) =>
      _CategoryPickerSheet(type: type, selectedId: selectedId),
);

/// Feuille de 80 % de hauteur au plus : titre, badge du type, recherche
/// insensible à la casse et aux accents, grille de 4 colonnes des catégories
/// actives du type (favorites d'abord) et tuile de création **[V]**.
///
class _CategoryPickerSheet extends ConsumerStatefulWidget {
  const _CategoryPickerSheet({required this.type, this.selectedId});

  final FlowType type;
  final String? selectedId;

  @override
  ConsumerState<_CategoryPickerSheet> createState() =>
      _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends ConsumerState<_CategoryPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final isExpense = widget.type == FlowType.expense;
    final query = normalizeName(_query);
    final categories =
        (ref.watch(activeCategoriesProvider(widget.type)).value ?? const [])
            .where(
              (category) =>
                  query.isEmpty ||
                  normalizeName(category.label(l10n)).contains(query),
            )
            .toList();
    final trimmed = _query.trim();

    final header = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l10n.pickerTitle,
              style: t.display(PdgDisplaySize.s20, weight: 600),
            ),
          ),
        ),
        Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isExpense ? c.surface2 : c.goodBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isExpense ? l10n.pickerKindExpense : l10n.pickerKindIncome,
            style: t.text(
              PdgTextSize.s12,
              weight: 600,
              color: isExpense ? c.text2 : c.income,
            ),
          ),
        ),
      ],
    );

    final grid = LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final width = (constraints.maxWidth - 3 * gap) / 4;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: PdgCategoryTile(
                  variant: PdgCategoryTileVariant.picker,
                  icon: category.icon,
                  color: category.color(c),
                  label: category.label(l10n),
                  selected: category.id == widget.selectedId,
                  onPressed: () =>
                      Navigator.of(context).pop(PickedCategory(category.id)),
                ),
              ),
            SizedBox(
              width: width,
              child: PdgDashedTile(
                height: PdgCategoryTileVariant.picker.height,
                label: trimmed.isEmpty
                    ? l10n.pickerNew
                    : l10n.pickerCreate(trimmed),
                uiIcon: PdgUiIcon.plus,
                emphasized: true,
                onPressed: () =>
                    Navigator.of(context).pop(NewCategoryRequested(trimmed)),
              ),
            ),
          ],
        );
      },
    );

    final bottom = (media.padding.bottom + 10).clamp(30.0, double.infinity);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l10n.pickerTitle,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (media.size.height - media.viewInsets.bottom) * 0.8,
        ),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: media.viewInsets.bottom),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PdgRadius.sheet,
            boxShadow: c.sheetShadow,
          ),
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.line2,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              header,
              const SizedBox(height: 14),
              PdgSearchField(
                filled: true,
                hint: l10n.pickerSearch,
                semanticLabel: l10n.pickerSearch,
                onChanged: (text) => setState(() => _query = text),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(2),
                  child: grid,
                ),
              ),
              if (categories.isEmpty) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.pickerEmpty,
                    textAlign: TextAlign.center,
                    style: t.subtle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
