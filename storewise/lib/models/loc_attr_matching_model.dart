import 'package:sqflite/sqflite.dart';
import '../database/db_loc_attr_matching.dart';

class LocAttrMatching {
  final String uuid;
  final String locId;
  final String locAttrId;

  LocAttrMatching({
    required this.uuid,
    required this.locId,
    required this.locAttrId,
  });

  Map<String, dynamic> toMap() {
    return {'uuid': uuid, 'loc_id': locId, 'loc_attr_id': locAttrId};
  }

  factory LocAttrMatching.fromMap(Map<String, dynamic> map) {
    return LocAttrMatching(
      uuid: map['uuid'],
      locId: map['loc_id'],
      locAttrId: map['loc_attr_id'],
    );
  }
}

class LocAttrMatchingModel {
  final _dbLocAttrMatching = DBLocAttrMatching();

  Future<void> initializeSystemData(Database db) async {
    // System initialization can be added here if needed
  }

  Future<void> createLocAttrMatching(
    String uuid,
    String locId,
    String locAttrId, {
    required bool isSystem,
    Database? database,
  }) async {
    await _dbLocAttrMatching.insertLocAttrMatching(
      uuid,
      locId,
      locAttrId,
      isSystem,
      database: database,
    );
  }

  Future<List<LocAttrMatching>> getAllLocAttrMatching() async {
    final matches = await _dbLocAttrMatching.getAllLocAttrMatching();
    return matches.map((map) => LocAttrMatching.fromMap(map)).toList();
  }

  Future<List<LocAttrMatching>> getDeletedLocAttrMatching() async {
    final matches = await _dbLocAttrMatching.getDeletedLocAttrMatching();
    return matches.map((map) => LocAttrMatching.fromMap(map)).toList();
  }

  Future<void> deleteLocAttrMatching(String uuid) async {
    await _dbLocAttrMatching.deleteLocAttrMatching(uuid);
  }

  Future<void> restoreLocAttrMatching(String uuid) async {
    await _dbLocAttrMatching.restoreLocAttrMatching(uuid);
  }
}
