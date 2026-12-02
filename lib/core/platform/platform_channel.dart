import 'package:flutter/services.dart';

/// Canal natif `pandigo/platform` (MainActivity, AppDelegate).
abstract final class PandigoPlatform {
  static const _channel = MethodChannel('pandigo/platform');

  /// Ouvre les réglages de Pandigo dans le système (micro refusé, D-53).
  static Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } on PlatformException {
      // Rien à faire : l'utilisateur garde la saisie manuelle.
    } on MissingPluginException {
      // Idem (tests, plateformes sans canal).
    }
  }

  /// Ouvre [url] dans le navigateur (page de téléchargement, D-70) ; `false`
  /// si rien n'a pu l'ouvrir.
  static Future<bool> openUrl(String url) async {
    try {
      return await _channel.invokeMethod<bool>('openUrl', url) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Le français est-il reconnu sur l'appareil, sans réseau (D-52) ?
  /// Android : à partir de l'API 33, langue installée sur l'appareil ;
  /// iOS : `supportsOnDeviceRecognition`.
  static Future<bool> onDeviceSpeech({String language = 'fr'}) async {
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'onDeviceSpeech',
        language,
      );
      return result?['available'] == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
