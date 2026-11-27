import 'package:riverpod/riverpod.dart';

import 'notifications.dart';
import 'notifications_repository.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019).
final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) =>
      throw UnimplementedError('notificationsRepositoryProvider non branché'),
);

/// Branché sur flutter_local_notifications au démarrage ; remplacé dans les
/// tests.
final localNotifierProvider = Provider<LocalNotifier>(
  (ref) => throw UnimplementedError('localNotifierProvider non branché'),
);

final notificationSettingsProvider = StreamProvider<NotificationSettings>(
  (ref) => ref.watch(notificationsRepositoryProvider).watch(),
);
