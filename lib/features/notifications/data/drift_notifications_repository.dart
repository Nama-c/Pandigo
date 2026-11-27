import 'dart:convert';

import 'package:clock/clock.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../domain/notifications.dart';
import '../domain/notifications_repository.dart';

/// Réglages des notifications dans `settings` (réglages de l'appareil, hors
/// sauvegarde, effacés avec les données).
final class DriftNotificationsRepository implements NotificationsRepository {
  DriftNotificationsRepository(this._db, {required this._clock});

  final PandigoDatabase _db;
  final Clock _clock;

  static const budgetKey = 'notif_budget';
  static const detectionKey = 'notif_detection';
  static const plannedKey = 'notif_planned';
  static const reminderKey = 'notif_reminder';
  static const reminderHourKey = 'notif_reminder_hour';
  static const sentKey = 'notif_budget_sent';
  static const _keys = [
    budgetKey,
    detectionKey,
    plannedKey,
    reminderKey,
    reminderHourKey,
  ];

  @override
  Stream<NotificationSettings> watch() =>
      (_db.select(_db.settings)..where((s) => s.key.isIn(_keys))).watch().map((
        rows,
      ) {
        final values = {for (final r in rows) r.key: r.value};
        final hour = int.tryParse(values[reminderHourKey] ?? '');
        return NotificationSettings(
          budget: values[budgetKey] == 'true',
          detection: values[detectionKey] == 'true',
          planned: values[plannedKey] == 'true',
          reminder: values[reminderKey] == 'true',
          reminderHour: reminderHours.contains(hour)
              ? hour!
              : defaultReminderHour,
        );
      }).distinct();

  @override
  Future<void> save(NotificationSettings settings) => _db.transaction(() async {
    await _set(budgetKey, '${settings.budget}');
    await _set(detectionKey, '${settings.detection}');
    await _set(plannedKey, '${settings.planned}');
    await _set(reminderKey, '${settings.reminder}');
    await _set(reminderHourKey, '${settings.reminderHour}');
  });

  @override
  Future<Map<String, String>> sentBudgetAlerts() async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(sentKey))).getSingleOrNull();
    if (row == null) return {};
    final decoded = jsonDecode(row.value);
    if (decoded is! Map) return {};
    return {
      for (final e in decoded.entries)
        if (e.value is String) '${e.key}': e.value as String,
    };
  }

  @override
  Future<void> markBudgetAlerts(Map<String, String> levels) async {
    final sent = {...await sentBudgetAlerts(), ...levels};
    // Seules les périodes récentes comptent : les plus anciennes sont
    // oubliées (clé « budget:AAAA-MM-JJ »).
    final limit = _clock.now().subtract(const Duration(days: 62));
    sent.removeWhere((key, _) {
      final date = DateTime.tryParse(key.split(':').last);
      return date != null && date.isBefore(limit);
    });
    await _set(sentKey, jsonEncode(sent));
  }

  Future<void> _set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: key,
          value: value,
          updatedAt: nowMillis(_clock),
        ),
      );
}
