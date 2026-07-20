import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocAttributes with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE loc_attributes (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        trn_id TEXT NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertLocAttribute(
    String uuid,
    String name,
    bool isSystem,
    String trnId, {
    Database? database,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    await db.insert(
      'loc_attributes',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'is_system': isSystem ? 1 : 0,
        'trn_id': trnId,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllLocAttributes() async {
    final db = await DatabaseHelper().database;
    return await db.query('loc_attributes', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedLocAttributes() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'loc_attributes');
  }

  Future<void> deleteLocAttribute(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'loc_attributes', uuid);
  }

  Future<void> restoreLocAttribute(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'loc_attributes', uuid);
  }
}
