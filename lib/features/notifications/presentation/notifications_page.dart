import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/platform_channel.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../payment_detection/domain/payment_detection_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../domain/notifications.dart';
import '../domain/notifications_providers.dart';
import 'notification_coordinator.dart';

final _budgetAlertsProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchBudgetAlertsEnabled(),
);

/// Notifications (D-67, non dessiné), depuis Paramètres › Préférences : un
/// interrupteur par type (budgets, paiements détectés sur Android,
/// opérations à venir, rappel du soir avec son heure). L'autorisation du
/// système est demandée au premier interrupteur activé ; refusée, un toast
/// propose les réglages du téléphone.
///
/// [systemScreen] entoure la demande d'autorisation pour qu'elle ne
/// verrouille pas Pandigo au retour (§3.17).
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({required this.systemScreen, super.key});

  final Future<bool> Function(Future<bool> Function() body) systemScreen;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _busy = false;

  Future<void> _save(
    NotificationSettings current,
    NotificationSettings next,
  ) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final turnedOn =
        (next.budget && !current.budget) ||
        (next.detection && !current.detection) ||
        (next.planned && !current.planned) ||
        (next.reminder && !current.reminder);
    setState(() => _busy = true);
    try {
      if (turnedOn) {
        final notifier = ref.read(localNotifierProvider);
        final granted =
            await notifier.permissionGranted() ||
            await widget.systemScreen(notifier.requestPermission);
        if (!mounted) return;
        if (!granted) {
          PdgToast.show(
            context,
            l10n.notificationsDenied,
            tone: PdgToastTone.warn,
            aboveTabBar: false,
            action: (
              label: l10n.notificationsOpenSettings,
              onPressed: PandigoPlatform.openAppSettings,
            ),
          );
          return;
        }
      }
      // Les seuils déjà franchis ne sont pas signalés après coup.
      if (next.budget && !current.budget) {
        await ref.read(notificationCoordinatorProvider).snapshotBudgets();
      }
      await ref.read(notificationsRepositoryProvider).save(next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final settings = ref.watch(notificationSettingsProvider).value;
    final detectionSupported = ref.watch(paymentDetectionSupportedProvider);
    final detectionOn = detectionSupported
        ? ref.watch(paymentDetectionEnabledProvider).value ?? false
        : false;
    final budgetAlerts = ref.watch(_budgetAlertsProvider).value ?? true;

    Widget note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 0),
      child: Text(text, style: t.text(PdgTextSize.s13, color: c.statusWarn)),
    );

    final items = <Widget>[
      SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.detailBack,
            strokeWidth: 2.2,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      Semantics(
        header: true,
        child: Text(l10n.notificationsTitle, style: t.titleLarge),
      ),
      Text(
        l10n.notificationsInfo,
        style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
      ),
      if (settings != null) ...[
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              PdgSettingsRow.toggle(
                label: l10n.notificationsBudget,
                subtitle: l10n.notificationsBudgetSub,
                value: settings.budget,
                onChanged: _busy
                    ? null
                    : (on) => _save(settings, settings.copyWith(budget: on)),
              ),
              if (detectionSupported)
                PdgSettingsRow.toggle(
                  label: l10n.notificationsDetection,
                  subtitle: l10n.notificationsDetectionSub,
                  value: settings.detection,
                  onChanged: _busy
                      ? null
                      : (on) =>
                            _save(settings, settings.copyWith(detection: on)),
                ),
              PdgSettingsRow.toggle(
                label: l10n.notificationsPlanned,
                subtitle: l10n.notificationsPlannedSub,
                value: settings.planned,
                onChanged: _busy
                    ? null
                    : (on) => _save(settings, settings.copyWith(planned: on)),
              ),
              PdgSettingsRow.toggle(
                label: l10n.notificationsReminder,
                subtitle: l10n.notificationsReminderSub,
                value: settings.reminder,
                divider: false,
                onChanged: _busy
                    ? null
                    : (on) => _save(settings, settings.copyWith(reminder: on)),
              ),
            ],
          ),
        ),
        if (settings.reminder)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hour in reminderHours)
                Semantics(
                  label: l10n.notificationsReminderHourA11y(hour),
                  selected: settings.reminderHour == hour,
                  child: ExcludeSemantics(
                    child: PdgChip(
                      label: l10n.notificationsReminderHour(hour),
                      selected: settings.reminderHour == hour,
                      onPressed: () => _save(
                        settings,
                        settings.copyWith(reminderHour: hour),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (settings.budget && !budgetAlerts)
          note(l10n.notificationsBudgetNeedsAlerts),
        if (settings.detection && detectionSupported && !detectionOn)
          note(l10n.notificationsDetectionNeedsDetection),
      ],
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            context.pdgGutter,
            insets.top + 10,
            context.pdgGutter,
            insets.bottom + 40,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => items[i],
        ),
      ),
    );
  }
}
