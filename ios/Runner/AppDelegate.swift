import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeAppDataFromSystemBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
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
