import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_repository.dart';
import 'package:pandigo/features/payment_detection/domain/payment_notification.dart';
import 'package:pandigo/features/payment_detection/domain/payment_suggestion.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Analyse des notifications de paiement (D-58) et doublons (D-59).
void main() {
  final at = DateTime(2026, 11, 14, 13, 52);

  DetectedPayment? detect(
    String text, {
    String title = '',
    String package = 'com.wave.personal',
    Currency main = Currency.xof,
  }) => detectPayment(
    PaymentNotification(
      key: 'k1',
      packageName: package,
      postedAt: at,
      title: title,
      text: text,
    ),
    mainCurrency: main,
  );

  Money xof(int v) => Money(v, Currency.xof);

  group('paiements sortants', () {
    test('formes de montant courantes', () {
      expect(detect('Vous avez payé 3.500F à Boutique Awa')?.amount, xof(3500));
      expect(detect('Paiement de 3 500 F effectué')?.amount, xof(3500));
      expect(detect('Transfert de 12500 FCFA envoyé')?.amount, xof(12500));
      expect(detect('Retrait de 20 000 F CFA')?.amount, xof(20000));
      expect(detect('Achat XOF 2 500 chez Station')?.amount, xof(2500));
      expect(detect('Paiement de 2 500,00 XOF effectué')?.amount, xof(2500));
      expect(detect('Paiement de 1 500 FCFA effectué')?.amount, xof(1500));
    });

    test('le titre compte aussi', () {
      expect(
        detect('5 000 F · Marché Sandaga', title: 'Paiement réussi')?.amount,
        xof(5000),
      );
    });

    test('ni le solde ni les frais', () {
      final p = detect(
        'Frais : 50 F. Paiement de 3 500 FCFA effectué. '
        'Nouveau solde : 12 000 FCFA.',
      );
      expect(p?.amount, xof(3500));
    });

    test('« Reçu n° » d’un paiement n’en fait pas un revenu', () {
      expect(
        detect('Paiement de 3 500 F effectué. Reçu n° 123')?.amount,
        xof(3500),
      );
    });

    test('FCFA donne le XAF quand c’est la devise principale', () {
      expect(
        detect('Paiement de 3 500 FCFA', main: Currency.xaf)?.amount,
        const Money(3500, Currency.xaf),
      );
      expect(
        detect('Paiement de 3 500 FCFA', main: Currency.eur)?.amount,
        xof(3500),
      );
    });

    test('la suggestion garde la clé, l’application et l’heure', () {
      final p = detect('Paiement de 3 500 F effectué')!;
      expect(p.key, 'k1');
      expect(p.sourcePackage, 'com.wave.personal');
      expect(p.detectedAt, at);
    });
  });

  test('Djamo fait partie de la liste (D-58)', () {
    expect(
      detect(
        'Paiement de 4 000 F chez Station',
        package: 'com.djamo.app',
      )?.amount,
      xof(4000),
    );
  });

  group('pas de suggestion', () {
    test('application hors de la liste (D-58)', () {
      expect(detect('Paiement de 3 500 F', package: 'com.example.sms'), isNull);
    });

    test('argent reçu', () {
      expect(detect('Vous avez reçu 5 000 F de Moussa'), isNull);
      expect(detect('Dépôt de 10 000 FCFA sur votre compte'), isNull);
      expect(detect('Votre compte a été crédité de 2 000 F'), isNull);
    });

    test('mouvement vers ou depuis un coffre, une épargne (D-60)', () {
      expect(detect('Transfert de 10 000 F vers votre Coffre'), isNull);
      expect(detect('Vous avez envoyé 5.000F dans votre coffre'), isNull);
      expect(detect('Retrait de 2 000 F de votre coffre'), isNull);
      expect(detect('Transfert de 3 000 F vers votre épargne'), isNull);
      expect(detect('Paiement de 1 500 F à Tirelire Awa'), isNull);
    });

    test('aucun montant, ou rien qui ressemble à un paiement', () {
      expect(detect('Paiement en attente de validation'), isNull);
      expect(detect('Profitez de 20 % de bonus ce week-end'), isNull);
      expect(detect('Votre solde est de 12 000 F'), isNull);
    });

    test('jamais plus de 9 chiffres', () {
      expect(detect('Paiement de 1 000 000 000 F'), isNull);
    });
  });

  test('doublon possible : même montant, même jour (D-59)', () {
    final suggestion = PaymentSuggestion(
      id: 's1',
      amount: xof(3500),
      sourcePackage: 'com.wave.personal',
      detectedAt: at,
      status: SuggestionStatus.pending,
    );
    Transaction tx(int amount, CivilDate day, {FlowType? type}) => Transaction(
      id: 't',
      type: type ?? FlowType.expense,
      amount: xof(amount),
      categoryId: 'c',
      description: null,
      occurredOn: day,
      occurredTime: CivilTime(9, 0),
      source: TransactionSource.manual,
      createdAt: at,
      updatedAt: at,
      deletedAt: null,
    );
    final today = CivilDate(2026, 11, 14);
    expect(isPossibleDuplicate(suggestion, [tx(3500, today)]), isTrue);
    expect(isPossibleDuplicate(suggestion, [tx(3000, today)]), isFalse);
    expect(
      isPossibleDuplicate(suggestion, [tx(3500, today.addDays(-1))]),
      isFalse,
    );
    expect(
      isPossibleDuplicate(suggestion, [tx(3500, today, type: FlowType.income)]),
      isFalse,
    );
  });
}
