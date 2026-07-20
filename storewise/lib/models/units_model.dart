import 'package:sqflite/sqflite.dart';
import '../database/db_units.dart';

class Unit {
  final String uuid;
  final String name;
  final String trnId;
  final bool isSystem;

  Unit({
    required this.uuid,
    required this.name,
    required this.trnId,
    required this.isSystem,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'name': name,
      'trn_id': trnId,
      'is_system': isSystem ? 1 : 0,
    };
  }

  factory Unit.fromMap(Map<String, dynamic> map) {
    return Unit(
      uuid: map['uuid'],
      name: map['name'],
      trnId: map['trn_id'],
      isSystem: map['is_system'] == 1,
    );
  }
}

class UnitsModel {
  final _dbUnits = DBUnits();

  Future<List<Map<String, dynamic>>> getAllUnits() async {
    return await _dbUnits.getAllUnits();
  }

  Future<void> insertUnit(
    String uuid,
    String name,
    String trnId,
    bool isSystem,
    Database? db,
  ) async {
    await _dbUnits.insertUnit(uuid, name, trnId, isSystem, db);
  }

  Future<void> initializeSystemData(Database db) async {
    // Piece
    await insertUnit(
      'a1b2c3d4-e5f6-47g8-9h0i-j1k2l3m4n5o6',
      'pieceUnit',
      'f1a2b3c4-d5e6-4f67-890a-b1c2d3e4f5a6',
      true,
      db,
    );

    // Milliliter
    await insertUnit(
      'b2c3d4e5-f6g7-48h9-0i1j-k2l3m4n5o6p7',
      'milliliterUnit',
      'e0b7d47f-6391-4e56-8f3b-4d7b85f1a2b3',
      true,
      db,
    );

    // Milligram
    await insertUnit(
      'c3d4e5f6-g7h8-49i0-1j2k-l3m4n5o6p7q8',
      'milligramUnit',
      'b58a1cad-1839-489f-b016-80a4b3f22b5c',
      true,
      db,
    );

    // Gram
    await insertUnit(
      'd4e5f6g7-h8i9-40j1-2k3l-m4n5o6p7q8r9',
      'gramUnit',
      '5fb46847-8808-4e8b-b5b9-66122f073dde',
      true,
      db,
    );

    // Kilogram
    await insertUnit(
      'e5f6g7h8-i9j0-41k2-3l4m-n5o6p7q8r9s0',
      'kilogramUnit',
      '8c7e01b2-ef70-411b-9400-ea71d79e6003',
      true,
      db,
    );

    // Liter
    await insertUnit(
      'f6g7h8i9-j0k1-42l3-4m5n-o6p7q8r9s0t1',
      'literUnit',
      '71dc1dc4-1550-4ef5-8271-a30284db6a7d',
      true,
      db,
    );

    // Package
    await insertUnit(
      'g7h8i9j0-k1l2-43m4-5n6o-p7q8r9s0t1u2',
      'packageUnit',
      'a1b2c3d4-e5f6-4a7b-8c9d-a1b2c3d4e5f6',
      true,
      db,
    );

    // Bottle
    await insertUnit(
      'd55d1f0e-a074-43d3-8bb3-51347b4a45e7',
      'bottleUnit',
      'aa4aa22a-2dd1-4f9d-9cc7-f9b03b0af3e6',
      true,
      db,
    );

    // Box
    await insertUnit(
      'bbd89dc6-cad8-419d-8a73-51cde405df3c',
      'boxUnit',
      'f568323a-b38f-40f2-bd63-eafac86fcfce',
      true,
      db,
    );

    // Tin
    await insertUnit(
      'c9e8d7f6-b5a4-4321-9876-543210fedcba',
      'tinUnit',
      'b4c5d6e7-f809-4bcb-1213-141516171819',
      true,
      db,
    );

    // Jar
    await insertUnit(
      'd8f7e6c5-a4b3-4321-8765-432109fedcba',
      'jarUnit',
      '12345678-9012-4cde-f123-456789abcdef',
      true,
      db,
    );

    // Bag
    await insertUnit(
      'e7f6d5c4-b3a2-4321-7654-321098fedcba',
      'bagUnit',
      '23456789-0123-4def-0123-56789abcdef0',
      true,
      db,
    );

    // portion
    await insertUnit(
      'c4bba078-cb5b-4a4a-a4be-ed5bc459a22f',
      'portionUnit',
      '3fe67aba-7dd9-42fc-99aa-9bbbb588adda',
      true,
      db,
    );

    // Tube
    await insertUnit(
      'd7e9a4c2-1b33-4b9a-9f7a-7f8c3be2a5d1',
      'tubeUnit',
      '4de2b0a1-2f6e-4a39-8c77-31f6e7db0b6a',
      true,
      db,
    );
  }
}
