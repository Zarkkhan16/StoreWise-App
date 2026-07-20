# CloudKit Sync Setup Instructions

## Overview
This implementation provides automatic, invisible multi-device sync for iOS using CloudKit. The sync works seamlessly in the background without any user interaction.

## What Was Implemented

### iOS (Swift)
1. **CloudKitService.swift** - Complete CloudKit integration with:
   - Zone management (custom "UserData" zone)
   - Push operations (upload records to CloudKit)
   - Pull operations (fetch deltas from CloudKit)
   - Asset upload/download (images as CKAssets)
   - Subscription setup for silent push notifications
   - Account status checking

2. **AppDelegate.swift** - Updated to:
   - Register CloudKit method channel
   - Handle CloudKit remote notifications
   - Route CloudKit operations to CloudKitService

### Flutter (Dart)
1. **SyncEngine.dart** - Main sync service with:
   - Push logic (collects pending records, uploads to CloudKit)
   - Pull logic (fetches deltas, merges into SQLite)
   - Conflict resolution (last-write-wins using updated_at)
   - Image asset handling
   - Debounced sync scheduling

2. **db_sync_meta.dart** - Database table for storing CloudKit sync tokens

3. **main.dart** - Integration with:
   - Sync on app start
   - Sync on app foreground
   - Lifecycle observer for automatic sync

## Manual Setup Required in Xcode

### 1. Enable CloudKit Capability
1. Open `ios/Runner.xcworkspace` in Xcode
2. Select the **Runner** target
3. Go to **Signing & Capabilities** tab
4. Click **+ Capability**
5. Add **iCloud**
6. Check **CloudKit** checkbox
7. Ensure **Private Database** is selected (default)

### 2. Enable Background Modes
1. Still in **Signing & Capabilities**
2. Click **+ Capability**
3. Add **Background Modes**
4. Check **Remote notifications**

### 3. Add CloudKitService.swift to Xcode Project
1. In Xcode, right-click on the **Runner** folder
2. Select **Add Files to "Runner"...**
3. Navigate to `ios/Runner/CloudKitService.swift`
4. Ensure **Copy items if needed** is unchecked
5. Ensure **Runner** target is checked
6. Click **Add**

### 4. Verify Info.plist
The Info.plist should already have the necessary permissions. Verify it includes:
- `NSCameraUsageDescription`
- `NSPhotoLibraryUsageDescription`

## CloudKit Dashboard Setup

### Initial Schema Creation
CloudKit will automatically create record types on first save. However, for production, you should:

1. Go to [CloudKit Dashboard](https://icloud.developer.apple.com/dashboard)
2. Select your app's container
3. Go to **Schema** → **Record Types**
4. Verify these record types exist (or will be created automatically):
   - `Items`
   - `Locations`
   - `LocCategories`
   - `LocSpecs`
   - `LocSpecValues`

### Field Types
All fields are automatically inferred from the first save. The sync engine uses:
- String fields for text/UUIDs
- Int64 for integers
- Double for real numbers
- CKAsset for images

## Testing

### Two-Device Test
1. Install app on two iOS devices with the same Apple ID
2. Create/update/delete items on Device A
3. Wait a few seconds or bring Device B to foreground
4. Verify changes appear on Device B

### Image Sync Test
1. Take a photo for an item on Device A
2. Wait for sync
3. Open the same item on Device B
4. Verify the image loads (may download on-demand)

## Sync Behavior

### When Sync Happens
- **App Start**: 2 seconds after initialization
- **App Foreground**: Immediately when app comes to foreground
- **CloudKit Notifications**: Immediately when CloudKit subscription fires
- **After Writes**: Currently syncs on next foreground (can be enhanced with explicit triggers)

### What Gets Synced
- **Items**: User-created items only (is_system = 0)
- **Locations**: User-created locations only
- **LocCategories**: User-created categories only
- **LocSpecs**: All specs
- **LocSpecValues**: All spec values
- **Images**: User images only (not assets/ system images)

### What Doesn't Get Synced
- Units (system data)
- LocAttributes (system data)
- LocAttrMatching (system data)
- System Translations (is_system = 1)
- Users table
- System items/categories/locations

## Conflict Resolution
- Uses **last-write-wins** based on `updated_at` timestamp
- If timestamps are equal, prefers record with higher `version`
- Local writes always take precedence during active editing

## Troubleshooting

### Sync Not Working
1. Check CloudKit status: Should be "available"
2. Verify iCloud account is signed in on device
3. Check Xcode console for CloudKit errors
4. Verify capabilities are enabled in Xcode

### Images Not Syncing
1. Ensure images are user-created (not in assets/)
2. Check file exists locally before upload
3. Verify CloudKit asset upload succeeded (check logs)

### Performance Issues
- Sync is debounced (3 seconds) to batch operations
- Large datasets sync incrementally using change tokens
- Images download lazily (on-demand when displayed)

## Notes
- Sync is iOS-only for now (Android implementation will follow)
- All sync operations are non-blocking (local writes always succeed)
- CloudKit Private Database is per-user and secure
- No additional encryption needed beyond Apple's CloudKit security















