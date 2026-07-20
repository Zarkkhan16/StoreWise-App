import 'package:sqflite/sqflite.dart';
import '../database/db_loc_attributes.dart';

class LocationAttribute {
  final String uuid;
  final String name;
  final bool isSystem;
  final String trnId;

  LocationAttribute({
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

  factory LocationAttribute.fromMap(Map<String, dynamic> map) {
    return LocationAttribute(
      uuid: map['uuid'],
      name: map['name'],
      isSystem: map['is_system'] == 1,
      trnId: map['trn_id'],
    );
  }
}

class LocationAttributesModel {
  final _dbLocAttributes = DBLocAttributes();

  Future<void> initializeSystemData(Database db) async {
    // Position attributes
    await _dbLocAttributes.insertLocAttribute(
      'c1234567-89ab-4cde-f012-3456789abcde',
      'topLocAttr',
      true,
      'c5d6e7f8-0910-4cdc-1314-151617181920',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'd2345678-9abc-4def-0123-456789abcdef',
      'bottomLocAttr',
      true,
      'd6e7f809-1011-4ded-1415-161718192021',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'e3456789-abcd-4ef0-1234-56789abcdef0',
      'rightLocAttr',
      true,
      'e7f80910-1112-4efe-1516-171819202122',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'f456789a-bcde-4f01-2345-6789abcdef01',
      'leftLocAttr',
      true,
      'f8091011-1213-4fff-1617-181920212223',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'a56789ab-cdef-4f12-3456-789abcdef012',
      'backLocAttr',
      true,
      '09101112-1314-5001-1718-192021222324',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'b6789abc-def0-4f23-4567-89abcdef0123',
      'middleLocAttr',
      true,
      '10111213-1415-5112-1617-202122232425',
      database: db,
    );

    await _dbLocAttributes.insertLocAttribute(
      'c789abcd-ef01-4f34-5678-9abcdef01234',
      'frontLocAttr',
      true,
      '11121314-1516-5223-1718-212223242526',
      database: db,
    );
  }

  Future<void> createLocAttribute(
    String uuid,
    String name,
    bool isSystem,
    String trnId, {
    Database? database,
  }) async {
    await _dbLocAttributes.insertLocAttribute(
      uuid,
      name,
      isSystem,
      trnId,
      database: database,
    );
  }
}
