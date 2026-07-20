import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

class DBSyncMeta {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');
  }

  Future<String?> getValue(String key) async {
    final db = await DatabaseHelper().database;
    final results = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return results.isNotEmpty ? results.first['value'] as String? : null;
  }

  Future<void> setValue(String key, String value) async {
    final db = await DatabaseHelper().database;
    await db.insert(
      'sync_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteValue(String key) async {
    final db = await DatabaseHelper().database;
    await db.delete(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
    );
  }
}












