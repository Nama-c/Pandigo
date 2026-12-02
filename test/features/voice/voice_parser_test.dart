import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/voice/domain/voice_parser.dart';

/// Parseur de la dictée : corpus de la spécification (§4.5), phrase du
/// handoff, nombres en lettres, mots locaux (D-54), plusieurs montants
/// (D-55).
void main() {
  final today = CivilDate(2026, 11, 14);
  final presets = [
    for (final (i, p) in presetCategories.indexed)
      Category(
        id: p.key,
        presetKey: p.key,
        name: p.name,
        type: FlowType.values.byName(p.type),
        iconKey: p.iconKey,
        colorKey: p.colorKey,
        isFavorite: false,
        sortOrder: i,
        archivedAt: null,
      ),
  ];
  const tontine = Category(
    id: 'tontine',
    presetKey: null,
    name: 'Tontine',
    type: FlowType.expense,
    iconKey: 'users',
    colorKey: 'teal',
    isFavorite: false,
    sortOrder: 20,
    archivedAt: null,
  );
  final categories = [...presets, tontine];

  VoiceParse parse(
    String text, {
    Currency currency = Currency.xof,
    List<Category>? among,
  }) => parseVoice(
    text,
    categories: among ?? categories,
    currency: currency,
    today: today,
  );

  Money xof(int v) => Money(v, Currency.xof);

  group('corpus de la spécification (§4.5)', () {
    test('déjeuner', () {
      final r = parse(
        'J’ai dépensé 3 500 francs pour le déjeuner avec mes collègues.',
      );
      expect(r.outcome, VoiceOutcome.review);
      expect(r.type, FlowType.expense);
      expect(r.amount, xof(3500));
      expect(r.categoryId, 'food');
      expect(r.keyword, 'déjeuner');
      expect(r.description, 'Déjeuner avec mes collègues');
      expect(r.date, today);
    });

    test('taxi ce matin', () {
      final r = parse('J’ai pris un taxi ce matin pour 2 000 francs.');
      expect(r.amount, xof(2000));
      expect(r.categoryId, 'transport');
      expect(r.description, 'Course en taxi');
      expect(r.date, today);
    });

    test('revenu freelance', () {
      final r = parse('J’ai reçu 150 000 francs pour mon projet freelance.');
      expect(r.type, FlowType.income);
      expect(r.amount, xof(150000));
      expect(r.categoryId, 'freelance');
      expect(r.description, 'Projet freelance');
    });

    test('courses sans montant : précision, puis « Huit mille francs »', () {
      final r = parse('J’ai acheté des courses.');
      expect(r.outcome, VoiceOutcome.clarify);
      expect(r.amount, isNull);
      expect(r.categoryId, 'food');
      expect(r.description, 'Courses');
      expect(parseSpokenAmount('Huit mille francs.', Currency.xof), xof(8000));
    });

    test('question : pas une transaction', () {
      final r = parse('Combien j’ai dépensé ce mois-ci ?');
      expect(r.outcome, VoiceOutcome.notTransaction);
    });

    test('catégorie personnalisée citée', () {
      final r = parse('J’ai payé la tontine 10 000 francs');
      expect(r.amount, xof(10000));
      expect(r.categoryId, 'tontine');
      expect(r.description, 'Tontine');
    });
  });

  test('handoff : « J’ai pris un taxi », arrêt prématuré → précision', () {
    final r = parse('J’ai pris un taxi');
    expect(r.amount, isNull, reason: '« un » n’est pas un montant');
    expect(r.outcome, VoiceOutcome.clarify);
    expect(r.categoryId, 'transport');
  });

  group('montants', () {
    test('formes en chiffres', () {
      expect(parse('taxi 150.000').amount, xof(150000));
      expect(parse('taxi 2000F').amount, xof(2000));
      expect(parse('taxi 3 500').amount, xof(3500));
      expect(parse('taxi 3 500 FCFA').amount, xof(3500));
    });

    test('nombres en lettres, jamais devinés', () {
      expect(
        parseSpokenAmount('deux cent cinquante mille francs', Currency.xof),
        xof(250000),
      );
      expect(
        parseSpokenAmount('quatre-vingt-dix mille', Currency.xof),
        xof(90000),
      );
      expect(parseSpokenAmount('soixante-dix mille', Currency.xof), xof(70000));
      expect(parseSpokenAmount('vingt et un mille', Currency.xof), xof(21000));
      expect(parseSpokenAmount('un million', Currency.xof), xof(1000000));
      expect(parseSpokenAmount('cinq cents francs', Currency.xof), xof(500));
      expect(parseSpokenAmount('quinze francs', Currency.xof), xof(15));
      expect(
        parse('J’ai pris un taxi pour deux mille francs').amount,
        xof(2000),
      );
      expect(parseSpokenAmount('je ne sais pas', Currency.xof), isNull);
      expect(parseSpokenAmount('deux taxis', Currency.xof), isNull);
    });

    test('virgule décimale pour l’euro', () {
      final r = parse('cinéma 12,50 euros', currency: Currency.eur);
      expect(r.amount, const Money(1250, Currency.eur));
      expect(
        parse('cinéma 12 euros', currency: Currency.eur).amount,
        const Money(1200, Currency.eur),
      );
    });

    test('9 chiffres au plus', () {
      expect(parse('loyer 1 000 000 000').amount, isNull);
      expect(parse('loyer 999 999 999').amount, xof(999999999));
    });

    test('plusieurs montants : le premier, signalé (D-55)', () {
      final r = parse('2 000 de taxi et 3 000 de déjeuner');
      expect(r.amount, xof(2000));
      expect(r.severalAmounts, isTrue);
      expect(parse('taxi 2 000').severalAmounts, isFalse);
    });
  });

  group('type, catégorie, date', () {
    test('mots de revenu', () {
      for (final phrase in [
        'J’ai touché mon salaire 250 000',
        'versement de 50 000',
        'j’ai vendu des pagnes 30 000',
        'Encaissé 10 000',
      ]) {
        expect(parse(phrase).type, FlowType.income, reason: phrase);
      }
      expect(parse('J’ai touché mon salaire 250 000').categoryId, 'salary');
      expect(parse('j’ai vendu des pagnes 30 000').categoryId, 'business');
    });

    test('mots locaux (D-54)', () {
      expect(parse('car rapide 300').categoryId, 'transport');
      expect(parse('clando 500').categoryId, 'transport');
      expect(parse('woyofal 5 000').categoryId, 'utilities');
      expect(parse('facture Senelec 12 000').categoryId, 'utilities');
      expect(parse('crédit téléphone 1 000').categoryId, 'communication');
      expect(parse('dibiterie 4 000').categoryId, 'food');
      expect(parse('pharmacie 2 500').categoryId, 'health');
    });

    test('mot entier seulement', () {
      // « eau » ne doit pas venir de « bureau », ni « ter » de « terrain ».
      expect(parse('bureau 5 000').categoryId, isNull);
      expect(parse('terrain 5 000').categoryId, isNull);
    });

    test('montant seul : défaut décidé plus tard, pas de catégorie', () {
      final r = parse('5 000 francs');
      expect(r.outcome, VoiceOutcome.review);
      expect(r.categoryId, isNull);
      expect(r.description, '');
    });

    test('catégorie archivée ignorée', () {
      final archived = [
        for (final c in categories)
          if (c.id == 'transport')
            Category(
              id: c.id,
              presetKey: c.presetKey,
              name: c.name,
              type: c.type,
              iconKey: c.iconKey,
              colorKey: c.colorKey,
              isFavorite: false,
              sortOrder: c.sortOrder,
              archivedAt: DateTime(2026),
            )
          else
            c,
      ];
      expect(parse('taxi 2 000', among: archived).categoryId, isNull);
    });

    test('hier et avant-hier', () {
      expect(parse('taxi hier 2 000').date, today.addDays(-1));
      expect(parse('taxi avant-hier 2 000').date, today.addDays(-2));
      expect(parse('taxi ce matin 2 000').date, today);
    });

    test('jour du mois : jamais pris pour le montant (retour du 22/11)', () {
      final r = parse("le 19 de ce mois j'ai dépensé 2000 en taxi");
      expect(r.amount, xof(2000));
      expect(r.severalAmounts, isFalse);
      expect(r.date, CivilDate(2026, 11, 19));
      expect(r.categoryId, 'transport');
      final s = r.spans.firstWhere((s) => s.kind == VoiceSpanKind.date);
      expect(r.text.substring(s.start, s.end), '19 de ce mois');

      expect(parse('taxi 1500 le 3').date, CivilDate(2026, 11, 3));
      expect(parse('taxi 1500 le 1er').date, CivilDate(2026, 11, 1));
      expect(
        parse('taxi 1500 le 28 du mois dernier').date,
        CivilDate(2026, 10, 28),
      );
      final named = parse('le 3 octobre 2026 loyer 75 000 francs');
      expect(named.date, CivilDate(2026, 10, 3));
      expect(named.amount, xof(75000));
      expect(named.severalAmounts, isFalse);
    });

    test('pas une date : montant après « le », jour inexistant', () {
      final big = parse('taxi le 15 000');
      expect(big.amount, xof(15000));
      expect(big.date, today);
      expect(parse('loyer le 5 mille').amount, xof(5000));
      expect(parse('loyer 2 millions').amount, xof(2000000));
      expect(parse('loyer le 5 mille').date, today);
      // 31 novembre n'existe pas : le nombre reste un montant.
      final r = parse('taxi le 31');
      expect(r.date, today);
      expect(r.amount, xof(31));
    });

    test('surlignages dans le texte d’origine', () {
      const text = 'J’ai reçu 150 000 francs hier pour mon projet freelance.';
      final r = parse(text);
      final norm = text.replaceAll('’', "'");
      String at(VoiceSpanKind kind) {
        final s = r.spans.firstWhere((s) => s.kind == kind);
        return norm.substring(s.start, s.end);
      }

      expect(at(VoiceSpanKind.amount), '150 000');
      expect(at(VoiceSpanKind.type), 'reçu');
      expect(at(VoiceSpanKind.date), 'hier');
      expect(at(VoiceSpanKind.category), 'freelance');
    });
  });

  group('quantités (retour PO du 02/12, D-71)', () {
    test('« 12 voitures à 5000 » : 5 000, sans alerte', () {
      final r = parse("j'ai acheté 12 voitures à 5000");
      expect(r.amount, xof(5000));
      expect(r.severalAmounts, isFalse);
      expect(r.description, '12 voitures');
    });

    test('« 2 pains à 500 francs » : 500, catégorie Alimentation', () {
      final r = parse("j'ai acheté 2 pains à 500 francs");
      expect(r.amount, xof(500));
      expect(r.categoryId, 'food');
      expect(r.severalAmounts, isFalse);
    });

    test('« 3 kilos de riz 4500 » : 4 500', () {
      final r = parse('3 kilos de riz 4500');
      expect(r.amount, xof(4500));
    });

    test('un seul nombre suivi d’un nom reste le montant', () {
      expect(parse('2000 taxi').amount, xof(2000));
    });

    test('deux prix restent signalés', () {
      final r = parse('taxi 1500 et bus 500');
      expect(r.amount, xof(1500));
      expect(r.severalAmounts, isTrue);
    });

    test('« payé 5 mille pour le loyer » inchangé', () {
      final r = parse("j'ai payé 5 mille pour le loyer");
      expect(r.amount, xof(5000));
      expect(r.description, 'Loyer');
    });
  });
}
