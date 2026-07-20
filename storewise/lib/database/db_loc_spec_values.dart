import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocSpecValues with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE loc_spec_values (
        uuid TEXT PRIMARY KEY,
        loc_spec_id TEXT NOT NULL,
        loc_attr_id TEXT NOT NULL,
        value TEXT NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_loc_spec_values_spec ON loc_spec_values(loc_spec_id);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_loc_spec_values_attr ON loc_spec_values(loc_attr_id);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_loc_spec_values_deleted ON loc_spec_values(deleted_at);');
  }

  Future<void> insertLocSpecValue(
    String uuid,
    String locSpecId,
    String locAttrId,
    String value, {
    Database? database,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    await db.insert(
      'loc_spec_values',
      addSyncFields({
        'uuid': uuid,
        'loc_spec_id': locSpecId,
        'loc_attr_id': locAttrId,
        'value': value,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getValuesForSpec(String locSpecId) async {
    final db = await DatabaseHelper().database;
    return await db.query(
      'loc_spec_values',
      where: 'deleted_at IS NULL AND loc_spec_id = ?',
      whereArgs: [locSpecId],
    );
  }

  Future<List<Map<String, dynamic>>> getDeletedLocSpecValues() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'loc_spec_values');
  }

  Future<void> deleteLocSpecValue(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'loc_spec_values', uuid);
  }

  Future<void> restoreLocSpecValue(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'loc_spec_values', uuid);
  }
}


