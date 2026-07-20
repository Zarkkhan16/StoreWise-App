import 'package:sqflite/sqflite.dart';
import '../database/db_item_categories.dart';

class ItemCategory {
  final String uuid;
  final String name;
  final bool isSystem;
  final String trnId;

  ItemCategory({
    required this.uuid,
    required this.name,
    required this.isSystem,
    required this.trnId,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'name': name,
      'is_system': isSystem ? 1 : 0,
      'trn_id': trnId,
    };
  }

  factory ItemCategory.fromMap(Map<String, dynamic> map) {
    return ItemCategory(
      uuid: map['uuid'],
      name: map['name'],
      isSystem: map['is_system'] == 1,
      trnId: map['trn_id'],
    );
  }
}

class ItemCategoriesModel {
  final _dbItemCategories = DBItemCategories();

  Future<void> initializeSystemData(Database db) async {
    // Food categories
    await _dbItemCategories.insertItemCategory(
      db,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      'breadItemCat',
      true,
      'c7e8f9a1-2b3c-4d5e-8f7a-6b9c1d2e3f40',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e',
      'milkItemCat',
      true,
      'b8c9d0e1-3f2b-4a1e-9c7d-5f6b2a3d8e91',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3',
      'veggieItemCat',
      true,
      'd1e2f3a4-5b6c-4d8e-9f10-1a2b3c4d5e6f',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      'meatItemCat',
      true,
      'e2f3a4b5-6c7d-4e9f-10a1-2b3c4d5e6f70',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'f9c7d0a4-2b67-41a2-9a7c-5d3e8f2b1c4d',
      'drinksItemCat',
      true,
      'f3a4b5c6-7d8e-4f10-1a2b-3c4d5e6f7081',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'a2e7c4d1-9b6a-4e3d-bb5f-3c4d5e6f7089',
      'snacksItemCat',
      true,
      'a4b5c6d7-8e9f-411a-2b3c-4d5e6f708192',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'c3f8e2a5-5a4c-4e9f-86b8-2d1e4f5a6b7c',
      'spicesItemCat',
      true,
      'b5c6d7e8-9f10-412b-3c4d-5e6f708192a3',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'd4e9f3b2-7a8c-4e1f-b5d2-9c7a8e6b3d4f',
      'cleaningItemCat',
      true,
      'c6d7e8f9-10a1-4b3c-4d5e-6f708192a3b4',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      'petsItemCat',
      true,
      'd7e8f910-a1b2-4c3d-e5f6-7890abcde123',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'f6a1b2c3-9d8e-4f3a-b1c2-d3e4f5a6b7c8',
      'nonfoodItemCat',
      true,
      'e8f910a1-b2c3-4d5e-f678-90abcdef1234',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'a7b8c9d0-1e2f-4a3b-8c9d-0e1f2a3b4c5d',
      'coffeeItemCat',
      true,
      'f910a1b2-c3d4-4e5f-7890-abcdef123456',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      'seasoningItemCat',
      true,
      '0910a1b2-c3d4-4f5e-7890-abcdef654321',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'c9d0e1f2-3a4b-5c6d-0e1f-2a3b4c5d6e7f',
      'medicineItemCat',
      true,
      '1a2b3c4d-5e6f-4121-92a3-b4c5d6e7f809',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'd0e1f2a3-4b5c-6d7e-1f2a-3b4c5d6e7f80',
      'babyItemCat',
      true,
      '2b3c4d5e-6f70-4232-a3b4-c5d6e7f80910',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      'cannedItemCat',
      true,
      '3c4d5e6f-7081-4343-b4c5-d6e7f8091011',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'f2a3b4c5-6d7e-8f90-3b4c-5d6e7f8091a2',
      'preparedItemCat',
      true,
      '4d5e6f70-8192-4454-c5d6-e7f809101112',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3',
      'stapleItemCat',
      true,
      '5e6f7081-92a3-4565-d6e7-f80910111213',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'b4c5d6e7-8f90-1234-5d6e-7f8091a2b3c4',
      'specialItemCat',
      true,
      '6f708192-a3b4-4676-e7f8-091011121314',
    );

    await _dbItemCategories.insertItemCategory(
      db,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      'bakeItemCat',
      true,
      '708192a3-b4c5-4787-f809-101112131415',
    );
  }

  Future<List<ItemCategory>> getAllItemCategories() async {
    final categories = await _dbItemCategories.getAllItemCategories();
    return categories.map((map) => ItemCategory.fromMap(map)).toList();
  }

  Future<List<ItemCategory>> getDeletedItemCategories() async {
    final categories = await _dbItemCategories.getDeletedItemCategories();
    return categories.map((map) => ItemCategory.fromMap(map)).toList();
  }

  Future<void> deleteItemCategory(String uuid) async {
    await _dbItemCategories.deleteItemCategory(uuid);
  }

  Future<void> restoreItemCategory(String uuid) async {
    await _dbItemCategories.restoreItemCategory(uuid);
  }

  Future<void> createUserCategory(
    String uuid,
    String name,
    String trnId,
  ) async {
    await _dbItemCategories.addItemCategory(uuid, name, false, trnId);
  }
}
