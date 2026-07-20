import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBUnits with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE units (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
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

  Future<void> insertUnit(
    String uuid,
    String name,
    String trnId,
    bool isSystem,
    Database? db,
  ) async {
    final database = db ?? await DatabaseHelper().database;
    await database.insert(
      'units',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'trn_id': trnId,
        'is_system': isSystem ? 1 : 0,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllUnits() async {
    final db = await DatabaseHelper().database;
    return await db.query('units', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedUnits() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'units');
  }

  Future<void> deleteUnit(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'units', uuid);
  }

  Future<void> restoreUnit(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'units', uuid);
  }
}
