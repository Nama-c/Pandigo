import 'package:package_info_plus/package_info_plus.dart';

import '../domain/app_update.dart';

/// Version installée, lue dans le paquet de l'application.
Future<AppVersion?> readInstalledVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return AppVersion.tryParse(info.version);
  } on Object {
    return null;
  }
}
