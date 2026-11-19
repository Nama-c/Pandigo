import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/features/transactions/domain/spending_split.dart';

Money xof(int minor) => Money(minor, Currency.xof);

void main() {
  test('vide sans dépense', () {
    expect(spendingSplit({}), isEmpty);
    expect(spendingSplit({'a': xof(0)}), isEmpty);
  });

  test('4 premières catégories, puis « Autres (n) »', () {
    final split = spendingSplit({
      'food': xof(40000),
      'transport': xof(20000),
      'fun': xof(15000),
      'health': xof(10000),
      'home': xof(9000),
      'gifts': xof(6000),
    });
    expect(split.map((s) => s.categoryId), [
      'food',
      'transport',
      'fun',
      'health',
      null,
    ]);
    expect(split.map((s) => s.percent), [40, 20, 15, 10, 15]);
    expect(split.last.othersCount, 2);
    expect(split.last.amount, xof(15000));
  });

  test('pas de « Autres » avec 4 catégories ou moins', () {
    final split = spendingSplit({'food': xof(2), 'fun': xof(1)});
    expect(split.map((s) => s.categoryId), ['food', 'fun']);
    expect(split.map((s) => s.percent), [67, 33]);
  });
}
