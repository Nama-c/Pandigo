import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:riverpod/misc.dart';

import '../core/database/data_reset.dart';
import '../core/database/database_providers.dart';
import '../core/database/pandigo_database.dart';
import '../core/error/diagnostics_log.dart';
import '../core/error/diagnostics_providers.dart';
import '../core/time/time_providers.dart';
import '../features/app_update/data/drift_app_update_repository.dart';
import '../features/app_update/data/github_release_source.dart';
import '../features/app_update/data/platform_app_version.dart';
import '../features/app_update/domain/app_update.dart';
import '../features/app_update/domain/app_update_providers.dart';
import '../features/balance/data/drift_balance_repository.dart';
import '../features/balance/domain/balance_providers.dart';
import '../features/budgets/data/drift_budget_repository.dart';
import '../features/budgets/domain/budget_providers.dart';
import '../features/categories/data/drift_category_repository.dart';
import '../features/categories/domain/category_providers.dart';
import '../features/data_portability/data/backup_codec.dart';
import '../features/data_portability/data/drift_backup_repository.dart';
import '../features/data_portability/domain/backup_providers.dart';
import '../features/data_portability/presentation/export_actions.dart';
import '../features/notifications/data/drift_notifications_repository.dart';
import '../features/notifications/data/system_local_notifier.dart';
import '../features/notifications/domain/notifications_providers.dart';
import '../features/notifications/domain/notifications_repository.dart';
import '../features/payment_detection/data/android_notification_source.dart';
import '../features/payment_detection/data/drift_payment_detection_repository.dart';
import '../features/payment_detection/domain/payment_detection_providers.dart';
import '../features/payment_detection/domain/payment_detection_repository.dart';
import '../features/security/data/local_device_auth.dart';
import '../features/security/data/pin_hasher.dart';
import '../features/security/data/secret_store.dart';
import '../features/security/data/stored_security_repository.dart';
import '../features/security/domain/security_providers.dart';
import '../features/security/domain/security_repository.dart';
import '../features/settings/data/drift_settings_repository.dart';
import '../features/settings/domain/settings_providers.dart';
import '../features/transactions/data/drift_transaction_repository.dart';
import '../features/transactions/domain/transaction_providers.dart';
import '../features/voice/data/device_speech_recognizer.dart';
import '../features/voice/domain/voice_providers.dart';
import '../features/voice/domain/voice_session.dart';

/// Branchements des fournisseurs déclarés dans le domaine sur leurs
/// implémentations (ADR-0019). Une fonctionnalité nouvelle ajoute ici le sien.
///
/// [secrets], [deviceAuth] et [hasher] remplacent le trousseau,
/// `local_auth` et le hash de 150 000 itérations dans les tests ;
/// [backupCodec], l'Argon2id de 64 Mio ; [speech], la reconnaissance
/// vocale du système ; [notifications], le service Android de détection ;
/// [releases] et [installedVersion], la lecture des publications et la
/// version installée (D-70).
List<Override> pandigoOverrides({
  required PandigoDatabase database,
  required DiagnosticsLog log,
  SecretStore secrets = const SystemSecretStore(),
  DeviceAuth? deviceAuth,
  PinHasher hasher = const PinHasher(),
  BackupCodec backupCodec = const BackupCodec(),
  SpeechRecognizer? speech,
  PaymentNotificationSource? notifications,
  LocalNotifier? notifier,
  ReleaseSource releases = const GitHubReleaseSource(),
  AppVersion? installedVersion,
}) => [
  databaseProvider.overrideWithValue(database),
  diagnosticsLogProvider.overrideWithValue(log),
  categoryRepositoryProvider.overrideWith(
    (ref) => DriftCategoryRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  transactionRepositoryProvider.overrideWith(
    (ref) => DriftTransactionRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  budgetRepositoryProvider.overrideWith(
    (ref) => DriftBudgetRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  balanceRepositoryProvider.overrideWith(
    (ref) => DriftBalanceRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  settingsRepositoryProvider.overrideWith(
    (ref) => DriftSettingsRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  securityRepositoryProvider.overrideWith(
    (ref) => StoredSecurityRepository(
      secrets,
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
      hasher: hasher,
    ),
  ),
  deviceAuthProvider.overrideWith((ref) => deviceAuth ?? LocalDeviceAuth()),
  // Le code d'accès vit hors de la base : effacé avec elle (D-39, D-46).
  dataResetProvider.overrideWith(
    (ref) => DataReset(
      ref.watch(databaseProvider),
      ref.watch(diagnosticsLogProvider),
      also: [
        ref.watch(securityRepositoryProvider).eraseSecrets,
        // La file du service Android et son activation (étape 14).
        () => ref
            .read(paymentNotificationSourceProvider)
            .setListening(listening: false),
        // Notifications programmées (D-67).
        () => ref.read(localNotifierProvider).cancelAll(),
      ],
    ),
  ),
  backupRepositoryProvider.overrideWith(
    (ref) => DriftBackupRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
      appInfo: ref.watch(appInfoReaderProvider),
      codec: backupCodec,
    ),
  ),
  speechRecognizerProvider.overrideWith(
    (ref) => speech ?? DeviceSpeechRecognizer(),
  ),
  paymentDetectionRepositoryProvider.overrideWith(
    (ref) => DriftPaymentDetectionRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  paymentNotificationSourceProvider.overrideWith(
    (ref) => notifications ?? AndroidNotificationSource(),
  ),
  notificationsRepositoryProvider.overrideWith(
    (ref) => DriftNotificationsRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  localNotifierProvider.overrideWith(
    (ref) =>
        notifier ??
        SystemLocalNotifier(
          channelNames: {
            NoticeChannel.budget: 'Budgets',
            NoticeChannel.planned: 'Opérations à venir',
            NoticeChannel.reminder: 'Rappel de saisie',
          },
        ),
  ),
  appUpdateRepositoryProvider.overrideWith(
    (ref) => DriftAppUpdateRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  releaseSourceProvider.overrideWithValue(releases),
  currentAppVersionProvider.overrideWith(
    (ref) async => installedVersion ?? await readInstalledVersion(),
  ),
  // Android seulement : l'application s'y installe aussi depuis le site.
  updateCheckSupportedProvider.overrideWithValue(
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
  ),
];
