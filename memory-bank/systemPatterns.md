# System Patterns

## Architecture Overview

### App Structure
```mermaid
flowchart TD
    UI[UI Layer] --> BL[Business Logic]
    BL --> DL[Data Layer]
    BL --> CV[Computer Vision]
    
    subgraph UI Layer
        Screens --> Components
        Components --> Widgets
    end
    
    subgraph Business Logic
        Models --> Controllers
        Controllers --> Services
    end
    
    subgraph Data Layer
        LocalStorage --> SQLite
        FileSystem --> Images
    end
    
    subgraph Computer Vision
        Camera --> ImageProcessing
        ImageProcessing --> OCR
        OCR --> DateExtraction
    end
```

## Design Patterns

### 1. Screen State Management
- StatefulWidget for complex screens
- State initialization in initState
- Proper disposal in dispose method
- Controlled text input with TextEditingController

### 2. Camera Handling Pattern
```dart
// Initialize
checkPermissions()
initializeCamera()
configureCamera()

// Process
captureImage()
processImage()
extractDate()
```

### 3. Date Recognition Pattern
1. Image Processing
   - Grayscale conversion
   - Background analysis
   - Threshold adjustment
   - Black & white conversion

2. Text Recognition and Cleanup
   ```dart
   // Text Cleanup Process
   String cleanedText = recognizedText.text
       .replaceAll(RegExp(r'[^0-9a-zA-Z.\-/:\s]'), '')  // Keep only relevant chars
       .replaceAll(RegExp(r'\s+'), ' ')                  // Normalize spaces
       .trim();
   ```

3. Date Block Extraction
   ```dart
   // Primary pattern to find date blocks
   final dateBlockPattern = RegExp(
     r'(?<!\d)(?:(?:\d{1,2})[.\-/])?(?:\d{1,2})[.\-/](?:\d{2,4})(?!\d)'
   );
   
   // Find all potential date blocks
   final dateBlocks = dateBlockPattern.allMatches(text).toList();
   ```

4. Date Pattern Matching
   ```dart
   // Pattern for dates with day
   final matchWithDay = RegExp(
     r'(?<!\d)(?<day>\d{1,2})[.\-/](?<month>\d{1,2})[.\-/](?<year>\d{2,4})(?!\d)'
   );
   
   // Pattern for month-year only
   final matchWithoutDay = RegExp(
     r'(?<!\d)(?<month>\d{1,2})[.\-/](?<year>\d{2,4})(?!\d)'
   );
   ```

5. Date Validation and Normalization
   ```dart
   // Year normalization for 2-digit years
   int _normalizeYear(String yearStr) {
     final y = int.parse(yearStr);
     return y < 100 ? (y >= 30 ? 1900 + y : 2000 + y) : y;
   }
   
   // Date validation
   - Month range: 1-12
   - Day range: 1-31
   - Year range: 2 years past to 15 years future
   - Default day: 1 for month-year formats
   ```

6. Supported Formats
   ```dart
   // Month-Year Formats
   MM.YYYY     // e.g., "11.2025"
   MM-YYYY     // e.g., "11-2025"
   MM/YYYY     // e.g., "11/2025"
   
   // Full Date Formats
   DD.MM.YYYY  // e.g., "06.11.2025"
   DD-MM-YYYY  // e.g., "06-11-2025"
   DD/MM/YYYY  // e.g., "06/11/2025"
   
   // Two-Digit Year Formats
   MM.YY       // e.g., "11.25"
   DD.MM.YY    // e.g., "06.11.25"
   ```

7. Processing Flow
   ```mermaid
   flowchart TD
       Text[Raw OCR Text] --> Clean[Text Cleanup]
       Clean --> Extract[Extract Date Blocks]
       Extract --> Match[Match Patterns]
       Match --> Validate[Validate & Normalize]
       Validate --> Return[Return Valid Date]
   ```

### 4. Error Handling Pattern
- User-friendly error messages
- Fallback mechanisms
- Debug logging
- Permission handling
- Debug image storage

## Component Relationships

### 1. Item Details Screen
```mermaid
flowchart LR
    IDS[ItemDetailsScreen] --> CP[CameraPreview]
    IDS --> DP[DatePicker]
    IDS --> IS[ImageSelector]
    
    CP --> DR[DateRecognition]
    DP --> DV[DateValidation]
    IS --> IM[ImageManagement]
```

### 2. Date Capture Flow
```mermaid
flowchart TD
    Camera --> Preview
    Preview --> Capture
    Capture --> Process[Image Processing]
    Process --> OCR[OCR]
    OCR --> Clean[Text Cleanup]
    Clean --> Match[Pattern Match]
    Match --> Validate
    Validate --> Format[Locale Format]
    Format --> Return
```

## Code Organization

### 1. Directory Structure
```
lib/
├── screens/
│   └── item_details_screen.dart
├── models/
│   ├── items_model.dart
│   └── units_model.dart
├── utils/
│   └── file_utils.dart
├── theme/
│   └── theme.dart
└── l10n/
    └── localizations.dart
```

### 2. File Naming Conventions
- Screens: `*_screen.dart`
- Models: `*_model.dart`
- Utils: `*_utils.dart`
- Components: `*_component.dart`

## Future Patterns (Planned)

### 1. AI Integration Pattern
```mermaid
flowchart LR
    App --> API[API Client]
    API --> ML[ML Service]
    ML --> Model[ML Model]
    Model --> Response[Response]
    Response --> App
```

### 2. Enhanced Recognition Pattern
- Pre-processing pipeline
- Multiple model approach
- Confidence scoring
- Result validation 

## Date Handling
- Date parsing and formatting follows locale-specific patterns
- German locale (de): dd.MM.yyyy format
- Other locales: yyyy.MM.dd format
- Date validation includes range checks (2 years past to 15 years future)
- Date extraction from images uses multiple processing modes
- Date display is consistent across the application

## Data Refresh Patterns
- Item details screen fetches latest data on initialization
- Updates are propagated through callback mechanisms
- State management uses setState for UI updates
- Error handling includes user feedback through snackbars

## Image Processing
- Multiple processing modes for date recognition
- Standard processing for normal cases
- Minimal processing for low contrast
- Aggressive processing for difficult cases
- Image cropping based on frame coordinates

## Error Handling
- Graceful degradation for date parsing errors
- User feedback through snackbars
- Logging for debugging purposes
- Fallback mechanisms for failed operations

## State Management
- Local state for UI components
- Database state for persistent data
- Callback patterns for updates
- Loading states for async operations 

## Database Architecture
1. Data Separation
   - System data (is_system = 1): Predefined, immutable data
   - User data (is_system = 0): User-generated, modifiable data
   - Clear separation maintained through is_system flag

2. Export/Import Pattern
   - Export: Only user-generated data (is_system = 0)
   - Import: Only affects user data, preserves system data
   - Duplicate checking: Performed only on user data
   - Transaction-based operations for data integrity

3. Data Transfer
4. New Entities (DB v4)
   - `loc_specs` (uuid, loc_id, path_text, note, audit/sync)
   - `loc_spec_values` (uuid, loc_spec_id, loc_attr_id, value, audit/sync)
   - Relationships (conceptual):
     - items.loc_spec_id → loc_specs.uuid (single detailed placement per item)
     - loc_specs.loc_id → locations.uuid
     - loc_spec_values.loc_spec_id → loc_specs.uuid
     - loc_spec_values.loc_attr_id → loc_attributes.uuid
   - Note: We do not enforce FKs in SQLite; relations are maintained by app logic.

## Product Tiering Pattern (Free vs Plus)
- Single codebase; features gated at runtime via a Plus flag (licensing/purchase TBD).
- UI gating:
  - Free: hide or show teaser for Plus-only actions
  - Plus: enable detailed location (loc_specs UI)
- Data model shared across tiers; Free users may carry non-Plus data but cannot edit Plus-only features.
- Testing: ensure both modes are covered by navigation and permissions checks.
   - SQL dump generation for database content
   - Separate handling of image files
   - Comprehensive logging for operations
   - Error handling with user feedback

## Component Relationships
1. Database Services
   - DatabaseHelper: Core database operations
   - Export/Import handling
   - Transaction management
   - Data integrity checks

2. Data Models
   - System data models
   - User data models
   - Shared interfaces for common operations

## Design Patterns in Use
1. Singleton Pattern
   - DatabaseHelper as singleton
   - Ensures single database connection
   - Manages database state

2. Repository Pattern
   - Data access abstraction
   - Separation of concerns
   - Consistent data operations

3. Transaction Pattern
   - Atomic operations
   - Data consistency
   - Rollback capability

## Security Patterns
1. Data Protection
   - System data immutability
   - User data isolation
   - Secure data transfer

2. Error Handling
   - Comprehensive logging
   - User feedback
   - Recovery mechanisms 

## Name Conversion Pattern
- All item names follow a consistent conversion pattern:
  - Uses `NameConverter.convertToItemName` for standardization
  - Handles special characters (umlauts, accents) consistently
  - Removes spaces and special characters
  - Capitalizes words after spaces
  - Appends "Item" suffix
  - Translation names are prefixed with "trn_"

## Database Export Pattern
- Export logic focuses solely on `is_system` flag:
  - Only exports items where `is_system = 0`
  - Ignores image path type (system or user)
  - Maintains data integrity during export
  - Preserves all user data regardless of image source

## CloudKit Sync Patterns (Updated)

### Record Zone & Subscription
- Custom zone: `UserData` in the private database.
- Ensure/recreate zone on startup; handle `zoneNotFound` / `userDeletedZone`.
- Zone subscription (`UserDataSubscription`) created; iOS AppDelegate forwards notifications to Flutter which triggers a debounced pull.

### Push/Pull Order and Tokens
- Sync sequence: Pull → optional Bootstrap → Push.
- On token errors or purged zone, clear token and retry pulling from scratch.
- Pull processes changes with last‑write‑wins using `updated_at`.

### System Seed Handling
- System seeds (`is_system=1`) for `translations`, `loc_categories`, `locations`, `items` are inserted locally as `sync_status='synced'`; fresh installs do not auto‑push seeds.
- Bootstrap pushes seeds only from a device that already has user data; a persisted `needsBootstrap` flag ensures retry later.
- First‑pull reconciliation: on first pull (no token), any local system seed not present on server is marked deleted locally to reflect server truth.

### Conflict Remediation
- Type conflict (“invalid attempt to update record from type …”):
  - Detect at batch partial failure.
  - Delete conflicting record ID in CloudKit.
  - Retry saving the intended record immediately.
- Duplicate UUIDs across record types are forbidden; all system item and translation UUIDs are now unique and `items.trn_id` points to the translation UUID.

### Deletions
- Local deletes: set `deleted_at`, `updated_at`, `sync_status='pending'`; pushed via `ck_deleteOps`.
- Remote deletes: pull applies logical delete (sets `deleted_at`) by scanning all sync tables, since CloudKit deletions don’t include type.

### Ordering & Priorities
- `translations` are synced first to ensure `trn_id` resolution for items/categories.

### Remote‑wins for Untouched Seeds
- During pull, remote values overwrite local “untouched” system seeds (identified by `is_system=1`, `sync_status='synced'`, and `created_at==updated_at`) to avoid seed timestamps winning incorrectly.

## Cross‑Platform Sync Adapter Pattern (iOS CloudKit / Android Drive)

### Shared MethodChannel API
- Flutter talks to a single channel name on both platforms: `com.example.storewise/cloudkit`.
- Platform implementations provide the same method surface:
  - `ck_init`, `ck_status`
  - `ck_fetchDeltas` (pull)
  - `ck_pushOps` (upserts)
  - `ck_deleteOps` (deletes)
  - `ck_subscribe` (iOS creates a CloudKit subscription; Android is a no-op)

### Android: Google Drive `appDataFolder` Sync (Current)
- Storage model:
  - Hidden Drive folder: `appDataFolder` (not visible in the user’s Drive UI).
  - One JSON file per table: `records_<table>.json`.
  - Metadata file: `sync_metadata.json` with a `lastToken` timestamp.
- Pull model:
  - `ck_fetchDeltas` lists `records_*.json`, compares each file’s `modifiedTime` against the token timestamp, and returns **the full record set** for any table file that should sync (token-based + small time window buffer).
  - The returned payload is normalized to the same “SQLite-like” value contract used by iOS (strings/ints/doubles/null; booleans encoded as 0/1).
  - There are **no push notifications** from Drive; sync must be triggered from the Flutter side (manual refresh / periodic / app lifecycle).
- Delete model (current behavior):
  - `ck_deleteOps` removes records from the table JSON file.
  - The `deletions` list in pull responses is currently empty; this means Android sync behaves more like “table snapshots” than true per-record deltas.
  - If we need robust deletion propagation, we should prefer **soft delete tombstones** (keep records with `deleted_at`) or emit explicit deletions from `ck_fetchDeltas`.

## Item Management Pattern
- Item creation and updates follow consistent rules:
  - Name conversion applied during both creation and updates
  - Translation names always prefixed with "trn_"
  - Base names follow standardized format
  - Changes trigger proper notifications for UI updates

## Data Integrity Patterns
- System vs User Data Separation:
  - Clear distinction between system and user data
  - System data protected from modifications
  - User data can be safely transferred
  - Export/import operations maintain data integrity

## State Management Pattern
- ChangeNotifier implementation:
  - ItemsModel extends ChangeNotifier
  - Proper notification after data changes
  - Consistent state updates across operations
  - UI updates triggered by model changes 

## Language Handling

### Device Language Detection
When working with device language in Flutter, always use:
```dart
Localizations.localeOf(context).languageCode
```

DO NOT use:
```dart
Intl.getCurrentLocale()  // Incorrect
```

This pattern is particularly important when:
1. Creating new translations
2. Setting the original language for translations
3. Determining the user's preferred language
4. Formatting dates or numbers based on locale

### Translation Creation Pattern
When creating translations that need to preserve the original language:

1. Always accept BuildContext in the method signature:
```dart
Future<void> createTranslation(BuildContext context, ...) async {
  final userLanguage = Localizations.localeOf(context).languageCode;
  // Use userLanguage as the original language
}
```

2. Pass the context from the UI layer:
```dart
await translationModel.createTranslation(context, ...);
```

3. Store the original language in the database:
```dart
await db.insert('translations', {
  ...
  'original': userLanguage,
  ...
});
```

This ensures that:
- The correct device language is always used
- Translations maintain their original language context
- The system can properly handle language-specific formatting 

## App Orientation

### Portrait-Only Mode
The app is designed to work exclusively in portrait mode. This is enforced at multiple levels:

1. Flutter Level
```dart
// In main.dart
await SystemChrome.setPreferredOrientations([
  DeviceOrientation.portraitUp,
  DeviceOrientation.portraitDown,
]);
```

2. Android Level
```xml
<!-- In AndroidManifest.xml -->
<activity
    android:screenOrientation="portrait"
    ...>
```

3. iOS Level
```xml
<!-- In Info.plist -->
<key>UISupportedInterfaceOrientations</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
</array>
```

### Design Considerations
- All layouts are designed for portrait orientation
- UI components are optimized for vertical space
- No landscape-specific layouts are implemented
- Consistent user experience across devices

### Implementation Pattern
When enforcing orientation restrictions:
1. Set Flutter preferences in `main.dart`
2. Configure Android manifest
3. Update iOS Info.plist
4. Design all layouts for portrait mode

This ensures:
- Consistent user experience
- Proper layout rendering
- Platform-specific compliance
- Simplified UI development 

## Image Handling Patterns

### Category Image Pattern
- Two types of images in the system:
  1. Asset Images
     - Path starts with 'assets/'
     - Built into the app
     - Never transferred during export/import
     - Used as default images for system categories
  2. Custom Images
     - Path is a filename (e.g., '1000000043.jpg')
     - Stored in app's data directory
     - Always transferred during export/import
     - Can be used by both system and user categories

### Image Transfer Decision Pattern
```mermaid
flowchart TD
    A[Image Path Check] -->|starts with 'assets/'| B[Skip Transfer]
    A -->|doesn't start with 'assets/'| C[Transfer Image]
    C --> D[Upload to Server]
    D --> E[Include in Transfer Package]
```

### Image Storage Pattern
- Asset images: Stored in app bundle
- Custom images: Stored in app's data directory
- Image paths in database always reflect the correct location
- System categories can use either type of image