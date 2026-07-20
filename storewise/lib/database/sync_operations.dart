import 'package:sqflite/sqflite.dart';
import '../services/sync_engine.dart';

mixin SyncOperations {
  int getCurrentTimestamp() => DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> addSyncFields(Map<String, dynamic> data) {
    final timestamp = getCurrentTimestamp();
    final result = {
      ...data,
      'created_at': timestamp,
      'updated_at': timestamp,
      'version': 1,
      'sync_status': 'pending', // Mark for CloudKit sync
    };
    
    // Trigger auto-sync after a delay (debounced)
    _triggerAutoSync();
    
    return result;
  }

  /// For UPDATE operations: mark as pending and bump updated_at (do NOT touch created_at).
  Map<String, dynamic> addUpdateSyncFields(Map<String, dynamic> data) {
    final timestamp = getCurrentTimestamp();
    final result = {
      ...data,
      'updated_at': timestamp,
      'sync_status': 'pending',
    };
    _triggerAutoSync();
    return result;
  }
  
  /// Trigger auto-sync to CloudKit (debounced to avoid too many syncs)
  void _triggerAutoSync() {
    try {
      SyncEngine().debouncedSync();
    } catch (e) {
      // Ignore errors - sync will happen on next app launch if this fails
    }
  }

  /// Public wrapper (useful for rawUpdate calls that can't use addUpdateSyncFields()).
  void triggerAutoSync() => _triggerAutoSync();

  Future<void> markAsDeleted(Database db, String table, String uuid) async {
    await db.update(
      table,
      {
        'deleted_at': getCurrentTimestamp(),
        'updated_at': getCurrentTimestamp(),
        'sync_status': 'pending', // Mark for CloudKit sync
      },
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
    
    // Trigger auto-sync
    _triggerAutoSync();
  }

  Future<List<Map<String, dynamic>>> getDeletedItems(
    Database db,
    String table,
  ) async {
    return await db.query(
      table,
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC',
    );
  }

  Future<void> restoreItem(Database db, String table, String uuid) async {
    await db.update(
      table,
      {
        'deleted_at': null,
        'updated_at': getCurrentTimestamp(),
        'sync_status': 'pending', // Mark for CloudKit sync
      },
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
    
    // Trigger auto-sync
    _triggerAutoSync();
  }

  Future<void> addSyncFieldsToTable(Database db, String table) async {
    await db.execute('''
      ALTER TABLE $table ADD COLUMN created_at INTEGER;
      ALTER TABLE $table ADD COLUMN updated_at INTEGER;
      ALTER TABLE $table ADD COLUMN deleted_at INTEGER;
      ALTER TABLE $table ADD COLUMN version INTEGER NOT NULL DEFAULT 1;
      ALTER TABLE $table ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'pending';
    ''');

    // Initialize timestamps for existing records
    final timestamp = getCurrentTimestamp();
    await db.update(table, {'created_at': timestamp, 'updated_at': timestamp});
  }
}
