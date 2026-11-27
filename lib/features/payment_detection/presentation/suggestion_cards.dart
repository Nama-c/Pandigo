import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/payment_detection_providers.dart';
import '../domain/payment_detection_repository.dart';
import '../domain/payment_suggestion.dart';

/// Suggestions affichées à la fois : les plus récentes (proposition).
const _maxCards = 3;

/// Transactions actives du jour d'une suggestion, relues à chaque saisie,
/// pour signaler un doublon possible (D-59).
final _sameDayProvider = StreamProvider.autoDispose
    .family<List<Transaction>, CivilDate>((ref, day) async* {
      final repository = ref.watch(transactionRepositoryProvider);
      await for (final _ in repository.watchActiveCount()) {
        yield await repository.findActiveBetween(day, day);
      }
    });

/// Cartes « Paiement détecté · à confirmer » du tableau de bord (E05,
/// Android) : visibles quand la détection est activée et la suggestion non
/// traitée (§2). « Ignorer » donne le toast « Suggestion ignorée » ;
/// « Vérifier et ajouter » appelle [onAccept] (E09 prérempli).
class PaymentSuggestionCards extends ConsumerWidget {
  const PaymentSuggestionCards({required this.onAccept, super.key});

  final void Function(PaymentSuggestion suggestion) onAccept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(paymentDetectionSupportedProvider)) {
      return const SizedBox.shrink();
    }
    final pending = ref.watch(pendingSuggestionsProvider).value ?? const [];
    if (pending.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final suggestion in pending.take(_maxCards))
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _SuggestionCard(
              key: ValueKey(suggestion.id),
              suggestion: suggestion,
              onAccept: () => onAccept(suggestion),
            ),
          ),
      ],
    );
  }
}

class _SuggestionCard extends ConsumerWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.onAccept,
    super.key,
  });

  final PaymentSuggestion suggestion;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final amount = formatAmount(suggestion.amount);
    final at = suggestion.detectedAt;
    final time =
        '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    final day = CivilDate(at.year, at.month, at.day);
    final sameDay = ref.watch(_sameDayProvider(day)).value ?? const [];
    final duplicate = isPossibleDuplicate(suggestion, sameDay);

    return Semantics(
      container: true,
      label: l10n.detectionCardA11y(amount.text),
      child: PdgCard(
        border: Border.all(color: c.chipBg),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PdgIcon(PdgUiIcon.bell, size: 18, color: c.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.detectionCardTitle.toUpperCase(),
                    style: t.overline.copyWith(color: c.chipFg),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    l10n.detectionCardSource(time),
                    style: t.text(PdgTextSize.s15, weight: 500),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$minusSign${amount.number}',
                  style: t.display(
                    PdgDisplaySize.s18,
                    weight: 600,
                    tabular: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l10n.detectionCardBody, style: t.subtle),
            if (duplicate) ...[
              const SizedBox(height: 8),
              Text(
                l10n.detectionCardDuplicate(amount.text),
                style: t.text(PdgTextSize.s13, color: c.statusWarn),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PdgButton(
                    variant: PdgButtonVariant.secondary,
                    height: 44,
                    label: l10n.detectionIgnore,
                    onPressed: () async {
                      await ref
                          .read(paymentDetectionRepositoryProvider)
                          .ignore(suggestion.id);
                      if (!context.mounted) return;
                      PdgToast.show(
                        context,
                        l10n.detectionIgnoredToast,
                        tone: PdgToastTone.neutral,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PdgButton(
                    height: 44,
                    label: l10n.detectionAccept,
                    onPressed: onAccept,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
