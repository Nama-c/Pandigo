import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/presentation/history_view.dart';

Transaction tx(
  String id,
  FlowType type,
  int amount,
  String category,
  CivilDate day, {
  String? description,
  Currency currency = Currency.xof,
}) => Transaction(
  id: id,
  type: type,
  amount: Money(amount, currency),
  categoryId: category,
  description: description,
  occurredOn: day,
  occurredTime: CivilTime(12, 0),
  source: TransactionSource.manual,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  deletedAt: null,
);

void main() {
  final today = CivilDate(2026, 11, 14);
  final yesterday = CivilDate(2026, 11, 13);
  const names = {
    'transport': 'Transport',
    'leisure': 'Loisirs',
    'salary': 'Salaire',
    'education': 'Éducation',
  };
  // Déjà triée par jour puis heure décroissants, comme le repository.
  final history = [
    tx('1', FlowType.expense, 3500, 'transport', today, description: 'Taxi'),
    tx('2', FlowType.income, 150000, 'salary', today),
    tx(
      '3',
      FlowType.expense,
      12000,
      'leisure',
      yesterday,
      description: 'Cinéma',
    ),
    tx('4', FlowType.expense, 8000, 'education', yesterday),
  ];

  HistoryView build({
    HistoryFilter filter = HistoryFilter.all,
    String query = '',
    List<Transaction>? from,
  }) => buildHistory(
    from ?? history,
    filter: filter,
    query: query,
    categoryName: (id) => names[id],
  );

  test('regroupement par jour et solde net du jour', () {
    final view = build();
    expect(view.count, 4);
    expect(view.days.map((d) => d.date), [today, yesterday]);
    expect(view.days.first.net, {
      Currency.xof: const Money(146500, Currency.xof),
    });
    expect(view.days.last.net, {
      Currency.xof: const Money(-20000, Currency.xof),
    });
  });

  test('totaux selon le filtre', () {
    expect(
      build().totals[Currency.xof],
      const FlowTotals(
        income: Money(150000, Currency.xof),
        expense: Money(23500, Currency.xof),
      ),
    );
    final expenses = build(filter: HistoryFilter.expense);
    expect(expenses.count, 3);
    expect(expenses.totals[Currency.xof]!.income.isZero, isTrue);
    final income = build(filter: HistoryFilter.income);
    expect(income.count, 1);
    expect(income.days.single.date, today);
  });

  test('recherche : description et catégorie, sans casse ni accents', () {
    expect(build(query: 'TAXI').count, 1);
    expect(build(query: 'cinema').days.single.transactions.single.id, '3');
    // Nom de la catégorie, même sans description.
    expect(build(query: 'educ').days.single.transactions.single.id, '4');
    expect(build(query: 'loisirs').count, 1);
    expect(build(query: '  sal ').count, 1);
  });

  test('aucune donnée, ou aucun résultat', () {
    final empty = build(from: const []);
    expect(empty.isEmpty, isTrue);
    expect(empty.hasNoResult, isFalse);
    final none = build(query: 'zzz');
    expect(none.isEmpty, isFalse);
    expect(none.hasNoResult, isTrue);
  });

  test('les devises ne s\'additionnent jamais', () {
    final view = build(
      from: [
        ...history,
        tx(
          '5',
          FlowType.expense,
          1250,
          'leisure',
          yesterday,
          currency: Currency.eur,
        ),
      ],
    );
    expect(view.totals.keys, {Currency.xof, Currency.eur});
    expect(view.totals[Currency.eur]!.expense, const Money(1250, Currency.eur));
    expect(view.days.last.net.length, 2);
  });
}
