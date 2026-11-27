import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/voice/domain/voice_parser.dart';
import 'package:pandigo/features/voice/domain/voice_session.dart';

/// Machine d'états de la saisie vocale (§4.4), en Dart pur (ADR-0011).
void main() {
  final today = CivilDate(2026, 11, 14);
  Category preset(String key, FlowType type) => Category(
    id: key,
    presetKey: key,
    name: key,
    type: type,
    iconKey: 'food',
    colorKey: 'orange',
    isFavorite: false,
    sortOrder: 0,
    archivedAt: null,
  );
  final categories = [
    preset('food', FlowType.expense),
    preset('transport', FlowType.expense),
    preset('other_income', FlowType.income),
  ];

  VoiceState after(String text, {VoiceParse? clarifying}) => afterListening(
    text,
    clarifying: clarifying,
    categories: categories,
    currency: Currency.xof,
    today: today,
  );

  test('rien entendu', () {
    expect(
      after('  '),
      isA<VoiceError>().having(
        (e) => e.kind,
        'erreur',
        VoiceErrorKind.nothingHeard,
      ),
    );
  });

  test('montant trouvé : analyse puis vérification', () {
    final analyzing = after('taxi 2 000 francs') as VoiceAnalyzing;
    final review = afterAnalysis(analyzing.parse, categories: categories);
    expect(review, isA<VoiceReview>());
    final draft = (review as VoiceReview).draft;
    expect(draft.amount, const Money(2000, Currency.xof));
    expect(draft.categoryId, 'transport');
    expect(draft.keyword, 'taxi');
  });

  test('montant seul : catégorie par défaut, sans raison (D-54)', () {
    final dep =
        afterAnalysis(
              (after('5 000 francs') as VoiceAnalyzing).parse,
              categories: categories,
            )
            as VoiceReview;
    expect(dep.draft.categoryId, 'food');
    expect(dep.draft.keyword, isNull);
    final rev =
        afterAnalysis(
              (after('j’ai reçu 5 000 francs') as VoiceAnalyzing).parse,
              categories: categories,
            )
            as VoiceReview;
    expect(rev.draft.categoryId, 'other_income');
  });

  test('pas de montant : précision, puis réponse', () {
    final parse = (after('j’ai pris un taxi') as VoiceAnalyzing).parse;
    final clarify = afterAnalysis(parse, categories: categories);
    expect(clarify, isA<VoiceClarify>());
    final missed = after('je ne sais pas', clarifying: parse);
    expect(
      missed,
      isA<VoiceClarify>().having((c) => c.missedAmount, 'manqué', isTrue),
    );
    final review = after('deux mille francs', clarifying: parse);
    expect(
      (review as VoiceReview).draft.amount,
      const Money(2000, Currency.xof),
    );
    expect(review.draft.categoryId, 'transport');
  });

  test('ni montant ni catégorie : pas une transaction', () {
    final parse = (after('quel temps fait-il ?') as VoiceAnalyzing).parse;
    expect(
      afterAnalysis(parse, categories: categories),
      isA<VoiceError>().having(
        (e) => e.kind,
        'erreur',
        VoiceErrorKind.notTransaction,
      ),
    );
  });

  test('corrections : changer de type retire la catégorie et sa raison', () {
    final review =
        afterAnalysis(
              (after('taxi 2 000') as VoiceAnalyzing).parse,
              categories: categories,
            )
            as VoiceReview;
    final income = review.draft.copyWith(type: FlowType.income);
    expect(income.categoryId, isNull);
    expect(income.keyword, isNull);
    final other = review.draft.copyWith(categoryId: () => 'food');
    expect(other.categoryId, 'food');
    expect(other.keyword, isNull);
    final dated = review.draft.copyWith(date: today.addDays(-1));
    expect(dated.keyword, 'taxi');
    expect(dated.date, today.addDays(-1));
  });
}
