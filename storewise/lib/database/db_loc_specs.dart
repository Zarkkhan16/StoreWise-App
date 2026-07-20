import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocSpecs with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE loc_specs (
        uuid TEXT PRIMARY KEY,
        loc_id TEXT NOT NULL,
        path_text TEXT,
        note TEXT,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_loc_specs_loc ON loc_specs(loc_id);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_loc_specs_deleted ON loc_specs(deleted_at);');
  }

  Future<void> insertLocSpec(
    String uuid,
    String locId, {
    String? pathText,
    String? note,
    Database? database,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    await db.insert(
      'loc_specs',
      addSyncFields({
        'uuid': uuid,
        'loc_id': locId,
        'path_text': pathText,
        'note': note,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllLocSpecs() async {
    final db = await DatabaseHelper().database;
    return await db.query('loc_specs', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getLocSpecsByLocation(String locId) async {
    final db = await DatabaseHelper().database;
    return await db.query(
      'loc_specs',
      where: 'deleted_at IS NULL AND loc_id = ?',
      whereArgs: [locId],
    );
  }

  Future<List<Map<String, dynamic>>> getDeletedLocSpecs() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'loc_specs');
  }

  Future<void> deleteLocSpec(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'loc_specs', uuid);
  }

  Future<void> restoreLocSpec(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'loc_specs', uuid);
  }
}


