import 'dart:convert';
import 'dart:io';

import '../domain/app_update.dart';

/// Dernière publication du dépôt GitHub de Pandigo, d'où le site propose les
/// APK (D-68, D-70). Une seule requête, sans identifiant ni donnée de
/// l'utilisateur ; une erreur donne `null`.
final class GitHubReleaseSource implements ReleaseSource {
  const GitHubReleaseSource();

  static final _latest = Uri.parse(
    'https://api.github.com/repos/Nama-c/Pandigo/releases/latest',
  );
  static const _timeout = Duration(seconds: 10);

  @override
  Future<AppVersion?> latestVersion() async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(_latest).timeout(_timeout);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'Pandigo');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_timeout);
      final json = jsonDecode(body);
      if (json is! Map<String, Object?>) return null;
      final tag = json['tag_name'];
      return tag is String ? AppVersion.tryParse(tag) : null;
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
