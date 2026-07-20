# Developer Handoff Guide

## Overview
- Android camera-based expiration date capture is complete (Camera2 + ML Kit OCR).
- Flutter communicates with native via MethodChannel; overlay instruction text is passed from localization.
- Date parsing supports many formats including 2-digit years with century rules.

## Setup
- From `storewise/`: run `flutter pub get` then `flutter run`.
- Database version is 3. On upgrade from version < 3, new translation keys are inserted by `TranslationsModel.initializeSystemData`.
- If translations appear as keys after upgrading, clear app data or bump DB version and rerun.

## Key Files
- Android native
  - `android/app/src/main/kotlin/com/example/storewise/CameraController.kt`
  - `android/app/src/main/kotlin/com/example/storewise/CameraOverlayView.kt`
  - `android/app/src/main/kotlin/com/example/storewise/CameraView.kt`
  - `android/app/src/main/kotlin/com/example/storewise/MainActivity.kt`
- Android native (current package: `com.myses.storewiseapp`)
  - `android/app/src/main/kotlin/com/myses/storewiseapp/MainActivity.kt` (camera + Google Drive MethodChannel wiring)
  - `android/app/src/main/kotlin/com/myses/storewiseapp/GoogleDriveService.kt` (Drive `appDataFolder` sync engine)
  - `android/app/src/main/kotlin/com/myses/storewiseapp/CameraController.kt` (Camera2 capture/crop)
  - `android/app/src/main/kotlin/com/myses/storewiseapp/CameraView.kt`
  - `android/app/src/main/kotlin/com/myses/storewiseapp/CameraOverlayView.kt`
  - `android/app/src/main/kotlin/com/myses/storewiseapp/FocusFrameView.kt`
- Flutter
  - `lib/screens/item_details_screen.dart` (OCR flow, dialogs, date parsing)
  - `lib/services/camera_controller.dart` (platform channel wrapper)
  - `lib/services/sync_engine.dart` (shared sync orchestrator: iOS CloudKit / Android Drive)
  - `lib/models/translations_model.dart` (new keys)
  - `lib/database/database_helper.dart` (version=3, onUpgrade)
  - `lib/l10n/localizations.dart`
  - DB v4 additions: `lib/database/db_loc_specs.dart`, `lib/database/db_loc_spec_values.dart`
  - Models: `lib/models/loc_specs_model.dart`, `lib/models/loc_spec_values_model.dart`

## Architecture Notes
- Overlay rectangle from `CameraOverlayView` defines capture area; `CameraController` crops the captured bitmap to that rect and adjusts for portrait orientation.
- Debug image saving is disabled on Android by design; keep it disabled for production.
- `CameraView` removes preview/overlay views from any existing parent before attaching to avoid "already has a parent" errors.
- Disposal in `CameraController` cleans up camera resources to avoid reuse conflicts.
 - DB v4 adds detailed location entities:
   - `loc_specs` holds a detailed placement per location with optional `path_text` and `note`.
   - `loc_spec_values` stores attribute/value pairs linked to a spec.
   - App-level relations only; no SQLite FKs enforced.

## Date Parsing and UI
- Supported formats include: `DD.MM.YY`, `DD.MM.YYYY`, `MM/DD/YY`, `MM/DD/YYYY`, `YY/MM/DD`, `MM-YYYY`, `YYYY-MM`, and others.
- 2-digit year rules: `00-49` -> `2000-2049`; `50-99` -> `1950-1999`.
- Incomplete dates (e.g., `MM.YY` or `MM/YYYY`) default day to `1`.
- `CupertinoDatePicker` bounds: minimum `1900-01-01`, maximum `now + 50 years`. Invalid OCR dates fall back to a safe default.
- After capture, user sees a verification dialog; if OCR failed or is wrong, manual wheel picker appears.

## Localization
- New keys: `trn_captureExpirationDate`, `trn_verifyExpirationDate`, `trn_enterExpirationDate`, `trn_detected`, `trn_pleaseVerifyAdjustDate`, `trn_cancel`, `trn_confirm`, `trn_save`, `trn_placeExpirationDateHere`, `trn_expirationDateSaved`.
- These are inserted by database upgrade to version 3. Fallback strings removed from `localizations.dart`.

## Known Issues
- Slight preview vs capture crop misalignment (fine-tuning pending).

## Product Tiers
- Free vs Plus (Pro): Same codebase; Plus unlocks detailed location specs UI. Gate at runtime (licensing/config TBD).

## Next Steps
- Fine-tune crop alignment.
- Implement iOS native camera and OCR with feature parity.
- Add unit tests for date parsing (especially 2-digit years and locale variants).
- Validate translation migration on upgrades from version 2.
- Decide on Android Drive deletion strategy (tombstones via `deleted_at` vs explicit deletions list) if full parity with CloudKit is required.

## How to Test
- From `ItemDetailsScreen`, open date capture; verify overlay text localization.
- Test dates: `23.04.25`, `30.01.2026`, `05/2027`, `12-2026`.
- Verify positive case (OCR match), correction case (wrong OCR), no match (manual entry), and save; confirm item is updated.

## Android Drive Sync Debugging (Quick)
- Use `SyncEngine().listDriveFiles()` (Android only) to verify Drive `appDataFolder` contains `records_*.json` and that `modifiedTime` updates after pushes.
- If sync seems stuck, clear the stored token (`DBSyncMeta.serverChangeToken`) to force a full pull (equivalent to first sync).

## Translations (DB-backed i18n)
- Table: `translations` with columns: `uuid` (PRIMARY KEY), `name` (key), `ui` (0/1), `en`, `de`, `fr`, `it`, `es`, `original` (source locale), `is_system` (0/1), audit/sync fields.
- Inserts must use REAL UUID v4 values for `uuid` (no placeholders). During development, add new inserts only.

### Where to add inserts
- Use `TranslationsModel.initializeSystemData(Database db)` to register new system/UI strings.
- After adding inserts, bump `DatabaseHelper` DB version and in `_onUpgrade` add a new block calling `TranslationsModel().initializeSystemData(db)` for that version, or add targeted insert calls.

### Insert API
- Preferred: `TranslationsModel().insertTranslation(uuid, name, isUi, en, de, fr, it, es, original, isSystem, db)`.
- This wraps `DBTranslations.insertTranslation(...)` and auto-adds sync fields.
- Set `original` to `'de'` for our current source-of-truth language.

Example (inside `initializeSystemData`):
```dart
await insertTranslation(
  'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx', // real v4 UUID
  'trn_someNewKey',
  true, // is UI string
  'Some text',
  'Irgendein Text',
  'Du texte',
  'Un testo',
  'Algún texto',
  'de',
  true, // is_system
  db,
);
```

### Using translations in Flutter
- Resolve strings via `AppLocalizations.of(context).translate('trn_key')`.
- All UI should avoid hardcoded strings; no fallback literals exist. Missing keys will display as the key name, so ensure inserts are present.

### Conventions
- `name` is the canonical key (e.g., `trn_captureExpirationDate`).
- `ui = 1` for UI text, `ui = 0` for data/domain labels.
- Keep `original = 'de'` for new keys unless we change source language.
- Mark shipped/default keys with `is_system = 1`.

### Migration tips (dev flow)
- Add inserts → bump DB version → add `_onUpgrade` guard (e.g., `if (oldVersion < 4) { await TranslationsModel().initializeSystemData(db); }`).
- On device, if keys seem missing after a dev upgrade, clear app data or increment version again to force initialization.

### Generating UUIDs
- Use real v4 UUIDs (e.g., `uuidgen` on macOS, or an online UUID v4 generator). Do not reuse or pattern-derive IDs.
