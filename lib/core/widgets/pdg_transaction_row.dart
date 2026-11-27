import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_category.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// Ligne de transaction du prototype (`.row`) : hauteur min. 62, écart de 12 ;
/// pastille de catégorie, titre 15/500, sous-titre `subtle` (« Transport ·
/// 08:20 »), montant signé `amountMedium` 16/600, en `income` pour un revenu
/// et en `text` pour une dépense (jamais en rouge) ; séparateur `line` au-dessus
/// sauf pour la première ligne d'un groupe.
///
/// Le montant arrive formaté et signé (« −3 500 », « +30 000 »).
class PdgTransactionRow extends StatelessWidget {
  const PdgTransactionRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIncome,
    required this.onPressed,
    this.divider = true,
    this.semanticAmount,
  });

  final PdgCategoryIcon icon;

  /// Couleur pleine de la catégorie.
  final Color color;
  final String title;
  final String subtitle;
  final String amount;
  final bool isIncome;
  final VoidCallback? onPressed;

  /// Séparateur au-dessus de la ligne.
  final bool divider;

  /// Montant lu par les lecteurs d'écran (« moins 3 500 francs CFA ») ; à
  /// défaut, [amount].
  final String? semanticAmount;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: [title, subtitle, semanticAmount ?? amount].join(', '),
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            PdgCategoryBadge(icon: icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.body,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.subtle,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amount,
              maxLines: 1,
              style: t.amountMedium.copyWith(
                color: isIncome ? c.income : c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête d'un groupe de jour du prototype (historique) : surtitre
/// (« AUJOURD'HUI · SAM. 14 NOV. ») et, à droite, le solde net du jour en 12 à
/// chiffres fixes, `income` s'il est positif, `text3` sinon ; marges 4 / 2 / 0.
class PdgDayHeader extends StatelessWidget {
  const PdgDayHeader({
    super.key,
    required this.label,
    required this.net,
    required this.netPositive,
  });

  final String label;

  /// Solde formaté et signé (« −12 500 »).
  final String net;
  final bool netPositive;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      header: true,
      label: '$label, $net',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(label.toUpperCase(), style: t.overline)),
            Text(
              net,
              style: t.text(
                PdgTextSize.s12,
                tabular: true,
                color: netPositive ? c.income : c.text3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
