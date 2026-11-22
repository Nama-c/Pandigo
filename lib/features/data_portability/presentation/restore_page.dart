import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/error/diagnostics_log.dart';
import '../../../core/error/diagnostics_providers.dart';
import '../../../core/error/result.dart';
import '../../../core/l10n/date_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/civil_date.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/backup.dart';
import '../domain/backup_providers.dart';
import 'backup_frame.dart';

/// Fichier choisi pour une restauration.
typedef PickedBackup = ({String name, List<int> bytes});

/// Sélecteur de fichier du système ; remplacé dans les tests.
abstract interface class BackupFilePicker {
  Future<PickedBackup?> pick();
}

final class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker();

  @override
  Future<PickedBackup?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return (name: file.name, bytes: await file.readAsBytes());
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const SystemBackupFilePicker(),
);

/// « Restaurer une sauvegarde » (ADR-0013, §13.3, D-48 à D-50) : choix du
/// fichier, phrase secrète, résumé et confirmation du remplacement, avec la
/// sauvegarde de sécurité des données actuelles mise en avant (D-49).
/// Renvoie le toast après une restauration ; `null` si l'utilisateur ferme.
///
/// [onSafetyBackup] ouvre la sauvegarde de sécurité et renvoie son toast,
/// `null` si elle n'a pas été faite.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({required this.onSafetyBackup, super.key});

  final Future<PdgToastMessage?> Function() onSafetyBackup;

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  final _phrase = TextEditingController();
  PickedBackup? _file;
  DateTime? _fileDate;
  OpenedBackup? _opened;
  bool? _hasData;
  bool _safetyDone = false;
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    _phrase.dispose();
    super.dispose();
  }

  String _message(BackupFailure failure, AppLocalizations l10n) =>
      switch (failure) {
        BackupNotPandigo() => l10n.restoreNotPandigo,
        BackupTooNew() => l10n.restoreTooNew,
        BackupWrongPassphraseOrCorrupt() => l10n.restoreWrongPassphrase,
        BackupInvalidContent() => l10n.restoreInvalid,
      };

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final file = await ref
        .read(systemScreenGuardProvider)
        .run(() => ref.read(backupFilePickerProvider).pick());
    if (file == null || !mounted) return;
    final inspected = ref.read(backupRepositoryProvider).inspect(file.bytes);
    setState(() {
      _phrase.clear();
      switch (inspected) {
        case Ok(:final value):
          _file = file;
          _fileDate = value;
          _error = null;
        case Err(:final failure):
          _file = null;
          _error = _message(failure, l10n);
      }
    });
  }

  Future<void> _open() async {
    final file = _file;
    if (file == null || _phrase.text.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _working = true;
      _error = null;
    });
    final repository = ref.read(backupRepositoryProvider);
    final opened = await repository.open(file.bytes, _phrase.text);
    final hasData = await repository.hasData();
    if (!mounted) return;
    setState(() {
      _working = false;
      switch (opened) {
        case Ok(:final value):
          _opened = value;
          _hasData = hasData;
        case Err(:final failure):
          _error = _message(failure, l10n);
      }
    });
  }

  Future<void> _safety() async {
    final message = await widget.onSafetyBackup();
    if (message == null || !mounted) return;
    setState(() => _safetyDone = true);
    PdgToast.show(context, message.text, aboveTabBar: false);
  }

  Future<void> _confirmWithoutBackup() async {
    final confirmed = await showPdgSheet<bool>(
      context,
      builder: (context) => const _ReplaceSheet(),
    );
    if (confirmed == true) await _restore();
  }

  Future<void> _restore() async {
    final opened = _opened;
    if (opened == null) return;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _working = true);
    final result = await ref.read(backupRepositoryProvider).restore(opened);
    final log = ref.read(diagnosticsLogProvider);
    if (result is Err) {
      log.record(
        DiagnosticEvent(
          'backup.restore_failed',
          level: DiagnosticSeverity.error,
        ),
      );
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = l10n.restoreFailed;
      });
      return;
    }
    log.record(
      DiagnosticEvent(
        'backup.restored',
        data: {'transactions': opened.summary.transactions},
      ),
    );
    // La corbeille restaurée peut contenir des transactions de plus de 30
    // jours (ADR-0013, §13.3, étape 6). Un échec est journalisé par la purge.
    try {
      await ref.read(trashPurgeProvider).run();
    } on Object {
      // La prochaine ouverture réessaiera.
    }
    navigator.pop<PdgToastMessage>((
      text: l10n.restoreDone(opened.summary.transactions),
      tone: PdgToastTone.ok,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final labels = DateLabels(l10n);
    final file = _file;
    final opened = _opened;
    final errorText = _error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: t.text(PdgTextSize.s13, color: c.statusOverText),
            ),
          );

    if (opened != null) {
      final summary = opened.summary;
      final hasData = _hasData ?? true;
      return BackupFrame(
        title: l10n.restoreTitle,
        actions: [
          if (!hasData || _safetyDone)
            PdgButton(
              label: hasData ? l10n.restoreReplace : l10n.restoreStart,
              loading: _working,
              onPressed: _restore,
            )
          else ...[
            PdgButton(
              label: l10n.restoreSaveFirst,
              onPressed: _working ? null : _safety,
            ),
            PdgButton(
              variant: PdgButtonVariant.destructiveText,
              label: l10n.restoreReplaceWithoutBackup,
              onPressed: _working ? null : _confirmWithoutBackup,
            ),
          ],
        ],
        children: [
          PdgCard(
            child: Semantics(
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.restoreSummaryTitle(
                      labels.dayMonthYear(
                        CivilDate.fromDateTime(summary.createdAt),
                      ),
                    ),
                    style: t.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.restoreSummary(
                      summary.transactions,
                      summary.customCategories,
                      summary.budgets,
                    ),
                    style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
                  ),
                ],
              ),
            ),
          ),
          if (hasData)
            BackupNotice(
              icon: PdgUiIcon.alertTriangle,
              warning: true,
              body: l10n.restoreReplaceWarning,
            ),
          if (_safetyDone)
            Row(
              children: [
                PdgIcon(PdgUiIcon.check, size: 16, color: c.income),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.restoreSafetyDone,
                    style: t.text(
                      PdgTextSize.s14,
                      weight: 600,
                      color: c.income,
                    ),
                  ),
                ),
              ],
            ),
          ?errorText,
        ],
      );
    }

    return BackupFrame(
      title: l10n.restoreTitle,
      actions: [
        if (file == null)
          PdgButton(label: l10n.restoreChoose, onPressed: _choose)
        else ...[
          PdgButton(
            label: l10n.restoreDecrypt,
            loading: _working,
            onPressed: _open,
          ),
          PdgButton(
            variant: PdgButtonVariant.text,
            label: l10n.restoreOtherFile,
            onPressed: _working ? null : _choose,
          ),
        ],
      ],
      children: [
        Text(
          l10n.restoreBody,
          style: t.text(PdgTextSize.s15, height: 1.5, color: c.text2),
        ),
        if (file != null) ...[
          PdgCard(
            child: Row(
              children: [
                PdgIcon(PdgUiIcon.lock, size: 20, color: c.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.text(PdgTextSize.s15, weight: 500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.restoreFileDate(
                          labels.dayMonthYear(
                            CivilDate.fromDateTime(_fileDate!),
                          ),
                        ),
                        style: t.subtle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PdgTextField(
            controller: _phrase,
            label: l10n.backupPassphrase,
            obscureText: true,
            enabled: !_working,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _open(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ],
        ?errorText,
      ],
    );
  }
}

/// « Remplacer sans sauvegarder ? » : `true` pour remplacer.
class _ReplaceSheet extends StatelessWidget {
  const _ReplaceSheet();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return PdgSheet(
      semanticLabel: l10n.restoreConfirmTitle,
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
            l10n.restoreConfirmTitle,
            style: t.display(PdgDisplaySize.s20, weight: 600),
          ),
        ),
        Text(
          l10n.restoreConfirmBody,
          style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                variant: PdgButtonVariant.destructive,
                label: l10n.restoreReplace,
                onPressed: () => navigator.pop(true),
              ),
              const SizedBox(height: 4),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.restoreCancel,
                onPressed: () => navigator.pop(false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
