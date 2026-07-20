import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBUsers with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        is_system BOOLEAN NOT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertUser(
    String uuid,
    String name,
    String email,
    bool isSystem,
    Database? db,
  ) async {
    final database = db ?? await DatabaseHelper().database;
    await database.insert(
      'users',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'email': email,
        'is_system': isSystem ? 1 : 0,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await DatabaseHelper().database;
    return await db.query('users', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedUsers() async {
    final db = await DatabaseHelper().database;
    return await getDeletedItems(db, 'users');
  }

  Future<void> deleteUser(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'users', uuid);
  }

  Future<void> restoreUser(String uuid) async {
    final db = await DatabaseHelper().database;
    await restoreItem(db, 'users', uuid);
  }
}
