import 'package:sqflite/sqflite.dart';
import '../database/db_items.dart';
import 'package:uuid/uuid.dart';
import 'translations_model.dart';
import '../database/database_helper.dart';
import 'package:flutter/foundation.dart';
import '../utils/name_converter.dart';
import '../services/notification_service.dart';

class ItemsModel extends ChangeNotifier {
  static final ItemsModel _instance = ItemsModel._internal();
  factory ItemsModel() => _instance;
  ItemsModel._internal();

  final _dbItems = DBItems();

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
    await _dbItems.insertItem(
      uuid,
      name,
      quantity,
      unitId,
      expDate,
      itemCatId,
      trnId,
      locId,
      locCatId,
      packQtty,
      packUnitId,
      locSpecId,
      imagePath,
      barcode,
      suggestedCount,
      isSystem,
      database: database,
      colorIndex: colorIndex,
    );

    // Schedule reminders if expiration date is provided
    if (expDate != null) {
      final parsed = DateTime.tryParse(expDate);
      if (parsed != null) {
        await NotificationService().scheduleAllRemindersForItem(
          itemUuid: uuid,
          expirationDate: parsed,
          itemName: name,
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> searchItems(
    String query,
    String locale,
    String? locCatId,
  ) async {
    if (query.isEmpty) {
      return [];
    }
    return await _dbItems.searchItems(query, locale, locCatId);
  }

  Future<void> initializeSystemData(Database db) async {
    // Sugar
    await insertItem(
      'b4866f02-4eb0-45a4-90c5-c5f34719e70b',
      'sugarItem',
      0,
      null,
      null,
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3',
      '12345678-90ab-4cde-8f01-234567890abc',
      null,
      null,
      null,
      null,
      null,
      'assets/items/sugarItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    // Flour
    await insertItem(
      '5e083688-dfcc-4146-a1c7-36d4ab06e6ea', // uuid
      'flourItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '23456789-0abc-4def-8f12-34567890abcd', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/flourItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Salt
    await insertItem(
      '9f70bff1-a02d-409b-a88f-cac0fa53dddb', // uuid
      'saltItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '34567890-1bcd-4ef0-8f23-4567890abcde', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/saltItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Rice
    await insertItem(
      'd325a6b8-256b-4bbf-993d-da1cc6fb53c7', // uuid
      'riceItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '45678901-2cde-4f01-8f34-567890abcdef', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/riceItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Noodles
    await insertItem(
      'f44783a4-b358-43d6-9df3-b70d7bfb2f40', // uuid
      'noodleItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '56789012-3def-4f12-8f45-67890abcdef0', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/noodleItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Potatoes
    await insertItem(
      'a7d543f8-2d99-429e-81b7-7b743abb7ddb', // uuid
      'potatoeItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '67890123-4ef0-4f23-8f56-7890abcdef12', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/potatoeItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Cereals
    await insertItem(
      '1fc80e89-8a27-4558-95ee-a0b1c1fa0290', // uuid
      'cerealsItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3b4c5d6-7e8f-9012-4c5d-6e7f8091a2b3', // itemCatId
      '78901234-5f01-4f34-8f67-890abcdef123', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/cerealsItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    //Water
    await insertItem(
      '3d4e5f67-890a-4bcd-ef12-34567890abcd',
      'waterItem',
      0,
      null,
      null,
      'f9c7d0a4-2b67-41a2-9a7c-5d3e8f2b1c4d',
      '89012345-6f12-4f45-8f78-901bcdef2345',
      null,
      null,
      null,
      null,
      null,
      'assets/items/waterItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    // Juice
    await insertItem(
      'dbccc651-a30b-4e5a-a15e-5a64e189a93d', // uuid
      'juiceItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'f9c7d0a4-2b67-41a2-9a7c-5d3e8f2b1c4d', // itemCatId
      '90123456-7f23-4f56-8f89-012cdef34567', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/juiceItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Soft Drink
    await insertItem(
      'eb687394-4793-45e3-9b92-a4a7c1d70b67', // uuid
      'softdrinkItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'f9c7d0a4-2b67-41a2-9a7c-5d3e8f2b1c4d', // itemCatId
      '01234567-8f34-4f67-8f90-123def456789', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/softdrinkItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Alcohol
    await insertItem(
      '94554bd3-2fe2-4da6-9f1c-6524e4026b67', // uuid
      'alcoholItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'f9c7d0a4-2b67-41a2-9a7c-5d3e8f2b1c4d', // itemCatId
      '12345678-9f45-4f78-8fa1-234ef56789ab', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/alcoholItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Coffee
    await insertItem(
      'f9e8e6a8-0844-4f59-b6b2-f038ec683166', // uuid
      'coffeeItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a7b8c9d0-1e2f-4a3b-8c9d-0e1f2a3b4c5d', // itemCatId
      '23456789-af56-4f89-8fb2-345ef6789abc', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/coffeeItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Tea
    await insertItem(
      'b04ad6be-2ff0-4754-9adb-77328b792910', // uuid
      'teaItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a7b8c9d0-1e2f-4a3b-8c9d-0e1f2a3b4c5d', // itemCatId
      '34567890-bf67-4f90-8fc3-456ef789abcd', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/teaItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Salad
    await insertItem(
      '9fce05e6-bba5-4668-8f69-f3d27bc44da6', // uuid
      'saladItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '45678901-cf78-4fa1-8fd4-567ef89abcde', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/saladItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Cucumber
    await insertItem(
      'c98ee3f4-e776-4d09-8f18-7dca0e765ff3', // uuid
      'cucumberItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '56789012-df89-4fb2-8fe5-678f89abcde0', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/cucumberItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Tomato
    await insertItem(
      '06033977-1ef3-45fa-aceb-12e87d6458b8', // uuid
      'tomatoItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '67890123-ef90-4fc3-8ff6-789f90abcde1', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/tomatoItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Paprika
    await insertItem(
      'cba5d0da-03cb-4ff8-b437-b1ebdd9a58dc', // uuid
      'paprikaItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '78901234-f0a1-4fd4-8f07-89af01abcde2', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/paprikaItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Onion
    await insertItem(
      '2f3e4d5c-6b7a-4890-1234-567890abcdef', // uuid
      'onionItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '5a3a8f0a-8d7f-4b64-9b3b-9d7d36e4c0f1', // trnId (distinct from item uuid)
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/onionItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Apple
    await insertItem(
      'f8c1453c-e4e0-4705-927e-9bfb103fce02', // uuid
      'appleItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '89012345-01b2-4fe5-8f18-9abf12abcde3', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/appleItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Orange
    await insertItem(
      '146a90c4-3f4c-4f09-91b3-d14318051d9e', // uuid
      'orangeItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '90123456-12c3-4ff6-8f29-0bcf23abcde4', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/orangeItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Cherry
    await insertItem(
      'd5c574ad-f73a-45be-937a-362cc9308ea6', // uuid
      'cherryItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '5e139064-59c7-4edb-a101-c4a3791cd044', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/cherryItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Peach
    await insertItem(
      '401f6ff8-a1c2-431d-8dec-d277d6e8975e', // uuid
      'peachItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '12345678-34e5-5018-8f4b-2def45abcde6', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/peachItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Blueberry
    await insertItem(
      'd2fe2d0a-9146-4cbb-8d8d-09ec55025d7b', // uuid
      'blueberryItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '23456789-45f6-5029-8f5c-3ef056abcde7', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/blueberryItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Strawberry
    await insertItem(
      '127a5bf4-d9da-4bd0-bf01-77fe54e206b1', // uuid
      'strawberryItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '34567890-56a7-503a-8f6d-4f1072abcde8', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/strawberryItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Lemon
    await insertItem(
      '472890ac-8620-45be-91f8-61a819978bb8', // uuid
      'lemonItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '45678901-67b8-504b-8f7e-5f2183abcde9', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/lemonItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Lime
    await insertItem(
      '8f9e0d1c-2b3a-4c5d-6e7f-8a9b0c1d2e3f', // uuid
      'limeItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '7c9a1b2d-3e4f-4a56-8b7c-1d2e3f4a5b6c', // trnId (distinct from item uuid)
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/limeItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Grape
    await insertItem(
      'p5o4n3m2-l1k0-4j9i-8h7g-f6e5d4c3b2a1', // uuid
      'grapeItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      'a1b2c3d4-5678-49ab-9cde-0f1a2b3c4d5e', // trnId (distinct from item uuid)
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/grapeItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Pear
    await insertItem(
      'q6p5o4n3-m2l1-4k0j-9i8h-g7f6e5d4c3b2', // uuid
      'pearItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      'd6e5f4a3-b2c1-4d0e-9f8a-7b6c5d4e3f2a', // trnId (distinct from item uuid)
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/pearItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Plum
    await insertItem(
      'r7q6p5o4-n3m2-4l1k-0j9i-h8g7f6e5d4c3', // uuid
      'plumItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      'e1f2a3b4-c5d6-47e8-9f01-2a3b4c5d6e7f', // trnId (distinct from item uuid)
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/plumItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Peas
    await insertItem(
      'a098aa2d-5872-4bf0-8f69-0e74d6f1b434', // uuid
      'peasItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '56789012-78c9-505c-8f8f-6f3284abcdea', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/peasItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Carrot
    await insertItem(
      'cf2c2d78-fdc5-4c0a-9252-44dfa8e55544', // uuid
      'carrotItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3', // itemCatId
      '67890123-89da-506d-8f90-7f4385abcdeb', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/carrotItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    // Milk
    await insertItem(
      '2977713e-ee69-4a44-9fc3-0a742a8d0a90', // uuid
      'milkItem', // name
      0, // quantity
      null, // unitId
      null, // expDate
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e', // itemCatId
      '78901234-9aeb-507e-8fa1-8f5486abcdec', // trnId
      null, // locId
      null, // locCatId
      null, // packQtty
      null, // packUnitId
      null, // locSpecId
      'assets/items/milkItem_icon.png', // imagePath
      null, // barcode
      0, // suggestedCount
      true, // isSystem
      database: db,
    );

    await insertItem(
      '6b55a43c-219f-4180-afff-3f058ccc3f9b',
      'yoghurtItem',
      0,
      null,
      null,
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e',
      '89012345-abcd-508f-8fb2-9f6587abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/yoghurtItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'd557b7fd-78b0-4566-b3df-141b2cf656fe',
      'cheeseItem',
      0,
      null,
      null,
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e',
      '90123456-bcde-5090-8fc3-0f7688abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/cheeseItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '5d59fdc0-b0bf-48b9-9917-615f35197436',
      'butterItem',
      0,
      null,
      null,
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e',
      '01234567-cdef-50a1-8fd4-1f8799abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/butterItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '52e09500-de45-4fc5-a979-ef9cc5e0b19d',
      'eggsItem',
      0,
      null,
      null,
      'a3d8c5f7-64e0-40ab-9d3f-893c3e8b1a0e',
      '12345678-def0-50b2-8fe5-2f98a0abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/eggsItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '3bcf0583-6749-472f-b632-674bcd0e0b1d',
      'beefItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '23456789-ef01-50c3-8ff6-3f09b1abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/beefItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '8e4be316-8147-433a-8ada-453e96f057f6',
      'porkItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '34567890-f012-50d4-8f07-4f1ab2abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/porkItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '86302442-8287-4062-b8f4-f2de8bbfaa74',
      'vealItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '45678901-0012-50e5-8f18-5f2bc3abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/vealItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '6ea27d64-82d9-4ec6-b665-6e280c61c0df',
      'chickenItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '56789012-1123-50f6-8f29-6f3cd4abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/chickenItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'f0fda21b-1cbe-4eb1-9f9e-1391a82ba828',
      'fishItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '67890123-2234-5107-8f3a-7f4de5abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/fishItem_icon.png',
      null,
      0,
      true,
      database: db,
    );
    await insertItem(
      'fe54da45-c23e-45ed-aa6d-b202e7b832e5',
      'meatItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '78901234-3345-5118-8f4b-8f5ef6abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/meatItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'bd45df84-1618-4e0a-bc7e-bc0af287ee94',
      'salamiItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '89012345-4456-5129-8f5c-9f6ef7abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/salamiItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'd3d9124d-13a3-4187-9207-5b7af2df81c5',
      'sausagesItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '90123456-5567-5140-8f6d-af7ef8abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/sausagesItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '14da1950-2b14-4d73-94d1-01e2ab2ab9c6',
      'breadItem',
      0,
      null,
      null,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      '01234567-6678-5151-8f7e-bf8ef9abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/breadItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'ee5e848a-c3b7-4a13-b9a0-b8ecccf1b8ab',
      'toastItem',
      0,
      null,
      null,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      '12345678-7789-5162-8f8f-cf9f0aabcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/toastItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'b4060d34-c5f7-45b7-9ea4-d6266ca89c93',
      'breadrollItem',
      0,
      null,
      null,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      '23456789-889a-5173-8f90-d0a1b2abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/breadrollItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '21256506-8596-4726-8921-d4f83b1e595f',
      'cakeItem',
      0,
      null,
      null,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      '34567890-99ab-5184-8fa1-e1b2c3abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/cakeItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '77f60533-7a03-41c6-98d3-8f293d5c3328',
      'cookiesItem',
      0,
      null,
      null,
      'd3551f2e-2f9a-4a20-9b76-881b7331bb23',
      '45678901-aabb-5195-8fb2-f2c3d4abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/cookiesItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'de52f176-38c9-4aea-9345-ee1a78b060c8',
      'chipsItem',
      0,
      null,
      null,
      'a2e7c4d1-9b6a-4e3d-bb5f-3c4d5e6f7089',
      '56789012-bbcc-51a6-8fc3-03d4e5abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/chipsItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '940f236f-86fe-4a37-80c0-8cccfa94e0f7',
      'chocoItem',
      0,
      null,
      null,
      'a2e7c4d1-9b6a-4e3d-bb5f-3c4d5e6f7089',
      '67890123-ccdd-51b7-8fd4-14e5f6abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/chocoItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'a701bd9c-ca5b-4a9f-b6ab-5497d1cefeb9',
      'gumItem',
      0,
      null,
      null,
      'a2e7c4d1-9b6a-4e3d-bb5f-3c4d5e6f7089',
      '78901234-ddee-51c8-8fe5-25f6a7abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/gumItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '827d545f-b900-4ad0-909f-71e2a8792baf',
      'nutsItem',
      0,
      null,
      null,
      'a2e7c4d1-9b6a-4e3d-bb5f-3c4d5e6f7089',
      '89012345-eeff-51d9-8ff6-36f7b8abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/nutsItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'cb32136f-4447-4eb8-8049-601774dfecaa',
      'pepperItem',
      0,
      null,
      null,
      'c3f8e2a5-5a4c-4e9f-86b8-2d1e4f5a6b7c',
      '90123456-ff00-51ea-8f07-47f8c9abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/pepperItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '389363c9-d747-4945-a685-18b93b36462e',
      'curryItem',
      0,
      null,
      null,
      'c3f8e2a5-5a4c-4e9f-86b8-2d1e4f5a6b7c',
      '01234567-0011-51fb-8f18-58f9d0abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/curryItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '639f50d9-a1b2-4cfe-9620-c0e9beaa2d27',
      'spiceItem',
      0,
      null,
      null,
      'c3f8e2a5-5a4c-4e9f-86b8-2d1e4f5a6b7c',
      '12345678-1122-520c-8f29-69f0e1abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/spiceItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'b2b012c1-bc45-404f-9400-f51125c0c545',
      'garlicItem',
      0,
      null,
      null,
      'c3f8e2a5-5a4c-4e9f-86b8-2d1e4f5a6b7c',
      '23456789-2233-521d-8f3a-7af1f2abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/garlicItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'e2c6de8c-4795-4aaf-aa66-991a12c53f70',
      'cleaningItem',
      0,
      null,
      null,
      'd4e9f3b2-7a8c-4e1f-b5d2-9c7a8e6b3d4f',
      '34567890-3344-522e-8f4b-8bf2f3abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/cleaningItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'fe5b74dd-28aa-4c46-9247-2118499658c6',
      'soapItem',
      0,
      null,
      null,
      'd4e9f3b2-7a8c-4e1f-b5d2-9c7a8e6b3d4f',
      '45678901-4455-523f-8f5c-9cf3f4abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/soapItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '591c0ae9-2fa9-4da7-95b3-38ba44af09eb',
      'kitchenrollItem',
      0,
      null,
      null,
      'f6a1b2c3-9d8e-4f3a-b1c2-d3e4f5a6b7c8',
      '56789012-5566-5250-8f6d-0df4f5abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/kitchenrollItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'ee30625f-8f43-411c-8d35-727be0eac934',
      'alufoilItem',
      0,
      null,
      null,
      'f6a1b2c3-9d8e-4f3a-b1c2-d3e4f5a6b7c8',
      '67890123-6677-5261-8f7e-1ef5f6abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/alufoilItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'adb69563-7546-48b3-a1be-7e9c87725106',
      'garbagebagItem',
      0,
      null,
      null,
      'f6a1b2c3-9d8e-4f3a-b1c2-d3e4f5a6b7c8',
      '78901234-7788-5272-8f8f-2ff6f7abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/garbagebagItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'ec9e7be7-b79d-4bf9-a02d-03a7ec7eca27',
      'petsItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '89012345-8899-5283-8f90-30f7f8abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/petsItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '57911a5e-31d4-449a-af56-fedd8612b27e',
      'wetdogfoodItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '90123456-99aa-5294-8fa1-41f8f9abcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/wetdogfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'a22a15a9-fe94-44a1-bbbd-588a5640888f',
      'wetcatfoodItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '01234567-abbc-52a5-8fb2-52f0fababcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/wetcatfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '3dde0cdc-b13d-499f-9584-e9c6081961ba',
      'fishfoodItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '12345678-abcd-52b6-8fc3-63f1fabbcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/fishfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '02450aae-4f40-4518-a4e6-8a619bfae5bd',
      'drydogfoodItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '23456789-bcde-52c7-8fd4-74f2facebcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/drydogfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '7785fb2f-4c50-421b-ae64-e480cb3d208a',
      'drycatfoodItem',
      0,
      null,
      null,
      'e5f0a4c3-8b7c-4d2e-a5f3-1d2e3f4a5b6c',
      '34567890-cdef-52d8-8fe5-85f3fbacebcdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/drycatfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'df2f1d8e-b2b8-4700-91fd-b624eee09d2b',
      'ketchupItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '45678901-def0-52e9-8ff6-96f4fcabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/ketchupItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '03876a32-147d-413d-ae89-019eb46da024',
      'garlicsauceItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '56789012-ef01-52fa-8f07-a7f5fdbabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/garlicsauceItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'bd11c158-d3da-429e-ba83-100b22d20eff',
      'mustardItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '67890123-ff02-530b-8f18-b8f6fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/mustardItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'e5ec0d0e-4c84-4e77-8ca4-63b15e398a17',
      'mayoItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '78901234-0103-531c-8f29-c9f7fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/mayoItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '28b06217-3b78-4722-a8af-1d51845df3e1',
      'oilItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '89012345-1204-532d-8f3a-daf8fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/oilItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'e3c9b522-2b1b-4034-85b9-d77bfbce66be',
      'vinegarItem',
      0,
      null,
      null,
      'b8c9d0e1-2f3a-4b5c-9d0e-1f2a3b4c5d6e',
      '90123456-2305-533e-8f4b-ebf9fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/vinegarItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'fe8b5b1e-1720-49e1-9ad5-85c2e70f8510',
      'medicineItem',
      0,
      null,
      null,
      'c9d0e1f2-3a4b-5c6d-0e1f-2a3b4c5d6e7f',
      '01234567-3406-534f-8f5c-fb0afedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/medicineItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'cbdf6c82-9b6b-422d-a5c4-06a1bfdc29a3',
      'babyItem',
      0,
      null,
      null,
      'c9d0e1f2-3a4b-5c6d-0e1f-2a3b4c5d6e7f',
      '12345678-4507-5360-8f6d-0c1bfedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/babyItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '3138f741-31fa-4213-b3ac-93e30ad34e69',
      'diaperItem',
      0,
      null,
      null,
      'c9d0e1f2-3a4b-5c6d-0e1f-2a3b4c5d6e7f',
      '23456789-5608-5371-8f7e-1d2cfedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/diaperItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '49ef9c5e-335f-4b33-8c04-2f4ad6ceadac',
      'knitItem',
      0,
      null,
      null,
      'c9d0e1f2-3a4b-5c6d-0e1f-2a3b4c5d6e7f',
      '34567890-6709-5382-8f8f-2e3dfedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/knitItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'ca73152e-0e46-461f-b3e8-ebc22913a211',
      'marmeladeItem',
      0,
      null,
      null,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      '45678901-7810-5393-8f90-3feefedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/marmeladeItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '2748faa1-958b-484d-b826-659888038c6e',
      'stewItem',
      0,
      null,
      null,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      '56789012-8911-53a4-8fa1-4f5ffedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/stewItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'fe39806f-e31a-434e-8590-4f9e557117b0',
      'cornItem',
      0,
      null,
      null,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      '67890123-9a12-53b5-8fb2-5f60fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/cornItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'b817ac3c-450e-4ea0-85a8-41c7539973bd',
      'beansItem',
      0,
      null,
      null,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      '78901234-ab23-53c6-8fc3-6f71fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/beansItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '5b4a60a3-d321-48eb-ab54-c0474abede68',
      'soupItem',
      0,
      null,
      null,
      'e1f2a3b4-5c6d-7e8f-2a3b-4c5d6e7f8091',
      '89012345-bc34-53d7-8fd4-7f82fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/soupItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'd95df11b-c237-4edc-88b9-aeb46d6a0751',
      'prepItem',
      0,
      null,
      null,
      'f2a3b4c5-6d7e-8f90-3b4c-5d6e7f8091a2',
      '90123456-cd45-53e8-8fe5-8f93fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/prepItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '2ad96240-6dec-4727-94d7-8b0feac6138b',
      'specialfoodItem',
      0,
      null,
      null,
      'b4c5d6e7-8f90-1234-5d6e-7f8091a2b3c4',
      '01234567-de56-53f9-8ff6-9fa4fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/specialfoodItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'c4055800-5cbd-49fe-8d77-0fbdb0a7170f',
      'bakingpowderItem',
      0,
      null,
      null,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      '12345678-ef67-540a-9007-0fb5fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/bakingpowderItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '21f5e206-c3be-4cbe-bfcf-1540dfd79e08',
      'vanillasugarItem',
      0,
      null,
      null,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      '23456789-f078-541b-9008-1fc6fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/vanillasugarItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '6c08b3be-6999-4163-a8c3-f238cf8a4ef9',
      'vanillaItem',
      0,
      null,
      null,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      '34567890-0079-542c-9009-2fd7fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/vanillaItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'd2f05f03-f7ec-4726-ab80-aebb35f0dbc1',
      'candiedorangeItem',
      0,
      null,
      null,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      '45678901-118a-543d-900a-3fe8fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/candiedorangeItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'a32f2dec-9239-44d1-b6ef-670aa00c33ec',
      'pizzaItem',
      0,
      null,
      null,
      'f2a3b4c5-6d7e-8f90-3b4c-5d6e7f8091a2',
      '56789012-229b-544e-900b-4fe9fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/pizzaItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      '701cd148-4e54-4031-9a59-ec2c65d9da71',
      'ramenItem',
      0,
      null,
      null,
      'f2a3b4c5-6d7e-8f90-3b4c-5d6e7f8091a2',
      '67890123-33ac-545f-900c-5ffa0fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/ramenItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'bd4891ac-56a9-48ee-933e-67a30de897a0',
      'hamItem',
      0,
      null,
      null,
      'bd5c8d7a-7b94-4d5b-b182-6e9a8f3a8b6f',
      '78901234-44bd-5470-900d-60fb1fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/hamItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'd5045eb1-59ec-42f8-b3fe-37e6fd18f860',
      'yeastItem',
      0,
      null,
      null,
      'c5d6e7f8-90ab-2345-6e7f-8091a2b3c4d5',
      '89012345-55ce-5481-900e-71fc2fedabecdef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/yeastItem_icon.png',
      null,
      0,
      true,
      database: db,
    );

    await insertItem(
      'e644cb03-6819-49ad-825a-78f0f25bdd36',
      'bananaItem',
      0,
      null,
      null,
      'e4fbc2e0-3a1f-4e0a-b2d4-dfb81c1efde3',
      'eaac073e-443d-465e-a99a-47d1617298ef',
      null,
      null,
      null,
      null,
      null,
      'assets/items/bananaItem_icon.png',
      null,
      0,
      true,
      database: db,
    );
  }

  Future<Map<String, dynamic>> createUserItem(
    String name,
    String? locCatId,
    String locale,
    String? imagePath,
    String? itemCatId,
    int? colorIndex,
  ) async {
    // Generate a base name for the translation using the NameConverter
    final baseName = NameConverter.convertToItemName(name);
    final translationName = 'trn_${baseName}';

    // First create the translation
    final trnId = const Uuid().v4();

    final translationModel = TranslationsModel();
    try {
      await translationModel.insertTranslation(
        trnId,
        translationName,
        false,
        name,
        name,
        name,
        name,
        name,
        locale, // Use the provided locale as the original language
        false,
        null,
      );
    } catch (e) {
      rethrow;
    }

    // Then create the item
    final uuid = const Uuid().v4();

    try {
      await insertItem(
        uuid,
        baseName,
        1,
        null,
        null,
        itemCatId,
        trnId,
        null,
        locCatId,
        null,
        null,
        null,
        imagePath,
        null,
        1,
        false, // isSystem = false for user items
        colorIndex: colorIndex ?? 0, // Ensure color index is set for user items
      );

      // Notify listeners after item creation
      notifyListeners();
    } catch (e) {
      rethrow;
    }
    final created = await getItem(uuid);
    return created ?? {
      'uuid': uuid,
      'name': baseName,
      'loc_cat_id': locCatId,
      'image_path': imagePath,
      'item_cat_id': itemCatId,
      'color_index': colorIndex ?? 0,
      'trn_id': trnId,
    };
  }

  Future<void> incrementSuggestedCount(String uuid) async {
    await _dbItems.incrementSuggestedCount(uuid);
  }

  Future<List<Map<String, dynamic>>> getItemsByLocationCategory(
    String locCatId,
  ) async {
    return await _dbItems.getItemsByLocationCategory(locCatId);
  }

  Future<List<Map<String, dynamic>>> getItemsByLocationCategoryJoined(
    String locCatId,
    String locale,
  ) async {
    return await _dbItems.getItemsByLocationCategoryJoined(locCatId, locale);
  }

  Future<void> deleteItem(String uuid) async {
    await _dbItems.deleteItem(uuid);
    await NotificationService().cancelAllRemindersForItem(uuid);
    notifyListeners();
  }

  Future<void> restoreDeletedItem(String uuid) async {
    await _dbItems.restoreDeletedItem(uuid);
  }

  Future<void> updateItem(
    String uuid,
    String name,
    String? imagePath,
    String? locCatId, {
    double? quantity,
    String? unitId,
    String? expirationDate,
    int? colorIndex,
  }) async {
    // No need to convert name again as it's already converted in updateItemWithTranslation
    // Read existing to manage notifications
    final existing = await getItem(uuid);

    await _dbItems.updateItem(
      uuid,
      name,
      imagePath,
      locCatId,
      quantity: quantity,
      unitId: unitId,
      expirationDate: expirationDate,
      colorIndex: colorIndex,
    );

    // Notify listeners after update
    notifyListeners();

    // Update notifications based on expiration date change
    try {
      final oldExp = existing?['exp_date'] as String?;
      final newExp = expirationDate ?? oldExp;

      if (oldExp != null) {
        await NotificationService().cancelAllRemindersForItem(uuid);
      }
      if (newExp != null) {
        final parsed = DateTime.tryParse(newExp);
        if (parsed != null) {
          await NotificationService().scheduleAllRemindersForItem(
            itemUuid: uuid,
            expirationDate: parsed,
            itemName: name,
          );
        }
      }
    } catch (_) {
      // ignore notification errors silently
    }
  }

  Future<Map<String, dynamic>?> getItem(String uuid) async {
    final db = await DatabaseHelper().database;
    final List<Map<String, dynamic>> results = await db.query(
      'items',
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<void> updateItemWithTranslation(
    String uuid,
    String newName,
    String? imagePath,
    String locCatId, {
    double? quantity,
    String? unitId,
    String? expirationDate,
    String? locale,
    int? colorIndex,
  }) async {
    // Get the current item to access its translation ID
    final item = await getItem(uuid);
    if (item == null) {
      return;
    }

    // Convert name to base format using NameConverter
    final baseName = NameConverter.convertToItemName(newName);
    final translationName = 'trn_$baseName';

    // Update the translation first
    if (item['trn_id'] != null && locale != null) {
      final translationsModel = TranslationsModel();
      await translationsModel.updateTranslation(
        item['trn_id'],
        newName,
        locale,
      );

      // Update the translation name field and original language
      final db = await DatabaseHelper().database;
      await db.update(
        'translations',
        {
          'name': translationName,
          'original': locale,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
          'version': ((item['version'] as int?) ?? 1) + 1,
          'sync_status': 'pending',
        },
        where: 'uuid = ?',
        whereArgs: [item['trn_id']],
      );
    }

    // Then update the item with the converted base name
    await updateItem(
      uuid,
      baseName,
      imagePath,
      locCatId,
      quantity: quantity,
      unitId: unitId,
      expirationDate: expirationDate,
      colorIndex: colorIndex,
    );

    // Notify listeners after all updates are complete
    notifyListeners();
  }

  // Add more item-related business logic here
  // For example:
  // - getItemDetails
  // - createNewItem
  // - updateItem
  // - etc.
}
