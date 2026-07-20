import 'package:sqflite/sqflite.dart';
import '../database/db_loc_specs.dart';

class LocSpec {
  final String uuid;
  final String locId;
  final String? pathText;
  final String? note;

  LocSpec({
    required this.uuid,
    required this.locId,
    this.pathText,
    this.note,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'loc_id': locId,
      'path_text': pathText,
      'note': note,
    };
  }

  factory LocSpec.fromMap(Map<String, dynamic> map) {
    return LocSpec(
      uuid: map['uuid'],
      locId: map['loc_id'],
      pathText: map['path_text'],
      note: map['note'],
    );
  }
}

class LocSpecsModel {
  final _dbLocSpecs = DBLocSpecs();

  Future<void> initializeSystemData(Database db) async {
    // No system data for loc_specs
  }

  Future<void> createLocSpec(
    String uuid,
    String locId, {
    String? pathText,
    String? note,
    Database? database,
  }) async {
    await _dbLocSpecs.insertLocSpec(
      uuid,
      locId,
      pathText: pathText,
      note: note,
      database: database,
    );
  }

  Future<List<LocSpec>> getLocSpecsByLocation(String locId) async {
    final rows = await _dbLocSpecs.getLocSpecsByLocation(locId);
    return rows.map((r) => LocSpec.fromMap(r)).toList();
  }

  Future<List<LocSpec>> getAllLocSpecs() async {
    final rows = await _dbLocSpecs.getAllLocSpecs();
    return rows.map((r) => LocSpec.fromMap(r)).toList();
  }
}


