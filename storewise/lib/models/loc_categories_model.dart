import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../database/db_loc_categories.dart';
import '../utils/string_utils.dart';
import '../models/items_model.dart';
import '../theme/theme.dart';
import '../database/sync_operations.dart';
import 'package:flutter/material.dart';

class LocationCategoriesModel with SyncOperations {
  final _dbLocCategories = DBLocCategories();
  final _uuid = Uuid();

  Future<void> initializeSystemData(Database db) async {
    // Deep Freezer
    await _createSystemCategory(
      'f1a2b3c4-d5e6-4f78-9abc-0123456789ab',
      'deepFreezerLocCatName',
      'Deep Freezer',
      '3a8f1ed7-4fa6-4c8a-bd2c-01a81b8533fa',
      'f73b0e1b-47af-414a-85cd-2b9903eddfd0',
      'assets/images/deep_freezer_icon.png',
      1001,
      db,
    );

    // Pantry
    await _createSystemCategory(
      '01234567-89ab-cdef-0123-456789abcdef',
      'pantryLocCatName',
      'Pantry',
      '9d7c9ef8-1a14-4a97-92ce-24590f1f61a4',
      '85d2a3fb-90be-4f2c-b8b0-2d4a6849d48a',
      'assets/images/pantry_icon.png',
      1002,
      db,
    );

    // Fridge
    await _createSystemCategory(
      'abcdef12-3456-7890-abcd-ef1234567890',
      'fridgeLocCatName',
      'Fridge',
      'a7f5c9da-4c1a-4c37-b870-2c5aabf3de82',
      '704c3269-f6c9-4208-947d-8f8b353daf8c',
      'assets/images/fridge_icon.png',
      1003,
      db,
    );
  }

  Future<void> _createSystemCategory(
    String uuid,
    String name,
    String description,
    String trnIdName,
    String trnIdDesc,
    String imagePath,
    int sortOrder,
    Database? db,
  ) async {
    await _dbLocCategories.insert(
      uuid,
      name,
      description,
      trnIdName,
      trnIdDesc,
      true,
      imagePath,
      sortOrder,
      db,
    );
  }

  // Helper method for getting next sort order
  Future<int> getNextSortOrder(bool isSystem, Database? db) async {
    if (isSystem) {
      final maxOrder = await _dbLocCategories.getMaxSystemSortOrder(db);
      return (maxOrder ?? 1000) + 1;
    } else {
      final minOrder = await _dbLocCategories.getMinUserSortOrder(db);
      return (minOrder ?? 0) - 1;
    }
  }

  Future<void> createUserCategory(
    BuildContext context,
    String categoryName,
    String imagePath,
  ) async {
    // Format names
    final formattedName = StringUtils.formatCategoryName(categoryName);
    final formattedDesc = formattedName.replaceAll('Name', 'Desc');

    // Generate UUIDs
    final trnIdName = _uuid.v4();
    final trnIdDesc = _uuid.v4();
    final locCatId = _uuid.v4();

    // Get user language from the current context
    final userLanguage = Localizations.localeOf(context).languageCode;
    // Get next sort order
    final nextSortOrder = await getNextSortOrder(false, null);

    // Generate a color index based on the category name
    final colorIndex =
        categoryName.hashCode.abs() % AppColors.userDefinedColors.length;

    // Save translations with the correct original language
    await _dbLocCategories.saveTranslation(
      trnIdName,
      'trn_$formattedName',
      categoryName,
      userLanguage,
      null,
    );

    await _dbLocCategories.saveTranslation(
      trnIdDesc,
      'trn_$formattedDesc',
      categoryName,
      userLanguage,
      null,
    );

    // Save category with color index
    await _dbLocCategories.insert(
      locCatId,
      formattedName,
      categoryName,
      trnIdName,
      trnIdDesc,
      false,
      imagePath,
      nextSortOrder,
      null,
      colorIndex: colorIndex,
    );
  }

  Future<void> deleteCategory(String uuid) async {
    final db = await DatabaseHelper().database;

    // First, get the category to access its translation IDs
    final List<Map<String, dynamic>> categories = await db.query(
      'loc_categories',
      where: 'uuid = ?',
      whereArgs: [uuid],
    );

    if (categories.isEmpty) {
      return;
    }

    final category = categories.first;
    final String trnIdName = category['trn_id_name'];
    final String trnIdDesc = category['trn_id_desc'];

    // Get all items associated with this category and their translations
    final itemsModel = ItemsModel();
    final items = await itemsModel.getItemsByLocationCategory(uuid);
    final List<String> itemTranslationIds = [];

    // Collect all translation IDs from items
    for (var item in items) {
      if (item['trn_id_name'] != null) {
        itemTranslationIds.add(item['trn_id_name']);
      }
    }

    // Delete all items associated with this category
    for (var item in items) {
      await itemsModel.deleteItem(item['uuid']);
    }

    // Mark all translations (both category and items) as deleted (soft delete for sync)
    if (itemTranslationIds.isNotEmpty) {
      final allTranslationIds = [...itemTranslationIds, trnIdName, trnIdDesc];
      for (final tid in allTranslationIds) {
        await markAsDeleted(db, 'translations', tid);
      }
    } else {
      await markAsDeleted(db, 'translations', trnIdName);
      await markAsDeleted(db, 'translations', trnIdDesc);
    }

    // Finally mark the category itself as deleted (soft delete for sync)
    await markAsDeleted(db, 'loc_categories', uuid);
  }

  Future<void> updateCategory(
    String uuid,
    String newDescription,
    String newImagePath,
    {int? newColorIndex}
  ) async {
    final db = await DatabaseHelper().database;

    // First, get the current category to access its translation IDs and color_index
    final List<Map<String, dynamic>> categories = await db.query(
      'loc_categories',
      where: 'uuid = ?',
      whereArgs: [uuid],
    );

    if (categories.isEmpty) {
      return;
    }

    final category = categories.first;
    final String trnIdName = category['trn_id_name'];
    final String trnIdDesc = category['trn_id_desc'];
    final int? colorIndex = category['color_index']; // Preserve the color_index

    // Format names for the database
    final formattedName = StringUtils.formatCategoryName(newDescription);
    final formattedDesc = formattedName.replaceAll('Name', 'Desc');

    // Get user language
    final userLanguage = Intl.getCurrentLocale().split('_')[0];

    // Create translation map with all language columns
    final translationMap = {
      'name': 'trn_$formattedName',
      'en': newDescription,
      'de': newDescription,
      'fr': newDescription,
      'it': newDescription,
      'es': newDescription,
      'original': userLanguage,
    };

    // Update the name translation
    await db.update(
      'translations',
      addUpdateSyncFields(translationMap),
      where: 'uuid = ?',
      whereArgs: [trnIdName],
    );

    // Update description translation map
    translationMap['name'] = 'trn_$formattedDesc';

    // Update the description translation
    await db.update(
      'translations',
      addUpdateSyncFields(translationMap),
      where: 'uuid = ?',
      whereArgs: [trnIdDesc],
    );

    // Update category while preserving or updating the color_index
    await db.update(
      'loc_categories',
      addUpdateSyncFields({
        'name': formattedName,
        'description': newDescription,
        'image_path': newImagePath,
        'color_index': newColorIndex ?? colorIndex, // Update if provided
      }),
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<void> updateCategoryImage(String uuid, String newImagePath) async {
    final db = await DatabaseHelper().database;
    await db.update(
      'loc_categories',
      addUpdateSyncFields({'image_path': newImagePath}),
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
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
    Database? db,
    int? colorIndex,
  ) async {
    final database = db ?? await DatabaseHelper().database;
    await database.insert(
      'loc_categories',
      addSyncFields({
        'uuid': uuid,
        'name': name,
        'description': description,
        'trn_id_name': trnIdName,
        'trn_id_desc': trnIdDesc,
        'is_system': isSystem ? 1 : 0,
        'image_path': imagePath,
        'sort_order': sortOrder,
        'color_index': colorIndex,
      }),
    );
  }
}

class LocationCategory {
  final String uuid;
  final String name;
  final String description;
  final String trnIdName;
  final String trnIdDesc;
  final bool isSystem;
  final String imagePath;
  final int sortOrder;
  final int? colorIndex;

  LocationCategory({
    required this.uuid,
    required this.name,
    required this.description,
    required this.trnIdName,
    required this.trnIdDesc,
    required this.isSystem,
    required this.imagePath,
    required this.sortOrder,
    this.colorIndex,
  });

  Map<String, dynamic> toMap() {
    return {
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
  }

  factory LocationCategory.fromMap(Map<String, dynamic> map) {
    return LocationCategory(
      uuid: map['uuid'],
      name: map['name'],
      description: map['description'],
      trnIdName: map['trn_id_name'],
      trnIdDesc: map['trn_id_desc'],
      isSystem: map['is_system'] == 1,
      imagePath: map['image_path'],
      sortOrder: map['sort_order'] ?? 1000,
      colorIndex: map['color_index'],
    );
  }

  static Future<List<LocationCategory>> getAllCategories() async {
    final dbLocCategories = DBLocCategories();
    final List<Map<String, dynamic>> result =
        await dbLocCategories.getAllCategories();
    return result.map((map) => LocationCategory.fromMap(map)).toList();
  }
}
