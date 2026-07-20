import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocations with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE locations (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        trn_id TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertLocation(
    String uuid,
    String name,
    String trnId,
    bool isSystem, {
    Database? database,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    final base = {
      'uuid': uuid,
      'name': name,
      'trn_id': trnId,
      'is_system': isSystem ? 1 : 0,
    };
    // System seeds should not be pushed on first install to avoid resurrecting deletions
    final data = isSystem
        ? {
            ...base,
            'created_at': getCurrentTimestamp(),
            'updated_at': getCurrentTimestamp(),
            'version': 1,
            'sync_status': 'synced',
          }
        : addSyncFields(base);
    await db.insert('locations', data);
  }

  Future<List<Map<String, dynamic>>> getAllLocations() async {
    final db = await DatabaseHelper().database;
    return await db.query('locations', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedLocations() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'locations');
  }

  Future<void> deleteLocation(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'locations', uuid);
  }

  Future<void> restoreLocation(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'locations', uuid);
  }
}
