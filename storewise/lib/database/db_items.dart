import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'sync_operations.dart';

class DBItems with SyncOperations {
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE items (
        uuid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        quantity REAL DEFAULT 0,
        unit_id TEXT,
        exp_date TEXT DEFAULT NULL,
        item_cat_id TEXT DEFAULT NULL,
        trn_id TEXT NOT NULL,
        loc_id TEXT DEFAULT NULL,
        loc_cat_id TEXT DEFAULT NULL,
        pack_qtty REAL DEFAULT NULL,
        pack_unit_id TEXT DEFAULT NULL,
        loc_spec_id TEXT DEFAULT NULL,
        image_path TEXT DEFAULT NULL,
        barcode TEXT UNIQUE DEFAULT NULL,
        suggested_count INTEGER DEFAULT 0,
        is_system BOOLEAN NOT NULL,
        color_index INTEGER DEFAULT NULL,
        created_at INTEGER,
        updated_at INTEGER,
        deleted_at INTEGER,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');
  }

  Future<void> insertItem(
    String uuid,
    String name,
    double quantity,
    String? unitId,
    String? expDate,
    String? itemCatId,
    String trnId,
    String? locId,
    String? locCatId,
    double? packQtty,
    String? packUnitId,
    String? locSpecId,
    String? imagePath,
    String? barcode,
    int suggestedCount,
    bool isSystem, {
    Database? database,
    int? colorIndex,
  }) async {
    final db = database ?? await DatabaseHelper().database;
    final base = {
      'uuid': uuid,
      'name': name,
      'quantity': quantity,
      'unit_id': unitId,
      'exp_date': expDate,
      'item_cat_id': itemCatId,
      'trn_id': trnId,
      'loc_id': locId,
      'loc_cat_id': locCatId,
      'pack_qtty': packQtty,
      'pack_unit_id': packUnitId,
      'loc_spec_id': locSpecId,
      'image_path': imagePath,
      'barcode': barcode,
      'suggested_count': suggestedCount,
      'is_system': isSystem ? 1 : 0,
      'color_index': colorIndex,
    };
    // For system seeds, mark as synced to avoid pushing default seeds that could resurrect deletions
    final data = isSystem
        ? {
            ...base,
            'created_at': getCurrentTimestamp(),
            'updated_at': getCurrentTimestamp(),
            'version': 1,
            'sync_status': 'synced',
          }
        : addSyncFields(base);
    if (isSystem) {
      // System seeds must be idempotent:
      // - do not crash if the row already exists
      // - if it was soft-deleted by a previous buggy pull, restore it
      await db.insert(
        'items',
        data,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await db.update(
        'items',
        {
          'deleted_at': null,
          'sync_status': 'synced',
        },
        where: 'uuid = ? AND deleted_at IS NOT NULL',
        whereArgs: [uuid],
      );
      return;
    }
    await db.insert('items', data);
  }

  Future<List<Map<String, dynamic>>> getAllItems() async {
    final db = await DatabaseHelper().database;
    return await db.query('items', where: 'deleted_at IS NULL');
  }

  Future<List<Map<String, dynamic>>> getDeletedItemsList() async {
    final db = await DatabaseHelper().database;
    return await super.getDeletedItems(db, 'items');
  }

  Future<void> deleteItem(String uuid) async {
    final db = await DatabaseHelper().database;
    await markAsDeleted(db, 'items', uuid);
  }

  Future<void> restoreDeletedItem(String uuid) async {
    final db = await DatabaseHelper().database;
    await super.restoreItem(db, 'items', uuid);
  }

  Future<List<Map<String, dynamic>>> searchItems(
    String query,
    String locale,
    String? locCatId,
  ) async {
    final db = await DatabaseHelper().database;
    final translationColumn = locale.toLowerCase();

    // Just convert to lowercase for case-insensitive search
    final searchQuery = query.toLowerCase();

    return await db.rawQuery(
      '''
      WITH RankedItems AS (
        SELECT i.*,
               COALESCE(t.$translationColumn, i.name) as translated_name,
               MAX(i.suggested_count) as max_count,
               COUNT(*) as item_count,
               MIN(i.is_system) as has_user_item
        FROM items i
        LEFT JOIN translations t ON i.trn_id = t.uuid
        WHERE i.deleted_at IS NULL 
          AND LOWER(COALESCE(t.$translationColumn, i.name)) LIKE LOWER(?)
        GROUP BY COALESCE(t.$translationColumn, i.name)
      )
      SELECT i.*,
             COALESCE(t.$translationColumn, i.name) as translated_name,
             i.suggested_count,
             CASE 
               WHEN EXISTS (
                 SELECT 1 FROM items i2
                 WHERE i2.loc_cat_id = ?
                   AND i2.deleted_at IS NULL
                   AND COALESCE(t.$translationColumn, i.name) = COALESCE(t.$translationColumn, i2.name)
               ) THEN 1
               ELSE 0
             END as already_exists
      FROM items i
      LEFT JOIN translations t ON i.trn_id = t.uuid
      WHERE i.deleted_at IS NULL 
        AND LOWER(COALESCE(t.$translationColumn, i.name)) LIKE LOWER(?)
        AND (
          i.is_system = 1 
          OR EXISTS (
            SELECT 1 FROM translations t2 
            WHERE t2.uuid = i.trn_id 
            AND t2.$translationColumn != i.name
          )
        )
      ORDER BY 
        CASE 
          WHEN LOWER(COALESCE(t.$translationColumn, i.name)) = LOWER(?) THEN 1
          WHEN LOWER(COALESCE(t.$translationColumn, i.name)) LIKE LOWER(?) THEN 2
          ELSE 3
        END,
        already_exists ASC,  -- Show items that don't exist in the category first
        i.suggested_count DESC,
        i.is_system DESC
      LIMIT 10
      ''',
      [
        // For the WITH clause
        '%$searchQuery%', // Partial match
        // For the main query
        locCatId, // For the EXISTS check
        '%$searchQuery%', // Partial match
        // For the ORDER BY clause
        searchQuery, // Exact match
        '$searchQuery%', // Starts with
      ],
    );
  }

  Future<void> incrementSuggestedCount(String uuid) async {
    final db = await DatabaseHelper().database;
    await db.rawUpdate(
      '''
      UPDATE items 
      SET suggested_count = suggested_count + 1,
          updated_at = ?,
          version = version + 1,
          sync_status = 'pending'
      WHERE uuid = ?
      ''',
      [DateTime.now().millisecondsSinceEpoch, uuid],
    );
    // Trigger sync for updates too (not only inserts/deletes).
    triggerAutoSync();
  }

  Future<List<Map<String, dynamic>>> getItemsByLocationCategory(
    String locCatId,
  ) async {
    final db = await DatabaseHelper().database;
    final items = await db.rawQuery(
      '''
      SELECT i.*,
             COALESCE(t.en, i.name) as translated_name
      FROM items i
      LEFT JOIN translations t ON i.trn_id = t.uuid
      WHERE i.loc_cat_id = ?
        AND i.deleted_at IS NULL
      ORDER BY i.name
      ''',
      [locCatId],
    );
    return items;
  }

  Future<List<Map<String, dynamic>>> getItemsByLocationCategoryJoined(
    String locCatId,
    String locale,
  ) async {
    final db = await DatabaseHelper().database;
    final col = locale.toLowerCase();
    return await db.rawQuery(
      '''
      SELECT i.*,
             COALESCE(t_item.$col, i.name) AS translated_name,
             u.uuid AS unit_uuid,
             COALESCE(t_unit.$col, u.name)            AS unit_singular,
             COALESCE(t_unit_pl.$col, t_unit.$col, u.name) AS unit_plural
      FROM items i
      LEFT JOIN translations t_item ON t_item.uuid = i.trn_id
      LEFT JOIN units u ON u.uuid = i.unit_id
      LEFT JOIN translations t_unit ON t_unit.uuid = u.trn_id
      LEFT JOIN translations t_unit_pl ON t_unit_pl.name = (t_unit.name || '_plural')
      WHERE i.loc_cat_id = ?
        AND i.deleted_at IS NULL
      ORDER BY COALESCE(t_item.$col, i.name)
      ''',
      [locCatId],
    );
  }

  Future<void> updateItem(
    String uuid,
    String name,
    String? imagePath,
    String? locCatId, {
    double? quantity,
    String? unitId,
    String? expirationDate,
    Database? database,
    int? colorIndex,
  }) async {
    final db = database ?? await DatabaseHelper().database;

    // First, get the existing item to preserve its fields
    final List<Map<String, dynamic>> items = await db.query(
      'items',
      where: 'uuid = ?',
      whereArgs: [uuid],
    );

    if (items.isEmpty) {
      throw Exception('Item not found');
    }

    final existingItem = items.first;

    // Update the item while preserving important fields
    await db.update(
      'items',
      addUpdateSyncFields({
        'name': name,
        'image_path': imagePath,
        'loc_cat_id': locCatId,
        'quantity': quantity ?? existingItem['quantity'],
        'unit_id': unitId ?? existingItem['unit_id'],
        'exp_date': expirationDate ?? existingItem['exp_date'],
        'color_index': colorIndex ?? existingItem['color_index'],
        'is_system': existingItem['is_system'], // Preserve is_system status
      }),
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }
}
