import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notifications_repository.dart';

/// Notifications locales par flutter_local_notifications (D-67). Les heures
/// sont approximatives sur Android (pas d'alarme exacte). Sans plugin
/// (tests), rien ne se passe.
final class SystemLocalNotifier implements LocalNotifier {
  SystemLocalNotifier({required this.channelNames});

  /// Noms des canaux Android, en français (réglables dans le système).
  final Map<NoticeChannel, String> channelNames;

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _detection = MethodChannel('pandigo/payment_detection');
  Future<bool>? _ready;

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _init() => _ready ??= () async {
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      // Fuseau inconnu : UTC, les heures resteront proches.
    }
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_launcher_monochrome'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      return true;
    } on Object {
      // Pas de plugin (tests) ou plateforme sans notifications.
      return false;
    }
  }();

  NotificationDetails _details(NoticeChannel channel) => NotificationDetails(
    android: AndroidNotificationDetails(
      'pandigo_${channel.name}',
      channelNames[channel] ?? channel.name,
      icon: 'ic_launcher_monochrome',
    ),
    iOS: const DarwinNotificationDetails(),
  );

  @override
  Future<bool> permissionGranted() async {
    if (!await _init()) return false;
    try {
      if (_android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.areNotificationsEnabled() ??
            false;
      }
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      if (_android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      }
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true, badge: true) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> show(
    int id, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async {
    if (!await _init()) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(channel),
    );
  }

  @override
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async {
    if (!await _init()) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime(
        tz.local,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
      ),
      notificationDetails: _details(channel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }

  @override
  Future<void> scheduleDaily(
    int id,
    int hour, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async {
    if (!await _init()) return;
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: next,
      notificationDetails: _details(channel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      title: title,
      body: body,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!await _init()) return;
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    if (!await _init()) return;
    await _plugin.cancelAll();
  }

  @override
  Future<void> setDetectionNotices({
    required bool enabled,
    required String title,
    required String body,
  }) async {
    if (!_android) return;
    try {
      await _detection.invokeMethod<void>('setNotices', {
        'enabled': enabled,
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Tests.
    }
  }
}
