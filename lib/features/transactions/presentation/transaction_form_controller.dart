import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../categories/domain/category.dart';
import '../../payment_detection/domain/payment_detection_providers.dart';
import '../domain/amount_entry.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';
import '../domain/transaction_rules.dart';

/// Erreur affichée sous le montant (E09).
enum TransactionFormError {
  /// « Saisissez un montant supérieur à 0 », avec secousse.
  amountMissing,

  /// Échec inattendu de l'enregistrement (proposition).
  saveFailed,
}

/// État du formulaire de transaction (E09). Rien n'est écrit avant
/// l'enregistrement **[V]**.
@immutable
final class TransactionFormState {
  const TransactionFormState({
    required this.type,
    required this.entry,
    required this.date,
    this.categoryId,
    this.description = '',
    this.editing,
    this.error,
    this.errorCount = 0,
    this.saving = false,
    this.fromVoice = false,
    this.time,
    this.suggestionId,
  });

  /// Nouvelle saisie : dépense par défaut, datée du jour.
  TransactionFormState.create({
    required Currency currency,
    required CivilDate today,
  }) : this(
         type: FlowType.expense,
         entry: AmountEntry.empty(currency),
         date: today,
       );

  /// Modification : tous les champs saisis de [transaction] ; l'heure
  /// d'origine est conservée **[V]** (§3.3).
  TransactionFormState.edit(Transaction transaction, {required String title})
    : this(
        type: transaction.type,
        entry: AmountEntry.of(transaction.amount),
        date: transaction.occurredOn,
        categoryId: transaction.categoryId,
        description: transaction.description ?? '',
        editing: (transaction: transaction, title: title),
      );

  final FlowType type;
  final AmountEntry entry;

  /// Catégorie choisie ; `null` : la première catégorie active du type
  /// (§3.2).
  final String? categoryId;
  final String description;
  final CivilDate date;

  /// Transaction modifiée et son titre affiché ; `null` en création.
  final ({Transaction transaction, String title})? editing;
  final TransactionFormError? error;

  /// Incrémenté à chaque erreur de montant, pour rejouer la secousse.
  final int errorCount;
  final bool saving;

  /// Saisie dictée (mode `voice` de E09).
  final bool fromVoice;

  /// Heure imposée (notification) ; `null` : l'heure de l'enregistrement.
  final CivilTime? time;

  /// Suggestion de paiement acceptée à l'enregistrement (§3.20).
  final String? suggestionId;

  bool get isEditing => editing != null;

  /// Catégorie retenue parmi [active] (catégories actives du type, favorites
  /// d'abord) : la catégorie choisie, sinon la première.
  String? categoryIn(List<Category> active) =>
      categoryId ?? (active.isEmpty ? null : active.first.id);

  TransactionFormState copyWith({
    FlowType? type,
    AmountEntry? entry,
    String? Function()? categoryId,
    String? description,
    CivilDate? date,
    TransactionFormError? Function()? error,
    int? errorCount,
    bool? saving,
  }) => TransactionFormState(
    type: type ?? this.type,
    entry: entry ?? this.entry,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    description: description ?? this.description,
    date: date ?? this.date,
    editing: editing,
    error: error == null ? this.error : error(),
    errorCount: errorCount ?? this.errorCount,
    saving: saving ?? this.saving,
    fromVoice: fromVoice,
    time: time,
    suggestionId: suggestionId,
  );
}

/// Tuiles de catégorie du formulaire (§5.7) : 6 au plus parmi [active]
/// (favorites d'abord), la catégorie [selected] toujours visible, même
/// archivée en modification **[V]** (§3.3).
List<Category> visibleFormCategories(
  List<Category> active,
  Category? selected, {
  int count = 6,
}) {
  final all = [
    if (selected != null && !active.any((c) => c.id == selected.id)) selected,
    ...active,
  ];
  final visible = all.take(count).toList();
  if (selected != null && !visible.any((c) => c.id == selected.id)) {
    return [selected, ...all.where((c) => c.id != selected.id).take(count - 1)];
  }
  return visible;
}

/// Contrôleur du formulaire : orchestre le domaine, sans règle propre.
class TransactionFormController extends Notifier<TransactionFormState?> {
  @override
  TransactionFormState? build() => null;

  /// Ouvre le formulaire avec [initial] (création ou modification).
  void start(TransactionFormState initial) => state = initial;

  TransactionFormState get _form => state!;

  void press(AmountKey key) {
    final entry = _form.entry.press(key);
    if (entry == _form.entry && _form.error == null) return;
    state = _form.copyWith(entry: entry, error: () => null);
  }

  /// Change de type : la catégorie bascule sur la première catégorie active
  /// du nouveau type **[V]** (§3.2).
  void setType(FlowType type) {
    if (type == _form.type) return;
    state = _form.copyWith(type: type, categoryId: () => null);
  }

  void selectCategory(String id) =>
      state = _form.copyWith(categoryId: () => id);

  void setDescription(String text) => state = _form.copyWith(description: text);

  /// N'importe quel jour passé ou futur (v1.1, D-22).
  void setDate(CivilDate date) => state = _form.copyWith(date: date);

  /// Enregistre la transaction dans la catégorie [categoryId] (celle des
  /// tuiles). Renvoie la transaction enregistrée, ou `null` si le formulaire
  /// affiche une erreur.
  Future<Transaction?> save({required String categoryId}) async {
    final form = _form;
    if (form.saving) return null;
    final amount = form.entry.amount;
    if (checkAmount(amount) != null) {
      state = form.copyWith(
        error: () => TransactionFormError.amountMissing,
        errorCount: form.errorCount + 1,
      );
      return null;
    }
    state = form.copyWith(saving: true, error: () => null);
    final editing = form.editing?.transaction;
    final draft = TransactionDraft(
      type: form.type,
      amount: amount,
      categoryId: categoryId,
      description: cleanDescription(form.description),
      occurredOn: form.date,
      // Création : l'heure courante **[V]** ; modification : l'heure
      // d'origine.
      occurredTime:
          editing?.occurredTime ??
          form.time ??
          CivilTime.fromDateTime(ref.read(clockProvider).now()),
      source:
          editing?.source ??
          (form.suggestionId != null
              ? TransactionSource.notification
              : form.fromVoice
              ? TransactionSource.voice
              : TransactionSource.manual),
    );
    final repository = ref.read(transactionRepositoryProvider);
    final result = editing == null
        ? await repository.create(draft)
        : await repository.update(editing.id, draft);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        final suggestionId = form.suggestionId;
        if (editing == null && suggestionId != null) {
          await ref
              .read(paymentDetectionRepositoryProvider)
              .accept(suggestionId, value.id);
          if (!ref.mounted) return null;
        }
        state = _form.copyWith(saving: false);
        return value;
      case Err():
        state = _form.copyWith(
          saving: false,
          error: () => TransactionFormError.saveFailed,
        );
        return null;
    }
  }
}

final transactionFormControllerProvider =
    NotifierProvider.autoDispose<
      TransactionFormController,
      TransactionFormState?
    >(TransactionFormController.new);
