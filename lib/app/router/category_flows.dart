import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/categories/domain/category.dart';
import '../../features/categories/presentation/category_edit_page.dart';
import '../../features/transactions/presentation/category_picker_sheet.dart';
import 'app_router.dart';

/// Ouvre E17 : en création du type [type] si [editId] est nul, sinon en
/// modification ; [fromEntry] impose le type et préremplit le nom ([name]).
Future<CategoryEditOutcome?> openCategoryEditor(
  BuildContext context, {
  required FlowType type,
  String? editId,
  bool fromEntry = false,
  String name = '',
}) => context.push<CategoryEditOutcome>(
  editId == null
      ? Uri(
          path: AppRoutes.newCategory,
          queryParameters: {
            'type': type.storageKey,
            if (fromEntry) 'entry': '1',
            if (name.isNotEmpty) 'name': name,
          },
        ).toString()
      : AppRoutes.editCategory(editId),
);

/// Création depuis une saisie (E11 « + Nouvelle ») : la catégorie créée,
/// restaurée ou réutilisée, et le message du toast.
Future<({String categoryId, String message})?> createCategoryFromEntry(
  BuildContext context,
  FlowType type,
  String name,
) async {
  final outcome = await openCategoryEditor(
    context,
    type: type,
    fromEntry: true,
    name: name,
  );
  if (outcome == null) return null;
  return (categoryId: outcome.categoryId, message: outcome.message);
}

/// Sélecteur de catégorie (E11) hors du formulaire de transaction (lignes
/// d'un import) : catégorie choisie, ou créée depuis « + Nouvelle ».
Future<String?> pickCategoryFor(
  BuildContext context,
  FlowType type,
  String? selectedId,
) async {
  final pick = await showCategoryPicker(
    context,
    type: type,
    selectedId: selectedId,
  );
  if (!context.mounted) return null;
  switch (pick) {
    case null:
      return null;
    case PickedCategory(:final id):
      return id;
    case NewCategoryRequested(:final name):
      return (await createCategoryFromEntry(context, type, name))?.categoryId;
  }
}
