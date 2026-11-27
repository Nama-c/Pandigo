import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import 'payment_suggestion.dart';

/// Notification reçue d'une application de paiement mobile, telle que la
/// transmet le service Android. Elle n'est jamais enregistrée : seul le
/// paiement qu'on en tire l'est (DATA_MODEL.md §2.7).
@immutable
final class PaymentNotification {
  const PaymentNotification({
    required this.key,
    required this.packageName,
    required this.postedAt,
    required this.title,
    required this.text,
  });

  /// Identifiant stable de la notification (clé Android et empreinte du
  /// texte) : la même ne crée qu'une suggestion (D-59).
  final String key;
  final String packageName;
  final DateTime postedAt;
  final String title;
  final String text;
}

/// Applications dont les notifications sont lues (D-58) : liste fixe, par
/// nom de paquet. Seuls des identifiants vérifiés y figurent (sur appareil
/// ou dans un registre public) ; MTN MoMo, Moov Money et Free Money y
/// entreront quand le leur sera vérifié. Le service Android tient la même
/// liste (`PaymentNotificationListener.kt`).
const supportedPaymentPackages = {
  // Wave (vu sur appareil).
  'com.wave.personal',
  // Orange Money Africa.
  'com.orange.orangemoneyafrique',
  // Orange Money Sénégal.
  'com.orange.mobile.orangemoney',
  // Orange et moi / Max it Sénégal (vu sur appareil).
  'com.orange.myorange.osn',
  // Djamo (fiche Play Store).
  'com.djamo.app',
};

/// Mots d'un paiement sortant, sur le texte sans accents.
final _outgoing = RegExp(
  r'\b(paiement|paye|payee|payer|achat|envoye|envoyee|envoi|transfert|'
  r'transfere|retrait|retire|debit|debite|debitee|regle|reglement|facture)\b',
);

/// Mots d'une entrée d'argent : jamais une dépense. « Reçu » seul n'en est
/// pas une (« Reçu n° 123 » d'un paiement).
final _incoming = RegExp(
  r'\b(avez recu|avez recue|recu de|recue de|reception|credite|creditee|'
  r'depot|rembourse|remboursement|rechargement de votre compte)\b',
);

/// Mouvements entre vos propres comptes (coffre Wave, épargne, tirelire) :
/// l'argent ne sort pas, ce n'est pas une dépense (D-60). Les « poches »
/// d'une version future les suivront (N-16).
final _internal = RegExp(r'\b(coffre|coffres|coffre-fort|epargne|tirelire)\b');

/// Montant suivi de sa devise : « 3 500 F », « 3.500 FCFA », « 3500F CFA »,
/// « 3 500,00 XOF » ; ou précédé : « XOF 3 500 ».
final _amountAfter = RegExp(
  r'(\d[\d   .,]*\d|\d)\s*(f\s?cfa|cfa|xof|xaf|f)(?![a-z])',
);
final _amountBefore = RegExp(
  r'(?<![a-z])(f\s?cfa|cfa|xof|xaf)\s*(\d[\d   .,]*\d|\d)',
);

/// Mots qui précèdent un montant qui n'est pas celui du paiement.
final _notThePayment = RegExp(r'(solde|frais|commission|reste)\W*$');

/// Montant maximal : 9 chiffres (§7.8).
const _maxMinor = 999999999;

/// Paiement sortant d'une notification d'une application prise en charge
/// (D-58), ou `null` : autre application, argent reçu, mouvement vers ou
/// depuis un coffre ou une épargne (D-60), aucun montant en
/// francs CFA. Le premier montant qui n'est ni un solde ni des frais est
/// retenu ; il n'est jamais deviné. « FCFA » donne le XAF quand c'est la
/// devise principale, sinon le XOF (proposition).
DetectedPayment? detectPayment(
  PaymentNotification notification, {
  required Currency mainCurrency,
}) {
  if (!supportedPaymentPackages.contains(notification.packageName)) {
    return null;
  }
  final text = _fold('${notification.title}\n${notification.text}');
  if (_incoming.hasMatch(text) ||
      _internal.hasMatch(text) ||
      !_outgoing.hasMatch(text)) {
    return null;
  }
  final amount = _firstAmount(text);
  if (amount == null) return null;
  final currency = mainCurrency == Currency.xaf ? Currency.xaf : Currency.xof;
  return (
    key: notification.key,
    amount: Money(amount, currency),
    sourcePackage: notification.packageName,
    detectedAt: notification.postedAt,
  );
}

int? _firstAmount(String text) {
  final found = <({int start, String digits})>[
    for (final m in _amountAfter.allMatches(text))
      (start: m.start, digits: m.group(1)!),
    for (final m in _amountBefore.allMatches(text))
      (start: m.start, digits: m.group(2)!),
  ]..sort((a, b) => a.start.compareTo(b.start));
  for (final candidate in found) {
    if (_notThePayment.hasMatch(text.substring(0, candidate.start))) continue;
    final value = _francs(candidate.digits);
    if (value != null && value > 0 && value <= _maxMinor) return value;
  }
  return null;
}

/// « 3 500 », « 3.500 », « 3,500 », « 3500,00 », « 3 500.50 » : des francs
/// sans décimales ; deux chiffres après le dernier séparateur sont des
/// centimes, ignorés.
int? _francs(String raw) {
  var digits = raw.trim();
  final cents = RegExp(r'[.,]\d{1,2}$').firstMatch(digits);
  if (cents != null) digits = digits.substring(0, cents.start);
  return int.tryParse(digits.replaceAll(RegExp(r'[   .,]'), ''));
}

String _fold(String text) {
  const from = 'àâäáçéèêëîïíôöóùûüúÿ';
  const to = 'aaaaceeeeiiiooouuuuy';
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    final i = from.indexOf(char);
    buffer.write(i < 0 ? char : to[i]);
  }
  return buffer.toString();
}
