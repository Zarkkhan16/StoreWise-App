# Technical Context

## Technologies Used
- Flutter SDK ^3.7.0
- Dart SDK ^3.7.0
- SQLite (via sqflite package)
- Image processing (image_picker, image_cropper)
- ML Kit for text recognition and barcode scanning
- go_router for navigation and deep linking
- HTTP for API communication
- Path provider for file system access
- Permission handler for device permissions
- CloudKit (iOS private database, custom zone)
- Google Drive (Android sync via Drive API + Google Sign‑In; uses hidden `appDataFolder`)
- Local notifications (`flutter_local_notifications`, `timezone`)
- Shared preferences (coach marks state)
- Gallery integration via `gal`

## Development Setup
- Flutter development environment
- Android Studio / VS Code
- Android SDK
- iOS development tools (for iOS development)
- SQLite database for local storage
- API endpoints for data transfer

## Technical Constraints
- SQLite database size limitations
- Image storage and processing capabilities
- Device storage limitations
- Network connectivity requirements for data transfer
- Platform-specific deep linking implementations
- Router configuration for navigation

## Dependencies
- flutter_localizations: ^0.0.0
- intl: ^0.19.0
- sqflite: ^2.4.2
- path_provider: ^2.1.5
- uuid: ^4.5.1
- image_picker: ^1.1.2
- google_mlkit_text_recognition: ^0.15.0
- google_mlkit_barcode_scanning: ^0.14.1
- camera: ^0.11.1
- permission_handler: ^11.4.0
- http: ^1.2.0
- go_router: ^13.2.0
- flutter_local_notifications: ^17.x
- timezone: ^0.9.x
- shared_preferences: ^2.2.3
- gal: ^2.3.0

## Architecture Components
- Database Helper (SQLite operations)
- Deep Link Handler (URL scheme handling)
- Router Configuration (Navigation and deep linking)
- Image Processing Service
- API Client (Data transfer)
- Localization System
- Theme Management
- State Management

## Security Considerations
- API key management
- Data encryption during transfer
- Secure storage of user data
- Permission handling
- Deep link validation
- Input sanitization

## Technology Stack

### Frontend (Mobile App)
- **Framework**: Flutter
- **Language**: Dart
- **Target Platforms**: Android (primary), iOS (supported)

### Core Dependencies
- `camera`: Camera access and control
- `google_mlkit_text_recognition`: OCR text recognition
- `image`: Image processing and manipulation
- `intl`: Internationalization and date formatting
- `permission_handler`: Device permission management
- `path_provider`: File system access
- `dropdown_button2`: Enhanced dropdown UI component

### Planned AI Backend
- **Language**: Python
- **Framework**: FastAPI (planned)
- **ML Libraries**: TensorFlow/PyTorch (to be decided)
- **Deployment**: Separate service with REST API

## Development Environment
- **IDE**: Cursor
- **Version Control**: Git
- **Debug Mode**: Enabled with visual indicator
- **Debug Images**: Stored in DCIM/StoreWise/ (Android; disabled by default)

## Key Technical Components

### Camera System
```dart
CameraController(
  rearCamera,
  ResolutionPreset.high,
  enableAudio: false,
  imageFormatGroup: ImageFormatGroup.jpeg,
)
```
- High-resolution capture
- Rear camera priority
- JPEG format for compatibility
- Focus and exposure locking
- Portrait orientation lock

### Image Processing Pipeline
1. Image Capture & Cropping
   - Frame-guided capture
   - Normalized coordinate calculation
   - Precise region cropping

2. Image Analysis
   - Grayscale conversion
   - Background detection (light/dark)
   - Dot matrix detection
   - Pixel distribution analysis

3. Image Enhancement
   - Dynamic threshold adjustment
   - Black & white conversion
   - Text/background separation
   - Debug image storage

### Date Recognition Pipeline
1. Image Processing
   ```dart
   enum ProcessingMode {
     minimal,    // Basic threshold (0.65)
     standard,   // Default threshold (0.7)
     aggressive  // Enhanced contrast (0.6)
   }
   ```
   - Multiple processing attempts
   - Grayscale conversion
   - Dynamic thresholding
   - Debug image storage

2. Text Recognition
   - Google ML Kit OCR
   - Latin script optimization
   - Direct pattern matching
   - No pre-processing needed

3. Pattern Matching
   ```dart
   // Core Date Patterns
   (\d{1,2})[\.\-\/](\d{1,2})[\.\-\/](\d{4})  // DD.MM.YYYY
   (\d{1,2})[\.\-\/](\d{1,2})[\.\-\/](\d{2})  // DD.MM.YY
   (\d{1,2})[\.\-\/](\d{4})                    // MM.YYYY
   (\d{4})[\.\-\/](\d{1,2})                    // YYYY.MM
   ```

4. Date Processing
   - Direct pattern search in text
   - Support for all separators
   - Two-digit year handling
   - Range validation
   - Locale formatting

### Storage Structure
- DCIM/StoreWise/ for debug images
  - original_{timestamp}.jpg
  - marked_{timestamp}.jpg
  - debug_bw_{timestamp}.jpg
  - debug_dilated_{timestamp}.jpg
- App directory for processed images
- SQLite for item data (DB v4)
  - New tables:
    - `loc_specs` (detailed location specs per location)
    - `loc_spec_values` (attribute-value pairs per spec)
  - App-level relations (no FK constraints) as documented in systemPatterns.md

## CloudKit Integration (iOS)
- Container: `iCloud.com.myses.storewiseapp2`
- Custom zone: `UserData`
- Swift service: `CloudKitService` (singleton), exposed via Flutter MethodChannel `com.example.storewise/cloudkit`.
- Methods: `ck_init`, `ck_pushOps`, `ck_fetchDeltas`, `ck_deleteOps`, `ck_subscribe`, `ck_status`
- Pull uses `CKFetchRecordZoneChangesOperation`; tokens persisted as base64.
- Push batches via `CKModifyRecordsOperation`, with remediation for type conflicts (delete conflicting record ID, retry).
- Zone subscription sends silent pushes; AppDelegate forwards to Flutter which triggers debounced sync.

## Google Drive Integration (Android)
- Android sync implementation lives in Kotlin and is exposed to Flutter via the **same MethodChannel name** as iOS: `com.example.storewise/cloudkit`.
- Google Sign‑In is initialized in `android/app/src/main/kotlin/com/myses/storewiseapp/MainActivity.kt` using `DriveScopes.DRIVE` (broad scope; could potentially be narrowed to `DriveScopes.DRIVE_APPDATA`).
- Drive persistence model:
  - Records are stored as JSON arrays in the hidden Drive folder `appDataFolder`.
  - One file per table: `records_<table>.json` (e.g. `records_items.json`).
  - A `sync_metadata.json` stores `lastToken` (currently a timestamp string).
- Pull model:
  - `ck_fetchDeltas` lists all `records_*.json` and, based on modified time vs token (plus a small time window), returns the full record set for any changed files.
  - No push notifications; Android currently relies on manual/periodic sync triggers from Flutter.
- Delete model:
  - `ck_deleteOps` currently removes records from the table JSON file (no deletion tombstones are emitted via `deletions`).

### Android Drive Troubleshooting

#### Quick health checks
- **Check service status**: `SyncEngine.initialize()` calls `ck_init` and then `ck_status`. If `ck_status != 'available'`, Drive is not ready.
- **List appDataFolder files (debug)**: call `SyncEngine().listDriveFiles()` (invokes `ck_listFiles`) to verify which `records_*.json` exist, their `modifiedTime`, and size.
- **Verify tokens**: Drive token is `sync_metadata.json:lastToken` (timestamp string). Flutter stores the cross-platform token in SQLite via `DBSyncMeta.serverChangeToken`.

#### Common failure modes (and what to do)
- **Play Services missing / broken**
  - Symptom: `ck_init` fails with errors like “Please ensure Google Play Services is installed”.
  - Fix: install/enable Google Play Services; test on a Play-enabled device/emulator.
- **Sign-in flow stuck**
  - Symptom: `SIGN_IN_TIMEOUT` (30s) from Android.
  - Fix: retry `ck_init`; ensure an account exists on the device; confirm the system account picker is not blocked.
- **Consent required (Drive scope)**
  - Symptom: `UserRecoverableAuthIOException` handled in Android; consent dialog should appear.
  - Fix: accept consent; if you denied once, retry `ck_init` to re-trigger consent.
- **User denied consent**
  - Symptom: `AUTH_DENIED`.
  - Fix: rerun `ck_init`; if Android no longer shows the dialog, revoke the app’s Drive access in Google Account settings and retry.
- **Scope too broad / policy concerns**
  - Current implementation requests `DriveScopes.DRIVE` (full Drive access). For production, prefer `DriveScopes.DRIVE_APPDATA` to limit access to `appDataFolder` only.

#### “Sync seems stuck” playbook
- **Force a full pull**: clear the stored token in SQLite (`DBSyncMeta.serverChangeToken`) so the next `ck_fetchDeltas` runs with `sinceToken=null` (Drive treats this as first sync and reads all table files).
- **Verify data actually changes on Drive**: after a push, run `ck_listFiles` and confirm `modifiedTime` advanced for the expected `records_<table>.json`.
- **Deletions not showing up**: Drive pull currently returns an empty `deletions` list. If you need deletions to propagate reliably, prefer soft delete tombstones (`deleted_at`) or extend the Drive adapter to emit deletions.

#### Where to look when debugging
- **Android logs**: tag `GoogleDriveService` (Kotlin) and `MainActivity` (sign-in + channel).
- **Files**: `records_<table>.json` and `sync_metadata.json` in Drive `appDataFolder`.

## Android Build Notes
- Core library desugaring enabled for `flutter_local_notifications`.
- Kotlin toolchain should be ≥ 2.1.0 to avoid deprecation warnings.
 - Google Drive dependencies are configured in `android/app/build.gradle.kts` (Play Services Auth + Google Drive API client).

## Technical Constraints

### 1. Android Storage Permissions
- Android 13+: photos permission
- Android 12-: storage permission
- Fallback paths for storage access

### 2. Camera Preview Scaling
- Handles different screen aspects
- Maintains frame alignment
- Dynamic scale calculation
- Portrait orientation lock

### 3. Date Format Handling
- Locale-specific formatting (DE/EN)
- Multiple separators (., -, /)
- Two-digit year conversion
- Valid date ranges:
  - Past: 2 years
  - Future: 15 years
- Month validation (1-12)
- Day validation (1-31)

## Future Technical Considerations

### 1. Recognition Enhancement
- Dot matrix optimization
- Low contrast handling
- Processing speed
- Pattern matching refinement

### 2. Performance Optimization
- Image processing speed
- OCR accuracy
- Memory management
- Storage optimization

### 3. Security
### 4. Product Tiering (Free vs Plus)
- Same codebase, runtime gating for Plus features.
- Detailed location specs (loc_specs UI) is Plus-only.
- Implementation options: local flag, purchase state, or remote config (TBD).
- API authentication
- Data encryption
- Secure storage
- Permission management

## Date Handling Implementation
- Uses `intl` package for date formatting
- Locale-aware date parsing and display
- Multiple date format support (dd.MM.yyyy, yyyy.MM.dd)
- Date validation with range checks
- Error handling for invalid dates
- Logging for debugging date operations

## Image Processing
- Uses `image` package for image manipulation
- Multiple processing modes for date recognition
- OCR integration for text extraction
- Image cropping and preprocessing
- Debug image handling (when enabled)

## Database Operations
- SQLite for local storage
- CRUD operations for items
- Transaction support
- Error handling and logging
- Data validation before storage
- System/user data separation (is_system flag)
- Export/import functionality for user data
- Duplicate checking during imports
- Comprehensive logging for database operations

## Data Management
- Clear separation between system and user data
- System data protection during imports
- User data transfer between instances
- Transaction-based operations
- Data integrity verification
- Export limited to user-generated data
- Import focused on user data preservation

## UI Components
- Material Design components
- Custom styled buttons and inputs
- Responsive layouts
- Loading states and indicators
- Error feedback through snackbars

## Dependencies
- flutter: UI framework
- intl: Date formatting
- image: Image processing
- google_mlkit_text_recognition: OCR
- path_provider: File system access
- permission_handler: Permission management
- camera: Camera access
- dropdown_button2: Custom dropdowns

## Camera Implementation

### Current Approach
Native camera via platform channels is implemented on both platforms.

### Implementation Details
1. **Android Implementation**:
   - Kotlin `PlatformView` camera implementation under `android/app/src/main/kotlin/com/myses/storewiseapp/`
   - Camera control currently uses the Android **Camera2 API** (`CameraController.kt`)
   - Overlay UI is drawn by `CameraOverlayView.kt` / `FocusFrameView.kt`
   - Flutter ↔ Android bridge channel: `com.example.storewise/camera` (see `MainActivity.kt`)

2. **Key Components**:
   - `CameraView`: Handles camera preview and image analysis
   - `FocusFrameView`: Draws the focus frame overlay for date scanning
   - Platform channel: Enables communication between Flutter and native code

3. **Dependencies**:
   - CameraX version: 1.3.1
   - Required permissions: CAMERA

### Benefits of Native Implementation
1. More stable and reliable
2. Better control over camera behavior
3. No dependency on third-party packages
4. Easier to maintain and debug
5. Better performance

### Next Steps
1. Implement image capture and date recognition
2. Create Flutter side of platform channel
3. Implement iOS native camera solution
4. Test and optimize performance

## Date Handling Implementation
- Uses `intl` package for date formatting
- Locale-aware date parsing and display
- Multiple date format support (dd.MM.yyyy, yyyy.MM.dd)
- Date validation with range checks
- Error handling for invalid dates
- Logging for debugging date operations

## Image Processing
- Uses `image` package for image manipulation
- Multiple processing modes for date recognition
- OCR integration for text extraction
- Image cropping and preprocessing
- Debug image handling (when enabled)

## Database Operations
- SQLite for local storage
- CRUD operations for items
- Transaction support
- Error handling and logging
- Data validation before storage
- System/user data separation (is_system flag)
- Export/import functionality for user data
- Duplicate checking during imports
- Comprehensive logging for database operations

## Data Management
- Clear separation between system and user data
- System data protection during imports
- User data transfer between instances
- Transaction-based operations
- Data integrity verification
- Export limited to user-generated data
- Import focused on user data preservation

## UI Components
- Material Design components
- Custom styled buttons and inputs
- Responsive layouts
- Loading states and indicators
- Error feedback through snackbars

## Dependencies
- flutter: UI framework
- intl: Date formatting
- image: Image processing
- google_mlkit_text_recognition: OCR
- path_provider: File system access
- permission_handler: Permission management
- camera: Camera access
- dropdown_button2: Custom dropdowns 