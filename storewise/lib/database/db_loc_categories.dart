import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBLocCategories with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE loc_categories (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        trn_id_name TEXT NOT NULL,
        trn_id_desc TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        image_path TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 1000,
        color_index INTEGER,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  // Basic insert operation
  Future<void> insert(
    String uuid,
    String name,
    String description,
    String trnIdName,
    String trnIdDesc,
    bool isSystem,
    String imagePath,
    int sortOrder,
    Database? db, {
    int? colorIndex,
  }) async {
    final database = db ?? await DatabaseHelper().database;
    final base = {
      'uuid': uuid,
      'name': name,
      'description': description,
      'trn_id_name': trnIdName,
      'trn_id_desc': trnIdDesc,
      'is_system': isSystem ? 1 : 0,
      'image_path': imagePath,
      'sort_order': sortOrder,
      'color_index': colorIndex,
    };
    // Prevent resurrecting deleted system data: do not push seeds by default
    final data = isSystem
        ? {
            ...base,
            'created_at': getCurrentTimestamp(),
            'updated_at': getCurrentTimestamp(),
            'version': 1,
            'sync_status': 'synced',
          }
        : addSyncFields(base);
    await database.insert('loc_categories', data);
  }

  Future<void> saveTranslation(
    String uuid,
    String name,
    String text,
    String userLanguage,
    Database? db,
  ) async {
    final database = db ?? await DatabaseHelper().database;
    await database.insert(
      'translations',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'ui': 0,
        'en': text,
        'de': text,
        'fr': text,
        'it': text,
        'es': text,
        'original': userLanguage,
        'is_system': 0,
      }),
    );
  }

  // Basic query operations
  Future<List<Map<String, dynamic>>> getAllCategories() async {
    final db = await DatabaseHelper().database;
    return await db.query('loc_categories', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedCategories() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'loc_categories');
  }

  Future<Map<String, dynamic>?> getCategoryByUuid(String uuid) async {
    final db = await DatabaseHelper().database;
    final results = await db.query(
      'loc_categories',
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  // Basic delete/restore operations
  Future<void> deleteCategory(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'loc_categories', uuid);
  }

  Future<void> restoreCategory(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'loc_categories', uuid);
  }

  // Simple query for sort order
  Future<int?> getMaxSystemSortOrder(Database? db) async {
    final database = db ?? await DatabaseHelper().database;
    final result = await database.rawQuery(
      'SELECT MAX(sort_order) AS maxOrder FROM loc_categories WHERE is_system = 1',
    );
    return result.first['maxOrder'] as int?;
  }

  Future<int?> getMinUserSortOrder(Database? db) async {
    final database = db ?? await DatabaseHelper().database;
    final result = await database.rawQuery(
      'SELECT MIN(sort_order) AS minOrder FROM loc_categories WHERE is_system = 0',
    );
    return result.first['minOrder'] as int?;
  }
}
