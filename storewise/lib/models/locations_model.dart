import 'package:sqflite/sqflite.dart';
import '../database/db_locations.dart';

class Location {
  final String uuid;
  final String name;
  final String trnId;
  final bool isSystem;

  Location({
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

  factory Location.fromMap(Map<String, dynamic> map) {
    return Location(
      uuid: map['uuid'],
      name: map['name'],
      trnId: map['trn_id'],
      isSystem: map['is_system'] == 1,
    );
  }
}

class LocationsModel {
  final _dbLocations = DBLocations();

  Future<void> initializeSystemData(Database db) async {
    // Location types
    await _dbLocations.insertLocation(
      'f4e3d2c1-b0a9-8d7c-6b5a-4321fedcba98',
      'compartmentLoc',
      '8192a3b4-c5d6-4898-f809-111213141516',
      true,
      database: db,
    );

    await _dbLocations.insertLocation(
      'e5d4c3b2-a1f0-9e8d-7c6b-543210fedcba',
      'basketLoc',
      '92a3b4c5-d6e7-49a9-1011-121314151617',
      true,
      database: db,
    );

    await _dbLocations.insertLocation(
      'd6c5b4a3-90f8-7e6d-5c4b-3210fedcba98',
      'drawerLoc',
      'a3b4c5d6-e7f8-4aba-1112-131415161718',
      true,
      database: db,
    );
  }

  Future<void> createLocation(
    String uuid,
    String name,
    String trnId, {
    Database? database,
  }) async {
    await _dbLocations.insertLocation(
      uuid,
      name,
      trnId,
      false,
      database: database,
    );
  }

  Future<List<Location>> getAllLocations() async {
    final locations = await _dbLocations.getAllLocations();
    return locations.map((map) => Location.fromMap(map)).toList();
  }

  Future<List<Location>> getDeletedLocations() async {
    final locations = await _dbLocations.getDeletedLocations();
    return locations.map((map) => Location.fromMap(map)).toList();
  }

  Future<void> deleteLocation(String uuid) async {
    await _dbLocations.deleteLocation(uuid);
  }

  Future<void> restoreLocation(String uuid) async {
    await _dbLocations.restoreLocation(uuid);
  }
}
