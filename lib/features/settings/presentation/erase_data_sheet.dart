import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// « Effacer toutes les données » (D-39) : feuille d'alerte dans le style
/// de « Vider la corbeille », avec ce qui sera effacé, un champ où taper
/// « EFFACER » pour activer « Tout effacer », et « Annuler ». Efface puis
/// renvoie `true` ; `null` ou `false` si rien n'a été effacé.
Future<bool?> showEraseDataSheet(BuildContext context) =>
    showPdgSheet<bool>(context, builder: (context) => const _EraseDataSheet());

class _EraseDataSheet extends ConsumerStatefulWidget {
  const _EraseDataSheet();

  @override
  ConsumerState<_EraseDataSheet> createState() => _EraseDataSheetState();
}

class _EraseDataSheetState extends ConsumerState<_EraseDataSheet> {
  final _word = TextEditingController();
  bool _erasing = false;
  bool _failed = false;

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  Future<void> _erase() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _erasing = true;
      _failed = false;
    });
    try {
      await ref.read(dataResetProvider).eraseAll();
    } on Object {
      if (mounted) {
        setState(() {
          _erasing = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final word = l10n.eraseWord;
    // Majuscules, espaces autour ignorés : seul le mot compte.
    final confirmed = _word.text.trim().toUpperCase() == word;
    return Padding(
      // La feuille remonte au-dessus du clavier.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: PdgSheet(
        semanticLabel: l10n.eraseTitle,
        gap: 14,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 48,
              height: 48,
              margin: const EdgeInsets.only(top: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.statusOverBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: PdgIcon(
                PdgUiIcon.alertTriangle,
                size: 22,
                color: c.statusOver,
              ),
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              l10n.eraseTitle,
              style: t.display(PdgDisplaySize.s20, weight: 600),
            ),
          ),
          Text(
            l10n.eraseBody,
            style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
          ),
          PdgTextField(
            controller: _word,
            label: l10n.eraseTypeHint(word),
            hint: word,
            semanticLabel: l10n.eraseTypeHint(word),
            textInputAction: TextInputAction.done,
            enabled: !_erasing,
            onChanged: (_) => setState(() {}),
          ),
          if (_failed)
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.eraseFailed,
                style: t.text(PdgTextSize.s13, color: c.statusOverText),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PdgButton(
                  variant: PdgButtonVariant.destructive,
                  label: l10n.eraseConfirm,
                  loading: _erasing,
                  onPressed: confirmed && !_erasing ? _erase : null,
                ),
                const SizedBox(height: 4),
                PdgButton(
                  variant: PdgButtonVariant.text,
                  label: l10n.deleteCancel,
                  onPressed: _erasing
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
