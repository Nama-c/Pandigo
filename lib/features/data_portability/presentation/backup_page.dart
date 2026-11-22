import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/diagnostics_log.dart';
import '../../../core/error/diagnostics_providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/backup.dart';
import '../domain/backup_providers.dart';
import 'backup_frame.dart';
import 'export_actions.dart';

/// « Sauvegarder mes données » (ADR-0013, D-47, D-50) : explication,
/// avertissement « aucune récupération », phrase secrète saisie deux fois
/// (12 caractères au moins), puis le fichier chiffré remis à la feuille de
/// partage. Renvoie le toast à afficher ; `null` si l'utilisateur ferme.
///
/// [safety] : la sauvegarde de sécurité proposée avant une restauration
/// (D-49), avec son propre titre.
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({this.safety = false, super.key});

  final bool safety;

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  final _phrase = TextEditingController();
  final _confirm = TextEditingController();
  String? _phraseError;
  String? _confirmError;
  bool _working = false;

  @override
  void dispose() {
    _phrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    final phrase = _phrase.text;
    setState(() {
      _phraseError = backupPassphraseIsValid(phrase)
          ? null
          : l10n.backupPassphraseTooShort;
      _confirmError = _phraseError == null && _confirm.text != phrase
          ? l10n.backupPassphraseMismatch
          : null;
    });
    if (_phraseError != null || _confirmError != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _working = true);
    final navigator = Navigator.of(context);
    PdgToastMessage message;
    try {
      final backup = await ref.read(backupRepositoryProvider).create(phrase);
      final today = CivilDate.today(ref.read(clockProvider));
      await ref
          .read(systemScreenGuardProvider)
          .run(
            () => ref
                .read(fileSharerProvider)
                .share(
                  fileName: backupFileName(today),
                  bytes: backup.bytes,
                  mimeType: 'application/octet-stream',
                ),
          );
      ref
          .read(diagnosticsLogProvider)
          .record(
            DiagnosticEvent(
              'backup.created',
              data: {'transactions': backup.transactions},
            ),
          );
      message = (
        text: l10n.backupCreated(backup.transactions),
        tone: PdgToastTone.ok,
      );
    } catch (error, stackTrace) {
      ref
          .read(diagnosticsLogProvider)
          .record(
            DiagnosticEvent(
              'backup.failed',
              level: DiagnosticSeverity.error,
              error: error,
              stackTrace: stackTrace,
            ),
          );
      if (!mounted) return;
      setState(() => _working = false);
      PdgToast.show(
        context,
        l10n.backupFailed,
        tone: PdgToastTone.over,
        aboveTabBar: false,
      );
      return;
    }
    navigator.pop(message);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return BackupFrame(
      title: widget.safety ? l10n.backupSafetyTitle : l10n.backupTitle,
      actions: [
        PdgButton(
          label: l10n.backupCreate,
          loading: _working,
          onPressed: _create,
        ),
      ],
      children: [
        Text(
          l10n.backupBody,
          style: t.text(PdgTextSize.s15, height: 1.5, color: c.text2),
        ),
        BackupNotice(
          icon: PdgUiIcon.alertTriangle,
          warning: true,
          title: l10n.backupWarningTitle,
          body: l10n.backupWarningBody,
        ),
        PdgTextField(
          controller: _phrase,
          label: l10n.backupPassphrase,
          hint: l10n.backupPassphraseHint,
          errorText: _phraseError,
          obscureText: true,
          enabled: !_working,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_phraseError != null) setState(() => _phraseError = null);
          },
        ),
        PdgTextField(
          controller: _confirm,
          label: l10n.backupPassphraseConfirm,
          errorText: _confirmError,
          obscureText: true,
          enabled: !_working,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _create(),
          onChanged: (_) {
            if (_confirmError != null) setState(() => _confirmError = null);
          },
        ),
        BackupNotice(icon: PdgUiIcon.lock, body: l10n.backupDeviceNote),
      ],
    );
  }
}
