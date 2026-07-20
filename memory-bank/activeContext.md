# Active Context

## Latest Update (CloudKit sync, notifications, UX overlays)
- CloudKit sync stabilized:
  - Pull → optional Bootstrap → Push order.
  - System seeds (`translations`, `loc_categories`, `locations`, `items`) are inserted locally as `sync_status='synced'` (no auto-push).
  - Bootstrap only from a device that already has user data; persisted `needsBootstrap` flag retried later.
  - First-pull reconciliation: local system seeds missing on server are marked deleted locally.
  - Type-conflict remediation on push: delete conflicting record ID and retry save.
  - Fixed duplicate UUID clashes between `Items` and `Translations` (unique `uuid` per record type; aligned `trn_id`).
  - Zone ensure/recreate and token reset logic hardened; zone subscription triggers debounced pull in app.
- Android sync added:
  - Google Drive `appDataFolder` implementation behind the same MethodChannel API (`com.example.storewise/cloudkit`) for cross-platform compatibility.
  - No push notifications (Drive): sync relies on app/manual triggers; pull is file-based (per-table JSON snapshots keyed by file modified time token).
- UX:
  - Replaced SnackBars with a custom top‑center overlay (animated, max 50% width, themed).
  - Coach Marks with spotlight, animated finger/swipe, one‑time per user with pending mechanism.
- Functionality:
  - Local notifications for expiration dates at 3/2/1/0 days (one‑time), Android 13+ permission supported.
  - Unit pluralization on item buttons; images saved to device gallery via `gal`.

## Current Focus
- **COMPLETED**: Camera-based expiration date capture feature
- **COMPLETED**: Native Android camera implementation with OCR
- **COMPLETED**: Multi-language translation system integration
- **COMPLETED**: Advanced date parsing for various formats
- **COMPLETED**: Database v4 with `loc_specs` and `loc_spec_values` tables (detailed location, Pro-only)
- Ready for next feature development

## Recent Changes

### Camera-Based Expiration Date Capture (COMPLETED)
- **Native Android Camera Implementation**:
  - Built custom `CameraController.kt` using Camera2 API
  - Implemented `CameraView.kt` with `PlatformView` integration
  - Created `CameraOverlayView.kt` with rectangular focus frame for expiration dates
  - Set up `MethodChannel` communication between Flutter and native Android

- **Advanced OCR Integration**:
  - Integrated Google ML Kit Text Recognition
  - Implemented precise image cropping to overlay rectangle
  - Added automatic image rotation correction for portrait mode
  - Optimized crop coordinates for accurate text extraction

- **Intelligent Date Parsing**:
  - Built comprehensive date pattern recognition system
  - Supports multiple formats: DD.MM.YY, MM/dd/yy, yy/MM/dd, MM-YYYY, etc.
  - Intelligent 2-digit year conversion (00-49 → 20xx, 50-99 → 19xx)
  - Handles incomplete dates (MM.YY format common on expiration dates)
  - Validates parsed dates and provides fallbacks for invalid dates

- **User Experience Enhancements**:
  - Automatic camera initialization with permission handling
  - Real-time camera preview with visual overlay
  - Date verification dialog with wheel picker (CupertinoDatePicker)
  - Manual date entry fallback when OCR fails
  - Proper navigation flow back to item details

- **Translation System Integration**:
  - Added 10+ new translation keys for date picker dialogs
  - Implemented dynamic overlay text translation from Flutter to native Android
  - Updated database to version 3 with new translations
  - Full multi-language support (EN, DE, FR, IT, ES)

- **Previous Database & Image Work**:
  - Consolidated database services into `DatabaseHelper`
  - Improved image handling with consistent path management
  - Enhanced export/import process with UTF-8 encoding
  - Switched from Flutter camera packages to native implementation

## Active Decisions
- Product tiers introduced: Free and Plus (Pro). Detailed location specification is a Plus feature; same codebase with runtime gating.
- Database operations centralized in `DatabaseHelper`:
  - All database operations now use single service
  - Improved logging and error handling
  - Consistent image path management
- Image storage follows consistent pattern:
  - System images use 'assets/' prefix
  - User images stored as filenames only
  - Full paths managed by `ImageService`
- Export/import process improvements:
  - SQL dump creation with proper encoding
  - Image file transfer with correct path resolution
  - Status tracking for transfer completion
- Image handling is now based on the image path pattern rather than the category's system status
- This allows for more flexibility in customization while maintaining proper transfer functionality
- Using platform channels for camera implementation
- Implementing native camera views for better control
- Using Camera2 for Android implementation
- Creating custom focus frame for date scanning

 - Debug image storage disabled on Android (can be re-enabled for iOS testing)

## Next Steps
- Fine-tune crop alignment between preview and captured image
- Prepare and implement iOS native camera/OCR (parity with Android)
- Add automated tests for date parsing (2-digit years, locale variants)
- Validate translations initialization on DB upgrade to version 3
- Profile OCR performance on low-end devices; optimize if needed
- Add UI flows for detailed location (Plus) and gate in Free tier

## Current Considerations
- Need to ensure consistent image path handling across all operations
- Should monitor storage usage for user images
- May need to implement image cleanup for unused images
- Consider adding image optimization for transfer
- UTF-8 encoding needs to be properly handled in all database operations
- Image capture and date recognition implementation
- Flutter side platform channel implementation
- iOS native camera implementation
- Performance optimization
- Error handling and user feedback

## Recent Decisions

1. Database Service Consolidation
   - Centralized all database operations in `DatabaseHelper`
   - Improved logging and error handling
   - Maintained consistent image path management
   - Removed redundant service

2. Image Storage
   - Store only filenames in database
   - Use `ImageService` for path management
   - Maintain 'assets/' prefix for system images
   - Dedicated 'images' subdirectory for user images

3. Export/Import Process
   - Use `ImageService` for path resolution
   - Track transfer status
   - Handle UTF-8 encoding properly
   - Ensure complete data import

## Next Actions

### Immediate
1. Fix UTF-8 Encoding
   - Review all database operations
   - Ensure proper encoding in SQL dumps
   - Test with special characters
   - Verify import/export

2. Monitor image handling
   - Track storage usage
   - Verify path resolution
   - Check transfer success
   - Monitor performance

3. Optimize Process
   - Review image compression
   - Consider cleanup routines
   - Evaluate storage patterns
   - Check memory usage

### Short Term
1. User Experience
   - Improve transfer feedback
   - Add progress indicators
   - Enhance error messages
   - Optimize image loading

2. Technical Improvements
   - Implement image cleanup
   - Add compression options
   - Optimize storage usage
   - Enhance error handling

## Notes
- Keep monitoring image handling performance
- Track storage usage patterns
- Verify import/export success rates
- Consider optimization opportunities
- Focus on UTF-8 encoding issues

## Current Focus: Date Recognition Enhancement

### Active Development
We are currently focused on improving the date recognition system, particularly:
1. Optimizing image processing for different date formats and presentations
2. Enhancing OCR accuracy for both standard and dot matrix dates
3. Managing debug image generation and storage
4. Implementing performance monitoring
5. Investigating OCR failures on visually clear images

### Recent Changes
1. Image Processing Pipeline
   - Implemented three-stage processing approach:
     * Standard Processing (Primary)
     * Minimal Processing (Low Contrast)
     * Aggressive Processing (Fallback)
   - Added support for both dark-on-light and light-on-dark text
   - Enhanced debug image generation for troubleshooting
   - Improved black/white conversion for clearer text

2. Date Format Support
   - German format (DD.MM.YYYY)
   - English format (YYYY.MM.DD)
   - Partial dates (YYYY-MM, MM-YYYY)
   - Improved validation and standardization

### Active Decisions
1. Processing Order
   - Standard processing first for optimal performance
   - Minimal processing for low contrast cases
   - Aggressive processing as last resort
   - Investigation needed for OCR failures on clear images

2. Debug Strategy
   - Generate debug images for each processing stage
   - Timestamp-based naming for tracking
   - Need to implement cleanup mechanism
   - Additional logging for OCR results needed

3. Performance Considerations
   - Memory usage optimization needed
   - Processing time monitoring required
   - Success rate tracking to be implemented

### Next Actions
1. Technical
   - Implement debug image cleanup
   - Add performance metrics collection
   - Optimize memory usage
   - Enhance OCR failure logging

2. Documentation
   - Update debug image interpretation guide
   - Document performance metrics
   - Create troubleshooting guide

3. Testing
   - Develop unit tests for date patterns
   - Create test suite for image processing
   - Implement performance benchmarks

### Open Questions
1. What is the optimal threshold for each processing stage?
2. How can we improve OCR accuracy for dot matrix dates?
3. What is the best strategy for debug image management?
4. Should we implement automatic processing mode selection?
5. Why does OCR sometimes fail on visually clear images?
6. Would adding image borders or size adjustments improve OCR accuracy?

### Dependencies
- Image processing library
- OCR system
- Debug image storage
- Performance monitoring tools

### Constraints
- Memory usage during processing
- Storage space for debug images
- Processing time requirements
- Accuracy requirements

## Recent Changes

### Date Recognition Improvements
1. Simplified Date Extraction
   - Now directly searching for date patterns in original text
   - Removed unnecessary text pre-processing
   - Better handling of surrounding text (e.g., "A2571 31.01.25 85T")
   - Improved pattern matching for all date formats

2. Image Processing Optimization
   - Maintained original thresholds (0.65, 0.7, 0.6) for better results
   - Standard processing first, then minimal, then aggressive
   - Better handling of dot matrix and low contrast dates
   - Debug images for each processing stage

3. Pattern Recognition Updates
   - Support for all common separators (., -, /)
   - Improved handling of two-digit years
   - Better validation of day/month ranges
   - Cleaner pattern matching logic

## Active Decisions

### 1. Date Recognition Strategy
- Direct pattern matching in original text
- Multiple processing attempts with different thresholds
- Validation before accepting matches
- Debug image storage for verification

### 2. Technical Approach
- Keep processing thresholds at proven values
- Maintain multiple processing modes
- Store debug images for troubleshooting
- Clear logging of recognition steps

### 3. Development Priority
1. Further improve dot matrix recognition
2. Enhance low contrast handling
3. Optimize processing speed
4. Add more test cases

## Next Steps

### Immediate Tasks
1. Test with more date formats
2. Gather more dot matrix samples
3. Document processing modes
4. Add more debug logging

### Upcoming Work
1. Performance optimization
2. Error handling improvements
3. User feedback enhancements
4. Additional format support

## Current Challenges

### 1. Technical
- Dot matrix recognition accuracy
- Low contrast text handling
- Processing speed optimization
- Pattern matching reliability
- OCR failures on clear images
- Memory usage optimization

### 2. Investigation Needed
- OCR behavior with different image sizes
- Impact of adding borders around text
- Effect of contrast levels on OCR accuracy
- Memory usage patterns during processing
- Debug image storage optimization

## Notes
- Keep monitoring recognition rates
- Gather more test cases
- Document failure patterns
- Track processing times

### Translation Original Language Fix
- Fixed an issue where user-created translations were incorrectly setting the original language to 'en' instead of the device language
- Root cause: Using `Intl.getCurrentLocale()` instead of `Localizations.localeOf(context).languageCode`
- Solution: Updated `createUserCategory` in `LocationCategoriesModel` to:
  1. Accept a BuildContext parameter
  2. Use `Localizations.localeOf(context).languageCode` to get the correct device language
  3. Pass this language as the original language for translations
- Impact: All new user-created translations now correctly preserve the device language as the original language

### Key Learnings
- In Flutter, always use `Localizations.localeOf(context).languageCode` to get the current device language
- `Intl.getCurrentLocale()` is not reliable for getting the device language
- When creating translations, always pass the BuildContext to ensure correct language detection

### Next Steps
- Consider updating other places in the codebase where we might be using `Intl.getCurrentLocale()`
- Add tests to verify correct language handling in translations
- Document this pattern in systemPatterns.md for future reference

### App Orientation Restrictions
- Enforced portrait-only mode across the app to maintain consistent layout
- Implemented restrictions at three levels:
  1. Flutter level: Using `SystemChrome.setPreferredOrientations()`
  2. Android level: Added `android:screenOrientation="portrait"` to MainActivity
  3. iOS level: Restricted `UISupportedInterfaceOrientations` to portrait only
- Impact: App now maintains consistent portrait layout on all devices

### Key Learnings
- Multi-level orientation enforcement ensures consistent behavior
- Portrait-only mode helps maintain layout integrity
- Platform-specific configurations are necessary for complete control

### Next Steps
- Monitor app behavior on different devices
- Consider adding orientation-specific layouts if needed in future
- Document orientation requirements in UI guidelines

## Known Issues
1. Need to implement image capture
2. Need to add date recognition logic
3. Need to handle camera permissions
4. Need to implement error handling
5. Need to add user feedback

## Questions to Resolve
1. How to handle different date formats?
2. How to optimize image processing?
3. How to handle camera orientation?
4. How to implement iOS solution?
5. How to handle errors gracefully? 