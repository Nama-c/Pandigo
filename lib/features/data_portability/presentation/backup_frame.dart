import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Cadre des écrans de sauvegarde et de restauration (D-50, d'après les
/// formulaires plein écran comme E13) : fermer (X) et titre centré, contenu
/// défilant au-dessus du clavier, boutons en bas.
class BackupFrame extends StatelessWidget {
  const BackupFrame({
    required this.title,
    required this.children,
    this.actions = const [],
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                context.pdgGutter,
                insets.top + 10,
                context.pdgGutter,
                insets.bottom + 32,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      constraints.maxHeight - insets.top - insets.bottom - 42,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 44,
                          child: Row(
                            children: [
                              PdgIconButton(
                                icon: PdgUiIcon.close,
                                iconSize: 18,
                                strokeWidth: 2.2,
                                semanticLabel: l10n.backupClose,
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    style: t.text(PdgTextSize.s15, weight: 600),
                                  ),
                                ),
                              ),
                              const SizedBox(width: PdgSize.touchMin),
                            ],
                          ),
                        ),
                        for (final child in children) ...[
                          const SizedBox(height: 18),
                          child,
                        ],
                      ],
                    ),
                    if (actions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, action) in actions.indexed) ...[
                              if (i > 0) const SizedBox(height: 6),
                              action,
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Encadré d'information : pastille d'icône, titre 15/600 et texte 14.
/// [warning] : fond `statusWarnBg`, icône `statusWarn`.
class BackupNotice extends StatelessWidget {
  const BackupNotice({
    required this.icon,
    required this.body,
    this.title,
    this.warning = false,
    super.key,
  });

  final PdgUiIcon icon;
  final String? title;
  final String body;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warning ? c.statusWarnBg : c.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: warning ? null : c.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PdgIcon(icon, size: 20, color: warning ? c.statusWarn : c.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(title!, style: t.text(PdgTextSize.s15, weight: 600)),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    body,
                    style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
