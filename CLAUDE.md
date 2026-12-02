# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository state

Pandigo is a personal-finance mobile app (French UI, XOF/FCFA by default, West Africa focus) built as a single **Flutter/Dart** codebase for iOS and Android. The Git repository (Git Flow, no remote) holds the requirements, the architecture (`docs/`, 18 accepted ADRs), the design sources and the Flutter project. Steps 1 and 2 of `docs/IMPLEMENTATION_PLAN.md` are done: the Flutter project and the full design system (tokens, icons, `Pdg*` components, catalog). Step 3a (`feature/money-time`) is done too: pure-Dart `core/money` (`Money`, `Currency` registry XOF/XAF/EUR/USD, `formatAmount`), `core/time` (`CivilDate`, `CivilTime`, `Period`, `Clock` helpers), `core/error` (`Failure`, `Result`, `DiagnosticsLog` with its content rule) and `core/l10n/date_labels.dart`. Step 3b (`feature/local-database`) is done: SQLite schema v1 in `lib/core/database/schema.drift` (generated `pandigo_database.g.dart` is tracked, snapshot in `drift_schemas/`), shared predicates (`predicates.dart`), 30-day `TrashPurge`, and for categories, transactions, budgets, balance and settings a pure domain (entities, sealed `Failure`s, repository interface, provider in `domain/*_providers.dart`) plus a `Drift*Repository` in `data/`. Providers are plugged into their implementations in `lib/app/dependencies.dart` (ADR-0019); `bootstrap()` opens the log, the database and the purge before `runApp`. Data tests use `test/core/database/test_database.dart` (in-memory database, adjustable clock). Step 4a (`feature/app-shell`) is done: `lib/app/router/app_router.dart` (go_router, `AppRoutes`, four-branch `StatefulShellRoute`), `lib/app/shell/app_shell.dart` (tab bar C01 over the active tab), `PdgSheetPage` for full-screen sheets (result returned to the origin, which shows the toast), live theme from `themePreferenceProvider` (dark until chosen, D-19). The tab pages show only their large title until their step (D-21). Widget tests use `test/app/app_test_harness.dart` (`pumpPandigoApp`, `FakeSettingsRepository`). Step 4b (`feature/onboarding`) is done: `lib/features/onboarding/` (splash E01, three-page intro E02 with illustrations, three-step setup E03 as a `PdgSheetPage`, `CompleteSetup` use case); the app starts on `/splash`, which goes to `/onboarding` on first use and `/home` otherwise; the welcome toast is shown on the root navigator overlay 800 ms after arriving home. Journey A is covered end to end by `test/app/journey_a_test.dart` on a real in-memory database (in widget tests, let Drift answer with `tester.runAsync`, and avoid `pumpAndSettle` on intro page 3, which animates forever). Step 5 (`feature/transactions`) is done: `lib/features/transactions/presentation/` holds the E08 entry sheet (`showEntrySheet`, « Dicter » disabled until voice, D-25), the E09 form (`TransactionFormPage` + `TransactionFormController`; keypad rules in the pure `domain/amount_entry.dart`, comma key for EUR/USD, D-26), the E11 picker, the calendar sheet (D-22), the E06 history (`buildHistory` in `history_view.dart`: filter, accent-insensitive search, day groups, totals per currency) and the E07 detail with deletion (D-23). Add/open flows live in `lib/app/router/transaction_flows.dart`; full-screen pages return the toast message to their origin. There is no `Scaffold`: a screen with a system keyboard pads itself by `MediaQuery.viewInsetsOf` and fields unfocus on a tap outside. Journeys B and D: `test/app/journey_b_d_test.dart`; history, edit and deletion: `test/app/journey_history_test.dart`. The transaction trash (`feature/trash`, D-27, design in `design/canvas/TrashGallery.dc.html`) is done too: `trash_page.dart` and `trash_sheets.dart` (`trashProvider`, delete and empty confirmations), opened from the history header; deletion shows a 5-second `PdgToast` with an « Annuler » action; `restoreAll` and `emptyTrash` on the repository; the 30-day retention lives in `core/time/retention.dart` (D-28: the design's "until emptied" wording is adapted). Step 6 (`feature/categories`) is done: `lib/features/categories/presentation/` (E16 `CategoriesPage`, E17 `CategoryEditPage` returning a `CategoryEditOutcome`, E18 `showArchiveCategorySheet`) and a reduced E15 `lib/features/settings/presentation/settings_page.dart` opened from the dashboard gear (D-30). E11 « + Nouvelle » returns `NewCategoryRequested`; the router opens E17 through `lib/app/router/category_flows.dart`, since a feature never imports another feature's presentation. Category icon and colour come from `core/theme/category_visuals.dart`. Journey E: `test/app/journey_e_test.dart` (rows of E16 may be built off screen: scroll them in before tapping). Step 6 bis (`feature/import`, ADR-0020, D-31 to D-34, design `design/canvas/ImportGallery.dc.html`) is done: schema **version 2** (`import_batches`, `transactions.import_batch_id`, source `import`) with the first migration and `core/database/migration_guard.dart` (file copied before a migration, restored on failure, ADR-0014); every schema change needs `dart run drift_dev make-migrations` and a data test in `test/core/database/migrations/`. `lib/features/import/`: pure rules in `domain/` (column mapping, value parsing, category guess by best score, review lines, PDF statement parsing from positioned glyphs), readers in `data/` (CSV, a small .xlsx reader on `archive` + `xml`, `pdfrx` 2.4.8 text extraction), `ImportPage` + `ImportController` in `presentation/` (file picker behind `importFilePickerProvider`, PDF extractor behind `pdfGlyphExtractorProvider`, both replaced in tests). Import journey: `test/app/journey_import_test.dart`. Step 7 (`feature/budgets`, D-35 to D-38) is done: `lib/features/budgets/domain/budget_insights.dart` holds the pure rules (`budgetForExpense`: the monthly budget, else the weekly one, only for a realised expense of the current period; `BudgetImpact`, `summarizeBudgets`, `sortByConsumption`), `budgetUsageProvider(PeriodKind)` the live usage; `presentation/` has E12 `BudgetsPage` and E13 `NewBudgetPage` + `NewBudgetController` (returns a `NewBudgetOutcome`). The E09 impact preview, the E07 budget card and the save toast share `budgetForExpense`; full-screen forms now return a `PdgToastMessage` (text and tone). `PdgDigitsFormatter(decimalDigits: 2)` takes a comma for EUR/USD. Journey F: `test/app/journey_f_test.dart`. Step 8 (`feature/dashboard`) is done: `DashboardPage` (E05: period selector, balance card, skeleton, error card with retry) takes its feature cards as slots assembled by the router (`BudgetSummaryLine`, `BudgetAlertsCard` in `budgets/presentation/budget_overview.dart`; `SpendingSplitCard`, `RecentTransactionsCard` in `transactions/presentation/dashboard_cards.dart`), so no feature imports another's presentation; `lib/app/router/budget_flows.dart` opens E12 on a period through `budgetsTabPeriodProvider`. Pure rules: `spendingSplit` (top 4 + « Autres (n) »), `budgetAlerts`. Other currencies are signalled, never added (N-01 default). Journey: `test/app/journey_dashboard_test.dart`. « Effacer toutes les données » (`feature/data-reset`, D-39) is done: last row of settings, typed « EFFACER » confirmation, `DataReset` (`lib/core/database/data_reset.dart`) empties every table in one transaction, recreates the presets, clears the diagnostics log, and the app returns to the intro; any new table or stored data must be covered by `PandigoDatabase.eraseAllData` (journey `test/app/journey_erase_test.dart`). Step 9 (`feature/statistics`) is done: `lib/features/statistics/` (pure rules in `domain/statistics.dart`: `flowBars`, `categoryBreakdown`, `monthTrend`, `weekComparison`; E14 `StatisticsPage`), fed by `TransactionRepository.watchDailyTotals` (realised income and expenses per day and currency); main currency only, other currencies signalled; no ±N % badge without spending in the previous period (proposal). Journey G: `test/app/journey_g_test.dart`. Step 10 (`feature/settings-export`, D-41, D-42) is done: `lib/features/data_portability/` (pure CSV rows and diagnostic report in `domain/`, `encodeExportCsv` and `SystemFileSharer` (`share_plus`, temp `exports/` folder) and `PlatformAppInfoReader` (`package_info_plus`) in `data/`, `exportHistoryCsv` / `exportDiagnosticReport` in `presentation/export_actions.dart` returning a `PdgToastMessage`; `fileSharerProvider` and `appInfoReaderProvider` are replaced in tests), opened from E06 and E15 through `lib/app/router/export_flows.dart`; E15 has the Préférences section (budget alerts). The settings list is lazy: in widget tests, `scrollUntilVisible` before tapping a low row. Journey H: `test/app/journey_h_test.dart`. Step 11 (`feature/security`, D-43 to D-46) is done: `lib/features/security/` (pure rules in `domain/security.dart`: `PinAttempts` escalation, `AutoLockDelay`; `SecurityRepository` and `DeviceAuth` interfaces; `StoredSecurityRepository` keeps the PBKDF2 hash, length and attempts in `SecretStore` (`flutter_secure_storage`) and the delay and biometrics in `settings`; `LocalDeviceAuth` on `local_auth`), presentation E04 `LockScreen` (an overlay above the router in `PandigoApp`, with its own navigator), `lockControllerProvider` (cold start from the splash gate, auto-lock from `AppLifecycleHooks`, `external()` for system screens such as the share sheet), E19 `SecurityPage` with the E22/E23 sheets, E20 `PinFlowPage`, E21 `BiometricEnrollPage`. `DataReset` also erases the secrets. Tests use the in-memory keychain of `test/flutter_test_config.dart`; `pandigoOverrides(deviceAuth:, hasher:)` takes a fake device auth and a fast hasher. Android needs `FlutterFragmentActivity` and AppCompat window themes. Journeys I and J: `test/app/journey_i_j_test.dart`. Step 12 (`feature/backup-restore`, ADR-0013, D-47 to D-51) is done: in `lib/features/data_portability/`, `BackupRepository` (domain, `backupRepositoryProvider`), `BackupCodec` (Argon2id 64 MiB + AES-256-GCM container, header authenticated) and `DriftBackupRepository` (logical export of the tables, dry-run validation in a rolled-back transaction, replacement in one transaction, device settings kept) in `data/`, `BackupPage` and `RestorePage` (`backupFilePickerProvider`) in `presentation/`; opened from E15 and the intro (`lib/app/router/backup_flows.dart`). Any new table or saved setting must be added to `DriftBackupRepository.tables` / `savedSettings`. `core/platform/system_screen_guard.dart` wraps every system screen (share sheet, file picker, device auth) so that it does not trigger the auto-lock. `pandigoOverrides(backupCodec:)` takes a fast codec in tests. `lib/dev/kdf_bench_main.dart` is the E-2 benchmark. Journey: `test/app/journey_backup_test.dart`. Step 13 (`feature/voice-entry`, D-52 to D-57) is done: `lib/features/voice/` (pure, deterministic parser in `domain/voice_parser.dart` with keywords (D-54), digit and word amounts, spoken dates that are never taken for an amount (D-56); session state machine in `domain/voice_session.dart`; `DeviceSpeechRecognizer` in `data/` on `speech_to_text`, with the on-device French check through a native channel (`core/platform/platform_channel.dart`, `MainActivity.kt`, `AppDelegate.swift`); E10 `VoicePage` with the review screen in `presentation/`). « Dicter » (E08) and the E09 mic only appear when on-device French recognition is confirmed (D-52); a refused mic shows « Micro non autorisé » (D-53). Voice results prefill E09 through `transactions/domain/transaction_prefill.dart`. Journey C: `test/app/journey_c_test.dart`. A major voice improvement is planned for a later 1.x (D-57, N-15). Step 14 (`feature/payment-detection`, D-58 to D-61) is done: `lib/features/payment_detection/` (pure rules in `domain/payment_notification.dart`: fixed list of supported packages (D-58, kept identical to `PaymentNotificationListener.kt`), outgoing CFA payments only, received money and coffre/épargne/tirelire transfers ignored (D-60); `isPossibleDuplicate` (D-59); `PaymentDetectionSync` drains the Android queue at start and on resume; `DriftPaymentDetectionRepository` (suggestion id is a UUID v5 of the notification key, enabled flag is a device setting, not backed up) and `AndroidNotificationSource` on the `pandigo/payment_detection` channel in `data/`; E24 `PaymentDetectionPage` and the dashboard `PaymentSuggestionCards` slot in `presentation/`). The Kotlin `NotificationListenerService` keeps notification text in private prefs only until the next drain. « Vérifier et ajouter » opens E09 through `TransactionPrefill.suggestionId` (source `notification`, notification time); E24 is offered after first-use setup on Android (D-61). `pandigoOverrides(notifications:)` takes a fake source; journey: `test/app/journey_detection_test.dart`. `feature/budget-lifecycle` (D-62 to D-64) is done: tapping an E12 card opens `showBudgetActionsSheet` (`budgets/presentation/budget_actions.dart`: edit the limit in E13 with `NewBudgetPage(editing:)` on `/budget/edit`, suspend/resume, delete with confirmation and a 5-second « Annuler » toast); suspended budgets are listed under « Suspendus »; a new limit and a resume count the whole current period (D-63); the trash page has a « Budgets » section and « Vider » also calls `BudgetRepository.emptyTrash`. `showPdgSheet` pushes on the root navigator, so sheets cover the tab bar. Journey: `test/app/journey_budget_lifecycle_test.dart`. `feature/planned-operations` (D-65) is done: E06 shows an « À venir » line (`plannedProvider`, `watchPlanned`) when future-dated transactions exist, opening `PlannedPage` on `/planned` (day groups in ascending order through the shared `HistoryDayGroup`; rows open E07). Journey: `test/app/journey_planned_test.dart`. `feature/portrait-only` (D-66): portrait only (Android manifest, iOS Info.plist with `UIRequiresFullScreen`, `SystemChrome` in `bootstrap()`). `feature/notifications` (D-67) is done: `lib/features/notifications/` (pure rules in `domain/notifications.dart`: `plannedNotices`, `budgetCrossings`, `NoticeIds`; `DriftNotificationsRepository` keeps device-only settings and sent budget thresholds in `settings`; `SystemLocalNotifier` on `flutter_local_notifications` 22 (23 needs compileSdk 37) with inexact Android scheduling; `NotificationCoordinator` in `presentation/` started by `AppLifecycleHooks`, refreshed on resume; `NotificationsPage` on `/settings/notifications`). The Android detection service posts the « Paiement détecté » notice itself, with a Kotlin copy of the Dart filter (keep them in sync). `pandigoOverrides(notifier:)` takes a fake; widget tests that need the coordinator start it by hand. Journey: `test/app/journey_notifications_test.dart`. Release 1.0.0 is on `main` (tag `v1.0.0`, remote `origin` on GitHub; push only with the user's approval). Release signing: `android/key.properties` (ignored by Git, never commit it) points to the keystore kept outside the repository (`~/.pandigo/keys/pandigo-release.jks`, alias `pandigo`); without that file, `flutter build apk --release` falls back to the debug key. Two Android APKs (D-68): `flutter build apk --release` is the complete one (Play Store, with payment detection); `tool/build_site_apk.sh` builds the website one (`-P pandigoSite=true` merges `android/app/src/site/AndroidManifest.xml`, which removes the notification listener that Play Protect blocks outside the Play Store, and `--dart-define=PANDIGO_DETECTION=false` hides detection like on iOS) into `build/site/`. `bugfix/user-feedback-1.0.3`: `PdgStatusBarScrim` (in `pandigo_theme.dart`; every `GoRoute` builder and the shell wrap their page in `_screen()` in `app_router.dart`, `PdgSheetPage` adds it in its transition: a new route must do the same, `test/app/status_bar_test.dart`) keeps scrolled content out of the status bar; opening the app cancels the « Paiement détecté » notice (`MainActivity.onResume`); notifications use `res/drawable/ic_notification.xml` (glyph without the adaptive-icon margin); the E10 examples screen shows twice, then « Dicter » listens at once (D-69, `voice_intro_views` setting); the voice parser skips quantities (« 12 voitures à 5000 » → 5 000) and matches plural keywords (D-71); `lib/features/app_update/` (D-70): opt-in, Android-only update check (offered once after first-use setup, after E24, by `showUpdateOfferSheet` in `_enterHome`; `GitHubReleaseSource` reads the latest GitHub release tag once a day at most, `UpdateNoticeCard` on E05, toggle in E15; « Télécharger » opens the website https://pandigo-web.vercel.app/ through `PandigoPlatform.openUrl`); `pandigoOverrides(releases:, installedVersion:)` takes fakes in tests (journey: `test/app/journey_update_test.dart`).

## Commands

```sh
flutter pub get                          # dependencies; also generates lib/core/l10n/generated/
tool/check.sh                            # pub get, gen-l10n, format check, analyze, all tests: run before every commit and merge
dart format lib test                     # format
flutter analyze                          # static analysis (design/ is excluded)
flutter test                             # all tests
flutter test test/theme/theme_test.dart  # a single file
flutter test --name "thème sombre"       # tests whose name matches
dart run build_runner build              # regenerate lib/core/database/pandigo_database.g.dart from schema.drift (tracked)
dart run drift_dev make-migrations       # after a schema change: snapshot in drift_schemas/ and migration test helpers
dart run tool/generate_tokens.dart       # regenerate lib/core/theme/pandigo_tokens.dart from design/design-tokens.json
dart run tool/extract_icons.dart         # regenerate assets/icons/ and lib/core/theme/pandigo_icons.dart from design/canvas/
tool/generate_app_icons.sh               # regenerate iOS app icon and launch image PNGs (needs rsvg-convert)
flutter build apk --debug                # Android build
flutter build ios --debug --no-codesign  # iOS build without signing
flutter run -d <device>                  # run on a device (flutter devices)
flutter run -t lib/dev/catalog_main.dart # component catalog (dev only, never shipped, D-12)
```

Code layout follows `docs/ARCHITECTURE.md` §3: `lib/app/` (bootstrap, `PandigoApp`), `lib/core/` (theme, l10n, later database, money, time…), `lib/features/<feature>/{domain,data,presentation}`. `test/` mirrors `lib/`. `test/architecture/` enforces the dependency rules of `ARCHITECTURE.md` §2 on imports (domain is pure Dart, `core/` never imports a feature, a feature only imports another feature's domain); a new rule goes into `test/architecture/import_rules.dart`.

- Strings live in `lib/core/l10n/app_fr.arb` (French only); the generated `AppLocalizations` is not tracked.
- `lib/core/theme/pandigo_tokens.dart` is **generated** from `design/design-tokens.json` by `dart run tool/generate_tokens.dart` (never edit it by hand; `test/theme/tokens_generation_test.dart` fails when it is stale). `lib/core/theme/pandigo_theme.dart` is hand-written (ThemeData, page transition, `context.pdg` / `context.pdgText`).
- Fonts are bundled in `assets/fonts/` (provenance in `assets/fonts/README.md`); no Material icon font (`uses-material-design: false`).
- Components: `Pdg*` widgets live in `lib/core/widgets/` (barrel `pdg_widgets.dart`). Values come from `Prototype.dc.html`; no Material widget is visible (a test enforces it; only a transparent `Material` behind `TextField` is allowed). Press feedback is opacity (`PdgState.pressedOpacity`), disabled is `PdgState.disabledOpacity`; every interactive element has a semantics label and a 44 dp target. Components take ready-made values (formatted amounts, labels) and emit events; business rules stay out. Budget states come in as `PdgBudgetStatus` (computed by the budgets domain, never in widgets). Charts are `CustomPainter`s; `test/core/widgets/c5_budget_charts_test.dart` holds reference images rendered with the real fonts (macOS only; regenerate with `flutter test --update-goldens <file>` after an intended visual change). Each one is shown in the catalog `lib/dev/catalog_main.dart` (hard-coded demo strings allowed there only; `lib/dev/` is never imported by the app, a test enforces it).
- Icons: 23 category icons and 36 UI icons extracted from the canvas into `assets/icons/{category,ui}/` (never edit them by hand; a test fails when they drift from `design/canvas/`). Display them with `PdgIcon(PdgUiIcon.search)` or `PdgIcon.category(PdgCategoryIcon.food)` (`lib/core/widgets/pdg_icon.dart`): size, theme colour, stroke width (the prototype uses 2, 2.2 or 2.4 depending on the place) and an optional `semanticLabel`. A new icon drawing in the prototype must be named in `tool/icons/icon_extractor.dart`.
- App icon and native launch screen come from `design/assets/brand/`: Android uses vector drawables (`res/drawable/ic_launcher_*.xml`, `splash_logo.xml`, adaptive and themed icon, no bitmaps since minSdk 26); iOS uses PNGs generated by `tool/generate_app_icons.sh` (single 1024 app icon, `LaunchImage`). The native launch screen is always dark `#0A0A0F` with the 112 dp logo (D-11). On Android 13+, a launch from `adb`/`monkey` shows a plain splash without icon; only a tap on the launcher icon shows the logo.
- Platform settings live in `android/app/build.gradle.kts` (`minSdk = 26`, `com.pandigo.app`), `android/app/src/main/AndroidManifest.xml` and `res/xml/data_extraction_rules.xml` (system backup exclusion), `ios/Runner.xcodeproj` (iOS 15, `com.pandigo.app`) and `ios/Runner/AppDelegate.swift` (Application Support and Documents excluded from iCloud backup at launch). iOS uses Swift Package Manager, so there is no Podfile.

Fixed platform decisions (`docs/DECISIONS_LOG.md`): application id **`com.pandigo.app`** (Android `applicationId` and `namespace`, iOS Bundle Identifier); minimum **iOS 15** and **Android 8.0 (API 26)**; Pandigo data is **excluded from system backups** (Android `allowBackup` and data extraction rules, iOS iCloud exclusion of sensitive data), Pandigo's own encrypted backup being the reference. Flutter 3.44.x or later (3.44.6 installed).

All specification documents are written in French, and every user-facing string in the app is French. Exact labels are quoted in the spec between « » and should be reused verbatim.

## Documents and their precedence

| File | Role |
|---|---|
| `docs/PANDIGO_CAHIER_DES_CHARGES_CONSOLIDE_v1.1.md` | **Authoritative.** Everything before the heading « Spécification initiale v1.0 » is the v1.1 decision addendum (revised on 15 Nov 2026 for the deletion policy); the rest is a verbatim copy of the v1.0 spec. |
| `docs/DECISIONS_LOG.md` | Product Owner decisions made after v1.1 (D-01…), and the decisions ADRs cite from the missing v1.2 document, with their ambiguities. |
| `docs/ADR/` | 18 accepted architecture decision records. An accepted ADR is never edited; a change needs a new ADR. |
| `docs/ARCHITECTURE.md`, `DATA_MODEL.md`, `TECH_STACK.md`, `IMPLEMENTATION_PLAN.md` | Accepted architecture, SQLite schema v1, packages, implementation steps 0–15. |
| `docs/OPEN_PRODUCT_DECISIONS.md` | Open questions (N-xx, Q-xx) and known inconsistencies between artefacts (I-xx). |
| `docs/HANDOFF.md` | Design handoff: component sheet (§5, §15.4), routes; older than the spec, partly stale, a set of proposals. |
| `design/PANDIGO_SPECIFICATION.md` | The v1.0 spec on its own (identical to the copy embedded in the cahier des charges). Screen-by-screen audit of the prototype. |
| `design/canvas/` | Sources of the Claude Design canvas (17 `*.dc.html` boards + `canvas.json`), copied from https://claude.ai/code/artifact/74a1c999-fd1a-42a4-a83e-957e0bcbbc7a. **`design/canvas/Prototype.dc.html` is the source of truth for behaviour and exact visual values**; `CatIcon.dc.html` holds the 23 category icon paths. If the canvas changes online, copy its sources again. |
| `design/Pandigo.html`, `design/Pandigo.pdf` | Bundled and static exports of the canvas (14 MB, 11 MB). Kept locally, **not tracked** (ignored since `feature/repository-setup`; still present in commit `721597a`). |
| `design/design-tokens.json` | Source of truth for design tokens, aligned with the prototype on 16 Nov 2026; generates `lib/core/theme/pandigo_tokens.dart`. |
| `design/assets/brand/*.svg` | Logo mark and glyph. |

Precedence rules:

1. The decisions register and the v1.1 addendum override v1.0 (for v1.1: Q-01, Q-02, Q-03, Q-04, Q-05, Q-08, Q-09 and Q-10). The v1.0 text still shows those as open (`[À DÉCIDER]`) and says things like "no deletion screen exists"; that is stale. Accepted ADRs are the technical translation of these decisions.
2. Within v1.0, the interactive prototype beats the static V1 boards and the handoff (see Annexe A for the known discrepancies). For a visual value: `Prototype.dc.html`, then `design-tokens.json`, then the spec, then the handoff (ADR-0016).
3. Anything still open (addendum §5, spec §11) or marked "à préciser" **must not be decided silently**. Ask the product owner, or flag the choice explicitly as a proposal.

### Reading the status tags

The spec labels every statement. Treat them differently:

- `[CONFIRMÉ]` / `[VALIDÉ]`: requirement. Implement as written.
- `[DÉMO]`: prototype artefact (date frozen at 14 Nov 2026, hard-coded sample data and history, simulated voice/biometrics/CSV export/Android detection, the "Démo du prototype" settings section). Never reproduce.
- `[PROPOSÉ]`: unvalidated suggestion from the handoff (packages such as `drift`/`sqflite`, `speech_to_text`, `local_auth`, `share_plus`; SQL schema; PBKDF2 PIN hash; CSV format; timings). Usable, but present it as a technical choice, not a requirement.
- `[INFÉRÉ]`: need deduced from the design, never stated.
- `[À DÉCIDER]` (Q-xx): open question.

When proposing architecture, keep confirmed requirements visibly separate from proposed technical choices (addendum §6).

### Where to look in the spec

Section numbers refer to `design/PANDIGO_SPECIFICATION.md`: §2 screen inventory (E01–E24, C01–C02) with exact copy; §3 functional rules; §4 voice entry state machine and parsing rules with a test corpus (§4.5); §5 categories and budgets; §6 navigation map and user journeys; §7 data needs, the 16 confirmed business rules (§7.8) and display formats (§7.9); §8 design system and the 35-component inventory (§8.6); §10 technical requirements T1–T15; §11 open questions; §12.7 suggested (unapproved) implementation order; Annexe A discrepancies between artefacts.

## Product rules that shape the architecture

- **Offline and local only.** SQLite is the V1 store. No account, no network dependency, no sync or remote auth in V1. Keep business logic separated from persistence so that sync can be added later (the handoff suggests UUIDs, `updated_at`, soft deletes).
- **Amounts are integers** in minor units with a currency code on every row (ADR-0007), strictly positive on input, 9 digits at most; the sign comes from the transaction type. XOF has no decimals; decimal entry for EUR/USD is open (N-02). A transaction's type must match its category's type.
- **Budgets are soft limits.** Expense categories only, at most one per (category, period), weekly (Monday–Sunday) or monthly. Warn at 80 %, over at 100 %; an entry is never blocked. Budgets can be edited, suspended and deleted (v1.1).
- **Categories are never deleted**, only archived; an archived category stays attached to its past transactions. Type is immutable, names are 1–24 characters and unique per type on the normalised name (archived included). 9 expense and 5 income categories are predefined; custom ones pick from 22 icons and an 11-colour palette.
- **Balance** = current opening balance + realised income − realised expenses, across all dates, per currency (ADR-0008, ADR-0009). The optional opening balance (v1.1) is a distinct "ouverture de solde" operation, stored in its own append-only table, and must be excluded from income indicators and statistics.
- **Nothing is saved without explicit confirmation** from voice entry or Android payment detection. Deletion (validated 15 Nov 2026): manual with confirmation, **logical**, restorable for **30 days**, then **purged permanently**; an active transaction is never deleted automatically (ADR-0006).
- **Voice entry is an input method, not an assistant.** Speech recognition (audio → text) and the transaction parser (text → structured data) must be separate contracts. Recognition is on-device first; no cloud provider ships in V1, only an extension point for a later consented one (ADR-0011); manual entry always remains available. The parser is deterministic, never invents an amount, and asks for clarification when the amount is missing.
- **PIN and biometrics are optional and never imposed**; biometrics requires a PIN. The PIN locks the UI only and the app must never imply that it encrypts the data. Forgotten-PIN recovery goes through device authentication (v1.1).
- **Dates**: any past or future date can be chosen (v1.1). A future-dated transaction is a planned operation, derived from the date, excluded from balance, budgets and statistics until its day (ADR-0008). Its screen is open (N-05).
- **Currency**: XOF by default and changeable later (v1.1). Each transaction keeps its original currency, nothing is converted and amounts of different currencies are never added (ADR-0007). Multi-currency display and the currency list are open (N-01, N-03). The prototype hard-codes "FCFA" everywhere.
- **Backup**: V1 includes a versioned, encrypted full-backup file plus restore, distinct from the CSV export (v1.1). Use an established cryptographic scheme; restore replaces the local data after confirmation, never merges (ADR-0013).
- **Android only**: optional payment detection via notification access, producing suggestions to confirm. It must not be presented as a bank integration, and no third-party logos are used.
- Several of these rules (ADR-0007, 0008, 0009, 0011, 0013, 0015) come from a v1.2 decision document that is **not in the repository**. They stand through the accepted ADRs; `docs/DECISIONS_LOG.md` §2 lists the ambiguities. Do not reconstruct that document.

## UI and theming

- One visual identity on both platforms: **no default Material or Cupertino look**. `MaterialApp` is only a container for navigation and localisation; ripple and splash are neutralised in the theme, page transitions are identical on iOS and Android, and visible widgets are custom `Pdg*` components. The only permitted platform differences are biometric labels, the Android detection feature, system dialogs and the tab bar geometry on iOS (lower and larger, D-29) and the screen side margin on iOS (16 instead of 20, D-40: read it with `context.pdgGutter`, never `PdgSpace.screenGutter` directly).
- Components read colours through `context.pdg` (`PdgColors`) and text styles through `context.pdgText` (`PdgTextStyles`), both generated `ThemeExtension`s re-exported by `pandigo_theme.dart`. Text: named styles (`titleLarge`, `amountXL`, `body`…) for recurring roles, or `pdgText.text(PdgTextSize.s13, weight: …)` / `pdgText.display(PdgDisplaySize.s26, …)` for the 22 prototype sizes (D-09; a size outside the prototype does not exist). Category colours: `pdg.category(PdgCategoryColor.orange)` from the 11-colour palette; the database stores the key. Spacing, radii, sizes, motion and budget display thresholds are constants in `pandigo_tokens.dart` (`PdgSpace`, `PdgRadius`, `PdgSize`, `PdgMotion`, `PdgBudgetRules`).
- To change a token: edit `design-tokens.json`, run `dart run tool/generate_tokens.dart`, commit both. The JSON follows `Prototype.dc.html`.
- Fonts are Space Grotesk (display, amounts; 500, 600, 700) and Inter (text; 400, 500, 600), declared in `pubspec.yaml` under the family names `SpaceGrotesk` and `Inter`.
- Dark is the primary theme; Light and System are also supported and switch live.
- Display formats: thousands separator U+202F, typographic minus U+2212 for expenses, "+" for income, no decimals, smaller grey "FCFA" suffix. Income is green; expenses use the normal text colour, deliberately not red.
- Accessibility is a design requirement: touch targets of at least 44 dp, contrast of at least 4.5:1, `Semantics` labels, and status never conveyed by colour alone (budget states pair colour with text and hatching).
- French only in V1, but localisation-ready: no hard-coded strings.


## Git Workflow — Mandatory Git Flow

Git Flow is mandatory throughout the Pandigo project.

### Branch strategy

Use the following branch structure:

- `main`: production-ready and stable code only.
- `develop`: integration branch for approved development work.
- `feature/<name>`: new features and functionality, documentation and architecture changes.
- `bugfix/<name>`: ordinary fixes, from `develop` back into `develop` (ADR-0018).
- `release/<version>`: release preparation, stabilization and final testing.
- `hotfix/<name>`: urgent fixes for production issues.

### Rules

1. Never develop features directly on `main` or `develop`.
2. All new features must start from `develop` using a `feature/` branch.
3. Feature branches must be merged into `develop` only after implementation, testing and review.
4. Release branches must originate from `develop` and be merged into both `main` and `develop` when the release is complete.
5. Hotfix branches must originate from `main` and be merged into both `main` and `develop`.
6. Never commit directly to `main`.
7. Never force-push or rewrite shared branch history without explicit authorization.
8. Never merge untested code.
9. Use meaningful, consistent commit messages following Conventional Commits.
10. Merge without fast-forward (`--no-ff`) to keep branch history; tag releases `vX.Y.Z` on `main`. With no remote, review means validation by the Product Owner.

### Commit message convention

Use:

- `feat:` for new features.
- `fix:` for bug fixes.
- `refactor:` for structural improvements without behavior changes.
- `test:` for tests.
- `docs:` for documentation.
- `style:` for formatting and visual-only code changes.
- `chore:` for tooling and maintenance.

Examples:

- `feat(transactions): add manual transaction creation`
- `fix(budget): correct monthly spending calculation`
- `refactor(database): isolate transaction persistence`
- `test(voice): add transaction parsing tests`
- `docs(architecture): document repository boundaries`

### Agent responsibilities

Before every Git operation:

- Check the current branch.
- Check the working tree.
- Inspect relevant changes.
- Never overwrite or discard user modifications.
- Never commit unrelated files.
- Never merge without checking the target branch and test results.

Before creating a branch, explain its purpose and the source branch.

Do not automatically push to a remote repository.

### Initial repository setup

Done on 15 Nov 2026: initial commit on `main` (the only direct commit allowed there), then `develop`. `.gitignore` and `.gitattributes` follow ADR-0018. If `develop` is ever missing, recreate it from `main` after reviewing the repository state.

Do not assume that the repository is empty or that no commits exist. Inspect its current state first.

Git Flow compliance is mandatory for all future implementation work.