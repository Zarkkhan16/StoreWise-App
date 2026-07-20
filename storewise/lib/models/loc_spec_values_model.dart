import 'package:sqflite/sqflite.dart';
import '../database/db_loc_spec_values.dart';

class LocSpecValue {
  final String uuid;
  final String locSpecId;
  final String locAttrId;
  final String value;

  LocSpecValue({
    required this.uuid,
    required this.locSpecId,
    required this.locAttrId,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'loc_spec_id': locSpecId,
      'loc_attr_id': locAttrId,
      'value': value,
    };
  }

  factory LocSpecValue.fromMap(Map<String, dynamic> map) {
    return LocSpecValue(
      uuid: map['uuid'],
      locSpecId: map['loc_spec_id'],
      locAttrId: map['loc_attr_id'],
      value: map['value'],
    );
  }
}

class LocSpecValuesModel {
  final _dbLocSpecValues = DBLocSpecValues();

  Future<void> initializeSystemData(Database db) async {
    // No system data for loc_spec_values
  }

  Future<void> createLocSpecValue(
    String uuid,
    String locSpecId,
    String locAttrId,
    String value, {
    Database? database,
  }) async {
    await _dbLocSpecValues.insertLocSpecValue(
      uuid,
      locSpecId,
      locAttrId,
      value,
      database: database,
    );
  }

  Future<List<LocSpecValue>> getValuesForSpec(String locSpecId) async {
    final rows = await _dbLocSpecValues.getValuesForSpec(locSpecId);
    return rows.map((r) => LocSpecValue.fromMap(r)).toList();
  }
}


