import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import '../domain/diagnostic_report.dart';
import '../domain/file_sharing.dart';

/// Version lue dans le paquet installé, système lu par `dart:io`.
final class PlatformAppInfoReader implements AppInfoReader {
  const PlatformAppInfoReader();

  @override
  Future<AppInfo> read() async {
    final info = await PackageInfo.fromPlatform();
    final name = Platform.isIOS
        ? 'iOS'
        : Platform.isAndroid
        ? 'Android'
        : Platform.operatingSystem;
    return AppInfo(
      version: info.version,
      build: info.buildNumber,
      system: '$name ${Platform.operatingSystemVersion}',
    );
  }
}
