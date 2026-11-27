import Flutter
import Speech
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeAppDataFromSystemBackup()
    // Notifications locales (D-67) : affichées aussi au premier plan.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PandigoPlatform") {
      registerPlatformChannel(messenger: registrar.messenger())
    }
  }

  /// Canal `pandigo/platform` : réglages de Pandigo dans le système (micro
  /// refusé, D-53) et reconnaissance du français sur l'appareil (D-52).
  private func registerPlatformChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "pandigo/platform", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "openAppSettings":
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
        result(nil)
      case "onDeviceSpeech":
        let language = (call.arguments as? String) ?? "fr-FR"
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language))
        result(["available": recognizer?.supportsOnDeviceRecognition ?? false])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Exclut les données de Pandigo des sauvegardes iCloud et de l'ordinateur
  /// (DECISIONS_LOG D-04). Les dossiers « Application Support » et « Documents »
  /// sont marqués à chaque lancement ; tout fichier créé dedans hérite de
  /// l'exclusion. « Caches » et « tmp » ne sont jamais sauvegardés par iOS.
  /// La sauvegarde chiffrée de Pandigo reste la méthode de référence.
  private func excludeAppDataFromSystemBackup() {
    let fileManager = FileManager.default
    let directories: [FileManager.SearchPathDirectory] = [.applicationSupportDirectory, .documentDirectory]
    for directory in directories {
      guard var url = fileManager.urls(for: directory, in: .userDomainMask).first else { continue }
      do {
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
      } catch {
        NSLog("Pandigo: exclusion de la sauvegarde impossible pour \(url.lastPathComponent): \(error)")
      }
    }
  }
}
