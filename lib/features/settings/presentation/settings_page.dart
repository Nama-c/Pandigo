import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../app_update/domain/app_update_providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../../notifications/domain/notifications_providers.dart';
import '../../payment_detection/domain/payment_detection_providers.dart';
import '../../security/domain/security_providers.dart';
import '../../security/domain/security_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/settings_providers.dart';
import '../domain/settings_repository.dart';
import 'erase_data_sheet.dart';

final _currencyProvider = StreamProvider.autoDispose<Currency>(
  (ref) => ref.watch(settingsRepositoryProvider).watchMainCurrency(),
);

final _categoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// Transactions actives, planifiées comprises : ce que contient l'export
/// CSV (D-41).
final _activeCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(transactionRepositoryProvider).watchActiveCount(),
);

final _budgetAlertsProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchBudgetAlertsEnabled(),
);

final _trashProvider = StreamProvider.autoDispose<List<Transaction>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchTrash(now: ref.watch(clockProvider).now()),
);

/// Paramètres (E15) : Général (devise, catégories, début de semaine),
/// Apparence, Confidentialité (E19), Préférences (alertes de budget),
/// Données (export CSV, import, corbeille, stockage, rapport de diagnostic)
/// et « Effacer toutes les données ». Sur Android, Préférences a aussi la
/// détection des paiements (E24).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({
    required this.onOpenCategories,
    required this.onOpenTrash,
    required this.onOpenImport,
    required this.onExportHistory,
    required this.onExportDiagnostics,
    required this.onOpenSecurity,
    required this.onOpenPaymentDetection,
    required this.onOpenNotifications,
    required this.onBackup,
    required this.onRestore,
    required this.onDataErased,
    super.key,
  });

  final VoidCallback onOpenCategories;
  final VoidCallback onOpenTrash;

  /// Import de transactions depuis un fichier (ADR-0020).
  final VoidCallback onOpenImport;

  /// « Exporter l'historique » (§3.12, D-41).
  final VoidCallback onExportHistory;

  /// « Exporter un rapport de diagnostic » (ADR-0015, D-42).
  final VoidCallback onExportDiagnostics;

  /// Confidentialité et sécurité (E19).
  final VoidCallback onOpenSecurity;

  /// Détection des paiements (E24), Android uniquement.
  final VoidCallback onOpenPaymentDetection;

  /// Notifications (D-67).
  final VoidCallback onOpenNotifications;

  /// Sauvegarde chiffrée et restauration (ADR-0013, D-50).
  final VoidCallback onBackup;
  final VoidCallback onRestore;

  /// Après « Effacer toutes les données » : retour à la présentation (D-39).
  final VoidCallback onDataErased;

  static String currencyLabel(AppLocalizations l10n, Currency currency) =>
      switch (currency.code) {
        'XOF' => l10n.currencyXofShort,
        'XAF' => l10n.currencyXafShort,
        'EUR' => l10n.currencyEurShort,
        _ => l10n.currencyUsdShort,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final currency = ref.watch(_currencyProvider).value;
    final categories = ref.watch(_categoriesProvider).value ?? const [];
    final trash = ref.watch(_trashProvider).value ?? const [];
    final activeCount = ref.watch(_activeCountProvider).value ?? 0;
    final budgetAlerts = ref.watch(_budgetAlertsProvider).value;
    final notices = ref.watch(notificationSettingsProvider).value;
    final noticeCount = notices == null
        ? 0
        : [
            notices.budget,
            notices.detection && ref.watch(paymentDetectionSupportedProvider),
            notices.planned,
            notices.reminder,
          ].where((on) => on).length;
    final detectionSupported = ref.watch(paymentDetectionSupportedProvider);
    final updateSupported = ref.watch(updateCheckSupportedProvider);
    final updateCheck = ref.watch(updateCheckStateProvider).value;
    final detectionEnabled = detectionSupported
        ? ref.watch(paymentDetectionEnabledProvider).value
        : null;
    final security = ref.watch(securityStateProvider).value;
    final bio = ref.watch(deviceSecurityProvider).value?.biometric;
    // Libellé biométrique (Q-21, proposition) : Face ID ou Touch ID sur iOS,
    // « Empreinte digitale » sur Android.
    final bioKey = bio == BiometricKind.face
        ? 'face'
        : defaultTargetPlatform == TargetPlatform.iOS
        ? 'touch'
        : 'fingerprint';
    final securitySub = security == null || !security.pinEnabled
        ? l10n.settingsSecurityOff
        : security.biometricEnabled && bio != null
        ? l10n.settingsSecurityOnBio(bioKey)
        : l10n.settingsSecurityOn;
    final theme = ref.watch(themePreferenceProvider).value;
    final active = categories.where((cat) => !cat.isArchived);

    Widget overline(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
      child: Text(text.toUpperCase(), style: t.overline),
    );
    Widget card(List<Widget> rows) => PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: rows),
    );

    final items = <Widget>[
      SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: PdgIconButton(
            icon: PdgUiIcon.chevronLeft,
            semanticLabel: l10n.detailBack,
            strokeWidth: 2.2,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      Semantics(
        header: true,
        child: Text(l10n.settingsTitle, style: t.titleLarge),
      ),
      overline(l10n.settingsGeneral),
      card([
        PdgSettingsRow.info(
          label: l10n.settingsCurrency,
          value: currency == null ? null : currencyLabel(l10n, currency),
        ),
        PdgSettingsRow(
          label: l10n.settingsCategories,
          subtitle: l10n.settingsCategoriesSub(
            active.length,
            active.where((cat) => cat.isCustom).length,
          ),
          onPressed: onOpenCategories,
        ),
        PdgSettingsRow.info(
          label: l10n.settingsWeekStart,
          value: l10n.settingsWeekStartMonday,
          divider: false,
        ),
      ]),
      overline(l10n.settingsAppearance),
      PdgCard(
        padding: const EdgeInsets.all(12),
        child: PdgSegmented<ThemePreference>(
          semanticLabel: l10n.settingsAppearance,
          trackColor: c.surface2,
          // Sombre tant que rien n'est choisi (D-19).
          selected: theme ?? ThemePreference.dark,
          onChanged: (preference) => ref
              .read(settingsRepositoryProvider)
              .setThemePreference(preference),
          segments: [
            PdgSegment(value: ThemePreference.dark, label: l10n.appearanceDark),
            PdgSegment(
              value: ThemePreference.light,
              label: l10n.appearanceLight,
            ),
            PdgSegment(
              value: ThemePreference.system,
              label: l10n.appearanceSystem,
            ),
          ],
        ),
      ),
      overline(l10n.settingsPrivacy),
      card([
        PdgSettingsRow(
          label: l10n.settingsSecurity,
          subtitle: securitySub,
          divider: false,
          onPressed: onOpenSecurity,
        ),
      ]),
      overline(l10n.settingsPreferences),
      card([
        PdgSettingsRow.toggle(
          label: l10n.settingsBudgetAlerts,
          subtitle: l10n.settingsBudgetAlertsSub,
          value: budgetAlerts ?? true,
          onChanged: budgetAlerts == null
              ? null
              : (enabled) => ref
                    .read(settingsRepositoryProvider)
                    .setBudgetAlertsEnabled(enabled: enabled),
        ),
        PdgSettingsRow(
          label: l10n.settingsNotifications,
          value: noticeCount == 0
              ? l10n.settingsNotificationsOff
              : l10n.settingsNotificationsOn(noticeCount),
          divider: detectionSupported || updateSupported,
          onPressed: onOpenNotifications,
        ),
        // Android uniquement (§2, E15).
        if (detectionSupported)
          PdgSettingsRow(
            label: l10n.settingsDetection,
            subtitle: l10n.settingsDetectionSub,
            value: detectionEnabled == true
                ? l10n.settingsDetectionOn
                : l10n.settingsDetectionOff,
            divider: updateSupported,
            onPressed: onOpenPaymentDetection,
          ),
        // Android uniquement, désactivée par défaut (D-70).
        if (updateSupported)
          PdgSettingsRow.toggle(
            label: l10n.settingsUpdateCheck,
            subtitle: l10n.settingsUpdateCheckSub,
            value: updateCheck?.enabled ?? false,
            divider: false,
            onChanged: updateCheck == null
                ? null
                : (enabled) async {
                    await ref
                        .read(appUpdateRepositoryProvider)
                        .setEnabled(enabled: enabled);
                    if (enabled) {
                      await ref
                          .read(appUpdateCheckProvider)
                          .runIfDue(force: true);
                    }
                  },
          ),
      ]),
      overline(l10n.settingsData),
      card([
        PdgSettingsRow(
          label: l10n.settingsBackup,
          subtitle: l10n.settingsBackupSub,
          trailingIcon: PdgUiIcon.download,
          onPressed: onBackup,
        ),
        PdgSettingsRow(
          label: l10n.settingsRestore,
          subtitle: l10n.settingsRestoreSub,
          trailingIcon: PdgUiIcon.upload,
          onPressed: onRestore,
        ),
        PdgSettingsRow(
          label: l10n.settingsExport,
          subtitle: l10n.settingsExportSub(activeCount),
          trailingIcon: PdgUiIcon.download,
          onPressed: onExportHistory,
        ),
        PdgSettingsRow(
          label: l10n.settingsImport,
          subtitle: l10n.settingsImportSub,
          trailingIcon: PdgUiIcon.upload,
          onPressed: onOpenImport,
        ),
        PdgSettingsRow(
          label: l10n.settingsTrash,
          subtitle: l10n.settingsTrashSub(trash.length),
          onPressed: onOpenTrash,
        ),
        PdgSettingsRow.info(
          label: l10n.settingsStorage,
          subtitle: l10n.settingsStorageSub,
          value: l10n.settingsStorageValue,
        ),
        PdgSettingsRow(
          label: l10n.settingsDiagnostic,
          subtitle: l10n.settingsDiagnosticSub,
          trailingIcon: PdgUiIcon.download,
          onPressed: onExportDiagnostics,
          divider: false,
        ),
      ]),
      // Dernière ligne des paramètres, à part, en corail (D-39).
      card([
        PdgSettingsRow(
          label: l10n.settingsErase,
          subtitle: l10n.settingsEraseSub,
          destructive: true,
          chevron: false,
          divider: false,
          onPressed: () async {
            final erased = await showEraseDataSheet(context);
            if (erased == true) onDataErased();
          },
        ),
      ]),
    ];

    return ColoredBox(
      color: c.bg,
      child: DefaultTextStyle(
        style: t.body,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            context.pdgGutter,
            insets.top + 10,
            context.pdgGutter,
            insets.bottom + 40,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => items[i],
        ),
      ),
    );
  }
}
