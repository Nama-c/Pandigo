# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository state

Pandigo is a personal-finance mobile app (French UI, XOF/FCFA by default, West Africa focus) to be built as a single **Flutter/Dart** codebase for iOS and Android. **No application code exists yet**: there is no `pubspec.yaml`, no `lib/`, no tests, and the directory is not a git repository. The repo currently holds only the design handoff and the requirements. There are therefore no build, lint or test commands until the Flutter project is scaffolded; add them here when it is.

All specification documents are written in French, and every user-facing string in the app is French. Exact labels are quoted in the spec between « » and should be reused verbatim.

## Documents and their precedence

| File | Role |
|---|---|
| `docs/PANDIGO_CAHIER_DES_CHARGES_CONSOLIDE_v1.1.md` | **Authoritative.** Lines 1–170 are the v1.1 decision addendum; the rest is a verbatim copy of the v1.0 spec. |
| `design/PANDIGO_SPECIFICATION.md` | The v1.0 spec on its own (identical to the copy embedded in the cahier des charges). Screen-by-screen audit of the prototype. |
| `design/Pandigo.html` | Bundled interactive prototype (14 MB, single file). Source of truth for *behaviour*. Do not read it whole; open it in a browser instead. |
| `design/Pandigo.pdf` | Static export of the design canvas (11 MB). |
| `design/design-tokens.json` | Source of truth for design tokens. |
| `design/pandigo_tokens.dart`, `design/pandigo_theme.dart` | Dart tokens and theme generated from the JSON, destined for `lib/core/theme/`. |
| `design/assets/brand/*.svg` | Logo mark and glyph. |

Precedence rules:

1. The v1.1 addendum overrides v1.0 for Q-01, Q-02, Q-03, Q-04, Q-05, Q-08, Q-09 and Q-10. The v1.0 text still shows those as open (`[À DÉCIDER]`) and says things like "no deletion screen exists"; that is stale.
2. Within v1.0, the interactive prototype beats the static V1 boards and the handoff (see Annexe A for the known discrepancies).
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
- **Amounts are integers** with no decimals, strictly positive on input, 9 digits at most; the sign comes from the transaction type. A transaction's type must match its category's type.
- **Budgets are soft limits.** Expense categories only, at most one per (category, period), weekly (Monday–Sunday) or monthly. Warn at 80 %, over at 100 %; an entry is never blocked. Budgets can be edited, suspended and deleted (v1.1).
- **Categories are never deleted**, only archived; an archived category stays attached to its past transactions. Type is immutable, names are 1–24 characters and unique per type on the normalised name (archived included). 9 expense and 5 income categories are predefined; custom ones pick from 22 icons and an 11-colour palette.
- **Balance** = opening balance + all income − all expenses, across all dates. The optional opening balance (v1.1) is a distinct "ouverture de solde" operation and must be excluded from income indicators and statistics.
- **Nothing is saved without explicit confirmation** from voice entry or Android payment detection. No automatic deletion of history, ever; manual deletion of a transaction is allowed with confirmation (v1.1).
- **Voice entry is an input method, not an assistant.** Speech recognition (audio → text) and the transaction parser (text → structured data) must be separate contracts. Recognition is on-device first; cloud only after explicit consent; manual entry always remains available. The parser is deterministic, never invents an amount, and asks for clarification when the amount is missing.
- **PIN and biometrics are optional and never imposed**; biometrics requires a PIN. The PIN locks the UI only and the app must never imply that it encrypts the data. Forgotten-PIN recovery goes through device authentication (v1.1).
- **Dates**: any past or future date can be chosen (v1.1). How future transactions count in budgets and statistics is still open.
- **Currency**: XOF by default and changeable later (v1.1), but no conversion engine exists and the rule for historical amounts is only a recommendation awaiting confirmation. The prototype hard-codes "FCFA" everywhere.
- **Backup**: V1 includes a versioned, encrypted full-backup file plus restore, distinct from the CSV export (v1.1). Use an established cryptographic scheme; replace-versus-merge behaviour on restore is still open.
- **Android only**: optional payment detection via notification access, producing suggestions to confirm. It must not be presented as a bank integration, and no third-party logos are used.

## UI and theming

- One visual identity on both platforms: **no default Material or Cupertino look**. `MaterialApp` is only a container for navigation and localisation; ripple and splash are neutralised in the theme, page transitions are identical on iOS and Android, and visible widgets are custom `Pdg*` components. The only permitted platform differences are biometric labels, the Android detection feature and system dialogs.
- Components read colours through `context.pdg` (`PdgColors`) and text styles through `context.pdgText` (`PdgTextStyles`), both `ThemeExtension`s defined in `pandigo_theme.dart`. Spacing, radii, sizes, motion and budget thresholds are constants in `pandigo_tokens.dart` (`PdgSpace`, `PdgRadius`, `PdgSize`, `PdgMotion`, `PdgBudgetRules`).
- `design-tokens.json` is the source of truth; the Dart token file must not be edited by hand without updating the JSON.
- **Known gap**: `pandigo_theme.dart` still maps one fixed colour to each of 9 `PdgCategoryKey` values. It predates the 14 predefined categories and the 11-colour palette for custom categories, and has to be aligned before the category work (spec §8.8, Annexe A6).
- Fonts are Space Grotesk (display, amounts) and Inter (text), to be declared in `pubspec.yaml` under the family names `SpaceGrotesk` and `Inter`.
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
- `feature/<name>`: new features and functionality.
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

If `develop` does not exist, create it from the initial `main` branch after the initial repository state has been reviewed.

Do not assume that the repository is empty or that no commits exist. Inspect its current state first.

Git Flow compliance is mandatory for all future implementation work.