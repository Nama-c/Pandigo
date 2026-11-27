import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/diagnostics_log.dart';
import '../../../core/error/diagnostics_providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_insights.dart';
import '../../budgets/domain/budget_providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/notifications.dart';
import '../domain/notifications_providers.dart';
import '../domain/notifications_repository.dart';

/// Tient les notifications à jour (D-67) : rappel du soir, opérations
/// planifiées du jour, paiements détectés (par le service Android) et seuils
/// de budget franchis. Lancé au démarrage, relancé à chaque retour au
/// premier plan ; suit les réglages, les opérations planifiées et les
/// budgets tant que l'application est ouverte.
final notificationCoordinatorProvider = Provider<NotificationCoordinator>((
  ref,
) {
  final coordinator = NotificationCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final class NotificationCoordinator {
  NotificationCoordinator(this._ref);

  final Ref _ref;
  final _subscriptions = <StreamSubscription<Object?>>[];
  NotificationSettings _settings = const NotificationSettings();
  bool _started = false;

  AppLocalizations get _l10n => lookupAppLocalizations(const Locale('fr'));
  LocalNotifier get _notifier => _ref.read(localNotifierProvider);

  /// Commence à suivre les réglages, les opérations planifiées et les
  /// budgets ; sans effet la seconde fois.
  void start() {
    if (_started) return;
    _started = true;
    final repository = _ref.read(notificationsRepositoryProvider);
    _subscriptions
      ..add(
        repository.watch().listen((settings) {
          _settings = settings;
          _guard(refresh);
        }),
      )
      ..add(_plannedStream().listen((planned) => _guard(() => _plan(planned))))
      ..add(_budgetStream(PeriodKind.weekly).listen(_onBudgets))
      ..add(_budgetStream(PeriodKind.monthly).listen(_onBudgets));
  }

  void dispose() {
    for (final s in _subscriptions) {
      s.cancel().ignore();
    }
  }

  /// Reprogramme tout (démarrage, retour au premier plan, réglages).
  Future<void> refresh() async {
    final l10n = _l10n;
    final settings = _settings;
    final notifier = _notifier;
    await notifier.setDetectionNotices(
      enabled: settings.detection,
      title: l10n.noticeDetectionTitle,
      body: l10n.noticeDetectionBody,
    );
    await notifier.cancel(NoticeIds.reminder);
    if (settings.reminder) {
      await notifier.scheduleDaily(
        NoticeIds.reminder,
        settings.reminderHour,
        channel: NoticeChannel.reminder,
        title: l10n.noticeReminderTitle,
        body: l10n.noticeReminderBody,
      );
    }
    final today = _ref.read(clockProvider).today();
    final planned = await _ref
        .read(transactionRepositoryProvider)
        .watchPlanned(today: today)
        .first;
    await _plan(planned);
  }

  /// Le budget est activé : les seuils déjà franchis ne sont pas signalés
  /// après coup, seuls les suivants le seront.
  Future<void> snapshotBudgets() async {
    final today = _ref.read(clockProvider).today();
    final repository = _ref.read(budgetRepositoryProvider);
    final usages = [
      ...await repository.watchUsage(PeriodKind.weekly, today: today).first,
      ...await repository.watchUsage(PeriodKind.monthly, today: today).first,
    ];
    await _ref.read(notificationsRepositoryProvider).markBudgetAlerts({
      for (final crossing in budgetCrossings(usages, const {}))
        crossing.key: crossing.level.name,
    });
  }

  Stream<List<Transaction>> _plannedStream() {
    final today = _ref.read(clockProvider).today();
    return _ref.read(transactionRepositoryProvider).watchPlanned(today: today);
  }

  Stream<List<BudgetUsage>> _budgetStream(PeriodKind kind) {
    final today = _ref.read(clockProvider).today();
    return _ref.read(budgetRepositoryProvider).watchUsage(kind, today: today);
  }

  Future<void> _plan(List<Transaction> planned) async {
    final notifier = _notifier;
    for (var i = 0; i < maxPlannedNotices; i++) {
      await notifier.cancel(NoticeIds.plannedFirst + i);
    }
    if (!_settings.planned) return;
    final l10n = _l10n;
    final names = await _categoryNames();
    final notices = plannedNotices(
      planned,
      now: _ref.read(clockProvider).now(),
    );
    for (final notice in notices) {
      final t = notice.transaction;
      final title =
          t.description ?? names[t.categoryId] ?? l10n.noticePlannedFallback;
      await notifier.scheduleAt(
        notice.id,
        notice.at,
        channel: NoticeChannel.planned,
        title: l10n.noticePlannedTitle,
        body: l10n.noticePlannedBody(
          title,
          formatAmount(t.signedAmount, sign: AmountSign.always).text,
        ),
      );
    }
  }

  void _onBudgets(List<BudgetUsage> usages) => _guard(() async {
    if (!_settings.budget) return;
    final alerts = await _ref
        .read(settingsRepositoryProvider)
        .watchBudgetAlertsEnabled()
        .first;
    if (!alerts) return;
    final repository = _ref.read(notificationsRepositoryProvider);
    final crossings = budgetCrossings(
      usages,
      await repository.sentBudgetAlerts(),
    );
    if (crossings.isEmpty) return;
    await repository.markBudgetAlerts({
      for (final c in crossings) c.key: c.level.name,
    });
    final l10n = _l10n;
    final names = await _categoryNames();
    for (final crossing in crossings) {
      final usage = crossing.usage;
      final name = names[usage.budget.categoryId] ?? '';
      final percent = '${budgetPercent(usage.spent, usage.budget.limit)}';
      await _notifier.show(
        NoticeIds.budgetFirst + usage.budget.id.hashCode.abs() % 1000,
        channel: NoticeChannel.budget,
        title: crossing.level == BudgetStatus.over
            ? l10n.noticeBudgetOverTitle(name)
            : l10n.noticeBudgetWarnTitle(name),
        body: l10n.noticeBudgetBody(
          percent,
          formatAmount(usage.spent).text,
          formatAmount(usage.budget.limit).text,
        ),
      );
    }
  });

  Future<Map<String, String>> _categoryNames() async {
    final l10n = _l10n;
    final all = await _ref.read(categoryRepositoryProvider).watchAll().first;
    return {
      for (final Category c in all)
        c.id:
            (c.presetKey == null
                ? null
                : presetCategoryName(l10n, c.presetKey!)) ??
            c.name,
    };
  }

  /// Une notification manquée ne doit jamais gêner l'application.
  void _guard(Future<void> Function() body) {
    body().catchError((Object error, StackTrace stack) {
      _ref
          .read(diagnosticsLogProvider)
          .record(
            DiagnosticEvent(
              'notifications.failed',
              level: DiagnosticSeverity.warning,
              error: error,
              stackTrace: stack,
            ),
          );
    });
  }
}
