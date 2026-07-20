import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBItemCategories with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE item_categories (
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

  Future<void> insertItemCategory(
    Database db,
    String uuid,
    String name,
    bool isSystem,
    String trnId,
  ) async {
    await db.insert(
      'item_categories',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'is_system': isSystem ? 1 : 0,
        'trn_id': trnId,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllItemCategories() async {
    final db = await DatabaseHelper().database;
    return await db.query('item_categories', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedItemCategories() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'item_categories');
  }

  Future<void> deleteItemCategory(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'item_categories', uuid);
  }

  Future<void> restoreItemCategory(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'item_categories', uuid);
  }

  // Add a convenience method for non-initialization inserts
  Future<void> addItemCategory(
    String uuid,
    String name,
    bool isSystem,
    String trnId,
  ) async {
    final db = await DatabaseHelper().database;
    await insertItemCategory(db, uuid, name, isSystem, trnId);
  }
}
