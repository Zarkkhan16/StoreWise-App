# How to Verify CloudKit Sync is Working

## Method 1: Check Sync Status in App

1. **Open Settings Screen:**
   - Navigate to the Settings screen in the app
   - You'll see a "CloudKit Sync Status" section showing:
     - Platform (should be "ios")
     - CloudKit Status (should be "available")
     - Pending Records count
     - Synced Records count
     - Has Sync Token (should be "Yes" after first sync)

2. **Check Table Statistics:**
   - Scroll down to see statistics for each table
   - Shows: Total, Pending, and Synced record counts
   - Pending should decrease as sync completes
   - Synced should increase after successful syncs

3. **Test Sync:**
   - Tap "Test Sync" button
   - Check the console logs for sync progress
   - Refresh status to see updated counts

## Method 2: Check Console Logs

When sync runs, you'll see logs like:

```
[SyncEngine] INFO: Starting sync...
[SyncEngine] INFO: Starting push...
[SyncEngine] INFO: Pushing 95 records from items
[SyncEngine] INFO: Marked 95 records as synced in items
[SyncEngine] INFO: Push completed
[SyncEngine] INFO: Starting pull...
[SyncEngine] INFO: Received 0 changes and 0 deletions
[SyncEngine] INFO: Pull completed
[SyncEngine] INFO: Sync completed
```

**Good signs:**
- ✅ "CloudKit status: available"
- ✅ "Marked X records as synced"
- ✅ "Sync completed" (no errors)

**Bad signs:**
- ❌ "CloudKit not available"
- ❌ "Push failed" or "Pull failed"
- ❌ "Invalid bundle ID" errors

## Method 3: Check CloudKit Dashboard

1. **Open CloudKit Dashboard:**
   - In Xcode: Signing & Capabilities → iCloud → CloudKit Console
   - Or visit: https://icloud.developer.apple.com/dashboard

2. **Select Your Container:**
   - Choose: `iCloud.com.myses.storewiseapp`

3. **Check Record Types:**
   - Go to **Schema** → **Record Types**
   - You should see: `Items`, `Locations`, `LocCategories`, `LocSpecs`, `LocSpecValues`
   - These are created automatically on first save

4. **Check Data:**
   - Go to **Data** → **Query Records**
   - Select a record type (e.g., "Items")
   - Click **Query**
   - You should see your synced records!

5. **Check Zone:**
   - Go to **Data** → **Zones**
   - You should see "UserData" zone
   - Records should be stored in this zone

## Method 4: Two-Device Test

1. **Device A:**
   - Create a new item
   - Wait a few seconds
   - Check logs: Should see "Marked X records as synced"

2. **Device B (same Apple ID):**
   - Open the app
   - Wait for sync (happens on app start/foreground)
   - The item should appear!

3. **Verify:**
   - Check sync status on both devices
   - Both should show the same record counts
   - Both should have sync tokens

## Method 5: Check Database Directly

You can query the database to see sync status:

```dart
// In your code or Flutter DevTools
final db = await DatabaseHelper().database;

// Check pending records
final pending = await db.query(
  'items',
  where: 'sync_status = ?',
  whereArgs: ['pending'],
);
print('Pending items: ${pending.length}');

// Check synced records
final synced = await db.query(
  'items',
  where: 'sync_status = ?',
  whereArgs: ['synced'],
);
print('Synced items: ${synced.length}');

// Check sync token
final syncMeta = DBSyncMeta();
final token = await syncMeta.getValue('serverChangeToken');
print('Has sync token: ${token != null}');
```

## Method 6: Monitor Sync in Real-Time

Add this to your code to monitor sync:

```dart
// In main.dart or wherever you want to monitor
SyncEngine().getSyncStatus().then((status) {
  print('=== Sync Status ===');
  print('Available: ${status['available']}');
  print('Pending: ${status['pendingRecords']}');
  print('Synced: ${status['syncedRecords']}');
  print('Status: ${status['status']}');
});
```

## Expected Behavior

### First Sync (New Device)
- ✅ CloudKit status: "available"
- ✅ Push: All pending records uploaded
- ✅ Pull: May get existing records from other devices
- ✅ Sync token saved

### Subsequent Syncs
- ✅ Push: Only new/modified records (sync_status='pending')
- ✅ Pull: Only changes since last token
- ✅ Fast sync (only deltas)

### After Creating/Editing Item
- ✅ Item has sync_status='pending'
- ✅ Next sync uploads it
- ✅ Status changes to 'synced'
- ✅ Appears on other devices

## Troubleshooting

### No Records in CloudKit Dashboard
- Wait a few minutes (CloudKit can be slow)
- Check that sync actually ran (check logs)
- Verify CloudKit status is "available"
- Make sure records have sync_status='pending' (not 'synced' already)

### Records Not Appearing on Other Device
- Check both devices are signed in to same iCloud account
- Verify sync ran on both devices (check logs)
- Check sync status shows records synced
- Wait a bit (CloudKit can take 10-30 seconds to propagate)

### Sync Status Shows Errors
- Check CloudKit Dashboard for container status
- Verify app is properly signed
- Check device iCloud settings
- Review console logs for specific error messages

## Quick Verification Checklist

- [ ] CloudKit status: "available" (not "noAccount" or "restricted")
- [ ] Sync runs without errors in logs
- [ ] Pending records decrease after sync
- [ ] Synced records increase after sync
- [ ] Sync token exists after first sync
- [ ] Records appear in CloudKit Dashboard
- [ ] Records sync to other devices (if testing multi-device)

If all checkboxes are ✅, sync is working correctly!















