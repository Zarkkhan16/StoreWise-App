class ImportData {
  final String transferId;
  final List<ImportTranslation> translations;
  final List<ImportItem> items;
  final List<ImportLocationCategory> locationCategories;
  final List<ImportUnit> units;

  ImportData({
    required this.transferId,
    required this.translations,
    required this.items,
    required this.locationCategories,
    required this.units,
  });

  factory ImportData.fromJson(Map<String, dynamic> json) {
    return ImportData(
      transferId: json['transfer_id'] as String,
      translations:
          (json['translations'] as List)
              .map((t) => ImportTranslation.fromJson(t))
              .toList(),
      items:
          (json['items'] as List).map((i) => ImportItem.fromJson(i)).toList(),
      locationCategories:
          (json['location_categories'] as List)
              .map((c) => ImportLocationCategory.fromJson(c))
              .toList(),
      units:
          (json['units'] as List).map((u) => ImportUnit.fromJson(u)).toList(),
    );
  }
}

class ImportTranslation {
  final String uuid;
  final String name;
  final bool ui;
  final String en;
  final String de;
  final String fr;
  final String it;
  final String es;
  final String original;
  final bool isSystem;
  final String? createdAt;
  final String? updatedAt;
  final String? deletedAt;
  final dynamic version;
  final String syncStatus;

  ImportTranslation({
    required this.uuid,
    required this.name,
    required this.ui,
    required this.en,
    required this.de,
    required this.fr,
    required this.it,
    required this.es,
    required this.original,
    required this.isSystem,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    required this.version,
    required this.syncStatus,
  });

  factory ImportTranslation.fromJson(Map<String, dynamic> json) {
    return ImportTranslation(
      uuid: json['uuid'] as String,
      name: json['name'] as String,
      ui: json['ui'] as bool,
      en: json['en'] as String,
      de: json['de'] as String,
      fr: json['fr'] as String,
      it: json['it'] as String,
      es: json['es'] as String,
      original: json['original'] as String,
      isSystem: json['is_system'] as bool,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      deletedAt: json['deleted_at'] as String?,
      version: json['version'],
      syncStatus: json['sync_status'] as String,
    );
  }
}

class ImportItem {
  final String uuid;
  final String name;
  final String? description;
  final String? imagePath;
  final String locationCategoryUuid;
  final String unitUuid;
  final bool isSystem;
  final int version;
  final String syncStatus;

  ImportItem({
    required this.uuid,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.locationCategoryUuid,
    required this.unitUuid,
    required this.isSystem,
    required this.version,
    required this.syncStatus,
  });

  factory ImportItem.fromJson(Map<String, dynamic> json) {
    return ImportItem(
      uuid: json['uuid'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      imagePath: json['image_path'] as String?,
      locationCategoryUuid: json['location_category_uuid'] as String,
      unitUuid: json['unit_uuid'] as String,
      isSystem: json['is_system'] as bool,
      version: json['version'] as int,
      syncStatus: json['sync_status'] as String,
    );
  }
}

class ImportLocationCategory {
  final String uuid;
  final String name;
  final String? description;
  final String? imagePath;
  final bool isSystem;
  final int version;
  final String syncStatus;
  final String trnIdName;
  final String trnIdDesc;

  ImportLocationCategory({
    required this.uuid,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.isSystem,
    required this.version,
    required this.syncStatus,
    required this.trnIdName,
    required this.trnIdDesc,
  });

  factory ImportLocationCategory.fromJson(Map<String, dynamic> json) {
    return ImportLocationCategory(
      uuid: json['uuid'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      imagePath: json['image_path'] as String?,
      isSystem: json['is_system'] as bool,
      version: json['version'] as int,
      syncStatus: json['sync_status'] as String,
      trnIdName: json['trn_id_name'] as String,
      trnIdDesc: json['trn_id_desc'] as String,
    );
  }
}

class ImportUnit {
  final String uuid;
  final String name;
  final String? description;
  final String? imagePath;
  final bool isSystem;
  final int version;
  final String syncStatus;

  ImportUnit({
    required this.uuid,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.isSystem,
    required this.version,
    required this.syncStatus,
  });

  factory ImportUnit.fromJson(Map<String, dynamic> json) {
    return ImportUnit(
      uuid: json['uuid'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      imagePath: json['image_path'] as String?,
      isSystem: json['is_system'] as bool,
      version: json['version'] as int,
      syncStatus: json['sync_status'] as String,
    );
  }
}
