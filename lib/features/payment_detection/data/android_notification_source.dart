import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import '../domain/payment_detection_repository.dart';
import '../domain/payment_notification.dart';

/// Service Android `PaymentNotificationListener` par le canal
/// `pandigo/payment_detection` (MainActivity). Le service ne garde que les
/// notifications des applications prises en charge (D-58), jusqu'à la
/// prochaine relève ; ailleurs qu'Android, la détection n'existe pas.
final class AndroidNotificationSource implements PaymentNotificationSource {
  AndroidNotificationSource({bool? supported})
    : supported =
          supported ??
          (detectionBuilt &&
              !kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android);

  /// La version « site » de l'APK est compilée sans le service de détection
  /// (D-68) : `--dart-define=PANDIGO_DETECTION=false`, avec
  /// `-P pandigoSite=true` (tool/build_site_apk.sh).
  static const detectionBuilt = bool.fromEnvironment(
    'PANDIGO_DETECTION',
    defaultValue: true,
  );

  static const _channel = MethodChannel('pandigo/payment_detection');

  @override
  final bool supported;

  @override
  Future<bool> hasAccess() async =>
      supported && await _call<bool>('hasAccess') == true;

  @override
  Future<bool> requestAccess() async =>
      supported && await _call<bool>('requestAccess') == true;

  @override
  Future<void> setListening({required bool listening}) async {
    if (supported) await _call<void>('setListening', listening);
  }

  @override
  Future<List<PaymentNotification>> drain() async {
    if (!supported) return const [];
    final raw = await _call<List<Object?>>('drain') ?? const [];
    return [
      for (final item in raw.whereType<Map<Object?, Object?>>())
        PaymentNotification(
          key: '${item['key']}',
          packageName: '${item['package']}',
          postedAt: DateTime.fromMillisecondsSinceEpoch(
            (item['postedAt'] as num?)?.toInt() ?? 0,
          ),
          title: '${item['title'] ?? ''}',
          text: '${item['text'] ?? ''}',
        ),
    ];
  }

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }
}
