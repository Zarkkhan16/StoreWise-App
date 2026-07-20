import Foundation
import CloudKit

class CloudKitSchemaCreator {
    private let container: CKContainer
    private let database: CKDatabase
    
    init() {
        container = CKContainer.default()
        database = container.privateCloudDatabase
    }
    
    func createSchema(completion: @escaping (Result<Void, Error>) -> Void) {
        print("🔧 Starting schema creation...")
        
        // Create records for each type to establish schema
        let group = DispatchGroup()
        var errors: [Error] = []
        
        // We'll create one sample record for each type
        // CloudKit will automatically create the schema based on the fields we set
        
        let recordTypes: [(String, [String: Any])] = [
            ("Translations", [
                "uuid": "schema_setup_translation",
                "name": "trn_schema_setup",
                "ui": 1,
                "en": "Setup",
                "de": "Setup",
                "fr": "Mise en place",
                "it": "Setup",
                "es": "Configuración",
                "original": "en",
                "is_system": 1,
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1
            ]),
            ("Items", [
                "uuid": "schema_setup_item",
                "name": "Setup Record",
                "quantity": 0.0,
                "pack_qtty": 0.0,
                "suggested_count": 0,
                "barcode": "",
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1,
                "is_system": 1,
                "location_uuid": "",
                "category_uuid": ""
            ]),
            ("Locations", [
                "uuid": "schema_setup_location",
                "name": "Setup Record",
                "color_index": 0,
                "sort_order": 0,
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1,
                "is_system": 1
            ]),
            ("LocCategories", [
                "uuid": "schema_setup_category",
                "name": "Setup Record",
                "sort_order": 0,
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1,
                "is_system": 1
            ]),
            ("LocSpecs", [
                "uuid": "schema_setup_spec",
                "spec_name": "Setup Record",
                "location_uuid": "",
                "sort_order": 0,
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1
            ]),
            ("LocSpecValues", [
                "uuid": "schema_setup_value",
                "spec_uuid": "",
                "value": "Setup Record",
                "sort_order": 0,
                "created_at": Date().timeIntervalSince1970,
                "updated_at": Date().timeIntervalSince1970,
                "sync_status": "synced",
                "version": 1
            ])
        ]
        
        for (recordType, fields) in recordTypes {
            group.enter()
            
            createSampleRecord(recordType: recordType, fields: fields) { result in
                switch result {
                case .success:
                    print("✅ Created schema for \(recordType)")
                case .failure(let error):
                    print("❌ Failed to create schema for \(recordType): \(error.localizedDescription)")
                    errors.append(error)
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            if errors.isEmpty {
                print("🎉 Schema creation completed successfully!")
                completion(.success(()))
            } else {
                print("⚠️ Schema creation completed with \(errors.count) errors")
                completion(.failure(errors.first!))
            }
        }
    }
    
    private func createSampleRecord(
        recordType: String,
        fields: [String: Any],
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let uuid = fields["uuid"] as? String else {
            completion(.failure(NSError(domain: "SchemaCreator", code: -1, userInfo: [NSLocalizedDescriptionKey: "UUID not found"])))
            return
        }
        
        let recordID = CKRecord.ID(recordName: uuid)
        let record = CKRecord(recordType: recordType, recordID: recordID)
        
        // Set all fields
        for (key, value) in fields {
            if key == "uuid" { continue }
            
            if let stringValue = value as? String {
                record[key] = stringValue as CKRecordValue
            } else if let intValue = value as? Int {
                record[key] = intValue as CKRecordValue
            } else if let doubleValue = value as? Double {
                record[key] = doubleValue as CKRecordValue
            }
        }
        
        database.save(record) { _, error in
            if let error = error {
                // Check if it's just a duplicate - that's fine
                if let ckError = error as? CKError, ckError.code == .serverRecordChanged {
                    completion(.success(()))
                } else {
                    completion(.failure(error))
                }
            } else {
                completion(.success(()))
            }
        }
    }
    
    // Call this to clean up the setup records after schema is created
    func cleanupSetupRecords(completion: @escaping (Result<Void, Error>) -> Void) {
        let setupUUIDs = [
            "schema_setup_translation",
            "schema_setup_item",
            "schema_setup_location",
            "schema_setup_category",
            "schema_setup_spec",
            "schema_setup_value"
        ]
        
        let recordIDs = setupUUIDs.map { CKRecord.ID(recordName: $0) }
        
        let operation = CKModifyRecordsOperation(recordsToSave: nil, recordIDsToDelete: recordIDs)
        
        operation.modifyRecordsCompletionBlock = { _, _, error in
            if let error = error {
                print("⚠️ Failed to cleanup setup records: \(error.localizedDescription)")
                // Don't fail if cleanup fails
                completion(.success(()))
            } else {
                print("🧹 Cleaned up setup records")
                completion(.success(()))
            }
        }
        
        database.add(operation)
    }
}
