import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocAttrMatching with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE loc_attr_matching (
        uuid TEXT PRIMARY KEY,
        loc_id TEXT NOT NULL,
        loc_attr_id TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertLocAttrMatching(
    String uuid,
    String locId,
    String locAttrId,
    bool isSystem, {
    Database? database,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    await db.insert(
      'loc_attr_matching',
      addSyncFields({
        'uuid': uuid,
        'loc_id': locId,
        'loc_attr_id': locAttrId,
        'is_system': isSystem ? 1 : 0,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllLocAttrMatching() async {
    final db = await DatabaseHelper().database;
    return await db.query('loc_attr_matching', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedLocAttrMatching() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'loc_attr_matching');
  }

  Future<void> deleteLocAttrMatching(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'loc_attr_matching', uuid);
  }

  Future<void> restoreLocAttrMatching(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'loc_attr_matching', uuid);
  }
}
