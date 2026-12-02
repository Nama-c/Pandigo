import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import 'voice_parser.dart';

/// Reconnaissance vocale (ADR-0011) : transforme l'audio en texte, sur
/// l'appareil seulement (D-52). Elle ignore tout des transactions.
abstract interface class SpeechRecognizer {
  /// La reconnaissance du français sur l'appareil est-elle possible ? Sinon
  /// « Dicter » n'apparaît pas (D-52).
  Future<bool> available();

  /// Démarre l'écoute : [onText] reçoit le texte partiel puis final,
  /// [onLevel] le niveau sonore (0 à 1), [onDone] la fin de l'écoute
  /// (silence, arrêt, durée maximale ou interruption).
  Future<SpeechStart> start({
    required void Function(String text) onText,
    required void Function(double level) onLevel,
    required void Function() onDone,
  });

  /// Arrête l'écoute ; le texte obtenu est gardé.
  Future<void> stop();

  /// Abandonne l'écoute.
  Future<void> cancel();
}

enum SpeechStart {
  started,

  /// Micro ou reconnaissance refusés : état « Micro non autorisé » (D-53).
  permissionDenied,

  /// Plus disponible (langue retirée, moteur occupé…).
  unavailable,
}

/// Erreurs de E10 (§4.4).
enum VoiceErrorKind {
  /// « Je n'ai rien entendu ».
  nothingHeard,

  /// « Je n'ai pas reconnu de transaction ».
  notTransaction,

  /// Reconnaissance locale du français indisponible (D-52).
  unavailable,
}

/// Brouillon vérifiable d'une transaction dictée : ce que l'écran de
/// vérification affiche et que l'utilisateur peut corriger.
@immutable
final class VoiceDraft {
  const VoiceDraft({
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.keyword,
    required this.description,
    required this.date,
    required this.severalAmounts,
  });

  /// Brouillon d'une analyse : sans catégorie reconnue, la catégorie par
  /// défaut du type (D-54), sans raison affichée.
  factory VoiceDraft.from(
    VoiceParse parse, {
    required Money amount,
    required List<Category> categories,
  }) {
    final fallback = parse.type == FlowType.income
        ? defaultIncomePreset
        : defaultExpensePreset;
    final categoryId =
        parse.categoryId ??
        categories
            .where((c) => c.presetKey == fallback && !c.isArchived)
            .map((c) => c.id)
            .firstOrNull;
    final name = categories
        .where((c) => c.id == categoryId)
        .map((c) => c.name)
        .firstOrNull;
    return VoiceDraft(
      type: parse.type,
      amount: amount,
      categoryId: categoryId,
      keyword: parse.categoryId == null ? null : parse.keyword,
      description: parse.description.isNotEmpty
          ? parse.description
          : (parse.categoryId != null ? name ?? '' : ''),
      date: parse.date,
      severalAmounts: parse.severalAmounts,
    );
  }

  /// Correction depuis l'écran de vérification : changer de type remet la
  /// catégorie à choisir (comme E09, §3.2) et efface la raison.
  VoiceDraft copyWith({
    FlowType? type,
    String? Function()? categoryId,
    String? description,
    CivilDate? date,
  }) {
    final typeChanged = type != null && type != this.type;
    final categoryChanged = categoryId != null || typeChanged;
    return VoiceDraft(
      type: type ?? this.type,
      amount: amount,
      categoryId: categoryId != null
          ? categoryId()
          : (typeChanged ? null : this.categoryId),
      keyword: categoryChanged ? null : keyword,
      description: description ?? this.description,
      date: date ?? this.date,
      severalAmounts: severalAmounts,
    );
  }

  final FlowType type;
  final Money amount;
  final String? categoryId;

  /// Mot qui a fait choisir la catégorie, pour « Déduit de « … » ».
  final String? keyword;
  final String description;
  final CivilDate date;
  final bool severalAmounts;
}

/// État de la saisie vocale (§4.4). Classe Dart pure (ADR-0011) : le
/// contrôleur de l'écran l'applique et gère les délais et le micro.
sealed class VoiceState {
  const VoiceState();
}

/// Nombre d'ouvertures de E10 qui montrent l'écran d'exemples (D-69) ;
/// ensuite, « Dicter » lance l'écoute directement.
const voiceIntroViews = 2;

/// L'écran d'exemples est-il montré, déjà vu [seen] fois ?
bool showVoiceIntro(int seen) => seen < voiceIntroViews;

/// « Dites simplement ce que vous avez dépensé ou reçu. »
final class VoiceReady extends VoiceState {
  const VoiceReady();
}

/// Écoute en cours ; [clarifying] : réponse à « Combien… ? ».
final class VoiceListening extends VoiceState {
  const VoiceListening({
    required this.text,
    required this.elapsed,
    this.clarifying,
  });
  final String text;
  final Duration elapsed;
  final VoiceParse? clarifying;
}

/// « Enregistrement terminé », puis analyse.
final class VoiceFinished extends VoiceState {
  const VoiceFinished({required this.text, this.clarifying});
  final String text;
  final VoiceParse? clarifying;
}

/// « Analyse de votre phrase… » avec les passages compris surlignés.
final class VoiceAnalyzing extends VoiceState {
  const VoiceAnalyzing(this.parse);
  final VoiceParse parse;
}

/// Catégorie trouvée sans montant : « Combien avez-vous dépensé ? ».
final class VoiceClarify extends VoiceState {
  const VoiceClarify(this.parse, {this.answer = '', this.missedAmount = false});
  final VoiceParse parse;

  /// Dernière réponse entendue.
  final String answer;

  /// « Je n'ai pas saisi de montant. Réessayez… ».
  final bool missedAmount;
}

final class VoiceError extends VoiceState {
  const VoiceError(this.kind, {this.text = ''});
  final VoiceErrorKind kind;
  final String text;
}

/// Écran de vérification : rien n'est enregistré avant la confirmation.
final class VoiceReview extends VoiceState {
  const VoiceReview(this.parse, this.draft);
  final VoiceParse parse;
  final VoiceDraft draft;
}

/// Micro refusé (D-53).
final class VoicePermissionDenied extends VoiceState {
  const VoicePermissionDenied();
}

/// Suite d'une écoute terminée avec le texte [text] (§4.4) : rien entendu,
/// analyse, ou réponse à une précision.
VoiceState afterListening(
  String text, {
  VoiceParse? clarifying,
  required List<Category> categories,
  required Currency currency,
  required CivilDate today,
}) {
  final heard = text.trim();
  if (clarifying != null) {
    final amount = heard.isEmpty ? null : parseSpokenAmount(heard, currency);
    if (amount == null) {
      return VoiceClarify(clarifying, answer: heard, missedAmount: true);
    }
    return VoiceReview(
      clarifying,
      VoiceDraft.from(clarifying, amount: amount, categories: categories),
    );
  }
  if (heard.isEmpty) return const VoiceError(VoiceErrorKind.nothingHeard);
  return VoiceAnalyzing(
    parseVoice(heard, categories: categories, currency: currency, today: today),
  );
}

/// Suite de l'analyse : vérification, précision ou erreur (§4.4).
VoiceState afterAnalysis(
  VoiceParse parse, {
  required List<Category> categories,
}) => switch (parse.outcome) {
  VoiceOutcome.review => VoiceReview(
    parse,
    VoiceDraft.from(parse, amount: parse.amount!, categories: categories),
  ),
  VoiceOutcome.clarify => VoiceClarify(parse),
  VoiceOutcome.notTransaction => VoiceError(
    VoiceErrorKind.notTransaction,
    text: parse.text,
  ),
};
