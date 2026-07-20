import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBTranslations with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE translations (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        ui INTEGER NOT NULL,
        en TEXT NOT NULL,
        de TEXT NOT NULL,
        fr TEXT NOT NULL,
        it TEXT NOT NULL,
        es TEXT NOT NULL,
        original TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertTranslation(
    String uuid,
    String name,
    bool isUi,
    String en,
    String de,
    String fr,
    String it,
    String es,
    String original,
    bool isSystem,
    Database? db,
  ) async {
    final database = db ?? await DatabaseHelper().database;
    // Use INSERT OR IGNORE to prevent UNIQUE constraint errors during upgrades
    // This allows the method to be called multiple times safely
    final base = {
      'uuid': uuid,
      'name': name,
      'ui': isUi ? 1 : 0,
      'en': en,
      'de': de,
      'fr': fr,
      'it': it,
      'es': es,
      'original': original,
      'is_system': isSystem ? 1 : 0,
    };
    // System/UI seeds should not be pushed from fresh installs to avoid overwriting server edits/deletions
    final data = isSystem
        ? {
            ...base,
            'created_at': getCurrentTimestamp(),
            'updated_at': getCurrentTimestamp(),
            'version': 1,
            'sync_status': 'synced',
          }
        : addSyncFields(base);
    await database.insert(
      'translations',
      data,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Map<String, dynamic>>> getAllTranslations() async {
    final db = await DatabaseHelper().database;
    return await db.query(
      'translations',
      where: 'deleted_at IS NULL', // Only return non-deleted translations
    );
  }

  Future<List<Map<String, dynamic>>> getDeletedTranslations() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'translations');
  }

  Future<void> deleteTranslation(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'translations', uuid);
  }

  Future<void> restoreTranslation(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'translations', uuid);
  }

  Future<void> updateTranslation(
    String trnId,
    String newText,
    String locale,
  ) async {
    final db = await DatabaseHelper().database;
    await db.update(
      'translations',
      addUpdateSyncFields({
        'en': newText,
        'de': newText,
        'fr': newText,
        'it': newText,
        'es': newText,
        'original': locale,
      }),
      where: 'uuid = ?',
      whereArgs: [trnId],
    );
  }
}
