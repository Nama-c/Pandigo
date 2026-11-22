import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../core/error/result.dart';
import '../domain/backup.dart';

/// Paramètres Argon2id (RFC 9106). Par défaut, la deuxième recommandation de
/// la RFC, retenue après l'essai E-2 (D-51) : 64 Mio, 3 passes, 4 voies.
typedef Argon2Params = ({int memoryKiB, int iterations, int parallelism});

const defaultArgon2 = (memoryKiB: 65536, iterations: 3, parallelism: 4);

/// En-tête en clair d'une sauvegarde (ARCHITECTURE.md §13.1).
final class BackupHeader {
  const BackupHeader({
    required this.format,
    required this.schemaVersion,
    required this.createdAt,
    required this.appVersion,
    required this.argon2,
    required this.salt,
    required this.nonce,
  });

  final int format;
  final int schemaVersion;
  final DateTime createdAt;
  final String appVersion;
  final Argon2Params argon2;
  final List<int> salt;
  final List<int> nonce;

  Map<String, Object?> toJson() => {
    'format': format,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'appVersion': appVersion,
    'kdf': {
      'name': 'argon2id',
      'memoryKiB': argon2.memoryKiB,
      'iterations': argon2.iterations,
      'parallelism': argon2.parallelism,
      'salt': base64.encode(salt),
    },
    'cipher': {'name': 'aes-256-gcm', 'nonce': base64.encode(nonce)},
  };

  static BackupHeader fromJson(Map<String, Object?> json) {
    final kdf = json['kdf']! as Map<String, Object?>;
    final cipher = json['cipher']! as Map<String, Object?>;
    if (kdf['name'] != 'argon2id' || cipher['name'] != 'aes-256-gcm') {
      throw const FormatException('algorithme inconnu');
    }
    return BackupHeader(
      format: json['format']! as int,
      schemaVersion: json['schemaVersion']! as int,
      createdAt: DateTime.parse(json['createdAt']! as String).toLocal(),
      appVersion: json['appVersion']! as String,
      argon2: (
        memoryKiB: kdf['memoryKiB']! as int,
        iterations: kdf['iterations']! as int,
        parallelism: kdf['parallelism']! as int,
      ),
      salt: base64.decode(kdf['salt']! as String),
      nonce: base64.decode(cipher['nonce']! as String),
    );
  }
}

/// Conteneur de sauvegarde (ADR-0013) :
///
/// ```
/// « PANDIGO-BACKUP » | longueur de l'en-tête (4 octets, gros-boutiste)
/// | en-tête JSON en clair | charge utile chiffrée | étiquette GCM (16)
/// ```
///
/// La charge utile est un JSON compressé (gzip), chiffré en AES-256-GCM avec
/// une clé dérivée de la phrase par Argon2id ; sel (16 octets) et nonce (12)
/// sont tirés à chaque sauvegarde. Tout ce qui précède la charge utile est
/// authentifié comme donnée associée.
final class BackupCodec {
  const BackupCodec({this.argon2 = defaultArgon2});

  /// Version du conteneur (distincte de la version du schéma, §15).
  static const formatVersion = 1;

  static final _magic = ascii.encode('PANDIGO-BACKUP');
  static final _aes = AesGcm.with256bits();

  final Argon2Params argon2;

  Future<List<int>> seal({
    required Map<String, Object?> payload,
    required int schemaVersion,
    required String appVersion,
    required DateTime createdAt,
    required String passphrase,
  }) async {
    final random = Random.secure();
    List<int> bytes(int n) => List<int>.generate(n, (_) => random.nextInt(256));
    final header = BackupHeader(
      format: formatVersion,
      schemaVersion: schemaVersion,
      createdAt: createdAt,
      appVersion: appVersion,
      argon2: argon2,
      salt: bytes(16),
      nonce: bytes(12),
    );
    final headerBytes = utf8.encode(jsonEncode(header.toJson()));
    final prefix = BytesBuilder()
      ..add(_magic)
      ..add(_uint32(headerBytes.length))
      ..add(headerBytes);
    final aad = prefix.toBytes();
    final key = await _derive(passphrase, header);
    final box = await _aes.encrypt(
      gzip.encode(utf8.encode(jsonEncode(payload))),
      secretKey: key,
      nonce: header.nonce,
      aad: aad,
    );
    return (BytesBuilder()
          ..add(aad)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  /// En-tête de [bytes] et longueur de tout ce qui le précède compris.
  Result<({BackupHeader header, int prefixLength}), BackupFailure> readHeader(
    List<int> bytes,
  ) {
    final start = _magic.length + 4;
    if (bytes.length < start + 16) return const Err(BackupNotPandigo());
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return const Err(BackupNotPandigo());
    }
    final length = ByteData.sublistView(
      Uint8List.fromList(bytes.sublist(_magic.length, start)),
    ).getUint32(0);
    if (start + length + 16 > bytes.length) {
      return const Err(BackupNotPandigo());
    }
    try {
      final json = jsonDecode(
        utf8.decode(bytes.sublist(start, start + length)),
      );
      final header = BackupHeader.fromJson(json as Map<String, Object?>);
      if (header.format > formatVersion) return const Err(BackupTooNew());
      return Ok((header: header, prefixLength: start + length));
    } on Object {
      return const Err(BackupNotPandigo());
    }
  }

  /// Déchiffre la charge utile de [bytes].
  Future<
    Result<({BackupHeader header, Map<String, Object?> payload}), BackupFailure>
  >
  open(List<int> bytes, String passphrase) async {
    final read = readHeader(bytes);
    final ({BackupHeader header, int prefixLength}) found;
    switch (read) {
      case Ok(:final value):
        found = value;
      case Err(:final failure):
        return Err(failure);
    }
    final header = found.header;
    final cipherText = bytes.sublist(found.prefixLength, bytes.length - 16);
    final mac = bytes.sublist(bytes.length - 16);
    final List<int> clear;
    try {
      clear = await _aes.decrypt(
        SecretBox(cipherText, nonce: header.nonce, mac: Mac(mac)),
        secretKey: await _derive(passphrase, header),
        aad: bytes.sublist(0, found.prefixLength),
      );
    } on SecretBoxAuthenticationError {
      return const Err(BackupWrongPassphraseOrCorrupt());
    }
    try {
      final payload = jsonDecode(utf8.decode(gzip.decode(clear)));
      return Ok((header: header, payload: payload as Map<String, Object?>));
    } on Object {
      return const Err(BackupInvalidContent());
    }
  }

  Future<SecretKey> _derive(String passphrase, BackupHeader header) => Argon2id(
    memory: header.argon2.memoryKiB,
    iterations: header.argon2.iterations,
    parallelism: header.argon2.parallelism,
    hashLength: 32,
  ).deriveKeyFromPassword(password: passphrase, nonce: header.salt);

  static List<int> _uint32(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
}
