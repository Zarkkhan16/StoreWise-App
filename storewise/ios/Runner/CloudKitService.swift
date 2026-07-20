import Foundation
import CloudKit

/// Simple CloudKit service that works like SQLite operations
/// Push: Insert/Update records (like SQLite insert/update)
/// Pull: Fetch records (like SQLite query)
class CloudKitService {
    static let shared = CloudKitService()
    
    private let container: CKContainer
    private let database: CKDatabase
    private let zoneName = "UserData"
    private var customZone: CKRecordZone?
    
    // Helper to get images directory path (matches Flutter ImageService)
    private func getImagesDirectory() -> URL? {
        guard let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let imagesDir = documentsDir.appendingPathComponent("images", isDirectory: true)
        
        // Create directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: imagesDir.path) {
            try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        }
        
        return imagesDir
    }
    
    private init() {
        // Use explicit container matching entitlements
        let containerID = "iCloud.com.myses.storewiseapp2"
        container = CKContainer(identifier: containerID)
        database = container.privateCloudDatabase
        
        print("═══════════════════════════════════════")
        print("🔧 CloudKitService initialized")
        print("📱 App Bundle ID: \(Bundle.main.bundleIdentifier ?? "MISSING")")
        print("☁️ Container ID: \(containerID)")
        print("═══════════════════════════════════════")
    }
    
    // MARK: - Initialization (like opening SQLite database)
    
    func initialize(completion: @escaping (Result<String, Error>) -> Void) {
        // Check account status first
        checkAccountStatus { [weak self] accountResult in
            switch accountResult {
            case .success(let status):
                print("✅ Account status: \(status)")
                
                // Provide helpful messages for different account states
                switch status {
                case "available":
                    print("✅ iCloud account is available and ready")
                    // Try to ensure zone, but don't fail if it doesn't work
                    self?.ensureZone { zoneResult in
                        switch zoneResult {
                        case .success:
                            print("✅ Zone ready")
                        case .failure(let error):
                            print("⚠️ Zone ensure failed: \(error.localizedDescription)")
                        }
                        // Return success anyway - zone will be created on first push
                        completion(.success("available"))
                    }
                case "noAccount":
                    print("⚠️ No iCloud account signed in. Please sign in to iCloud in Settings > [Your Name] > iCloud")
                    completion(.success("noAccount - Please sign in to iCloud in Settings"))
                case "restricted":
                    print("⚠️ iCloud account is restricted (parental controls or device restrictions)")
                    completion(.success("restricted - iCloud account is restricted"))
                case "couldNotDetermine":
                    print("⚠️ Could not determine iCloud account status")
                    completion(.success("couldNotDetermine - Could not check iCloud status"))
                case "temporarilyUnavailable":
                    print("⚠️ iCloud is temporarily unavailable. Please try again later.")
                    completion(.success("temporarilyUnavailable - iCloud is temporarily unavailable"))
                default:
                    print("⚠️ Unknown iCloud account status: \(status)")
                    completion(.success("unknown - Unknown iCloud status"))
                }
            case .failure(let error):
                let errorMsg = "Failed to check iCloud account: \(error.localizedDescription)"
                print("❌ \(errorMsg)")
                completion(.failure(error))
            }
        }
    }
    
    private func ensureZone(completion: @escaping (Result<Void, Error>) -> Void) {
        // Create zone ID with default owner (for private database)
        let zoneID = CKRecordZone.ID(zoneName: zoneName)
        
        print("🔍 Checking if zone '\(zoneName)' exists...")
        database.fetch(withRecordZoneID: zoneID) { [weak self] zone, error in
            if let zone = zone {
                self?.customZone = zone
                print("✅ Zone '\(self?.zoneName ?? "UserData")' exists")
                completion(.success(()))
            } else {
                // Check if error is because zone doesn't exist
                var shouldCreate = true
                if let ckError = error as? CKError {
                    // If zone doesn't exist or was deleted/purged by user, we should create it
                    shouldCreate = ckError.code == .unknownItem
                        || ckError.code == .zoneNotFound
                        || ckError.code == .userDeletedZone
                }
                // If we can't determine, try creating anyway
                
                if shouldCreate {
                    print("📦 Zone doesn't exist, creating zone '\(self?.zoneName ?? "UserData")'...")
                    // Zone doesn't exist, create it
                    let newZone = CKRecordZone(zoneName: self?.zoneName ?? "UserData")
                    self?.database.save(newZone) { [weak self] savedZone, saveError in
                        if let saveError = saveError {
                            if let ckSaveError = saveError as? CKError {
                                print("⚠️ Zone save error: \(ckSaveError.localizedDescription) (code: \(ckSaveError.code.rawValue))")
                                
                                // Handle various success cases where zone might already exist
                                if ckSaveError.code == .serverRecordChanged || 
                                   ckSaveError.code == .partialFailure {
                                    // Zone was created or already exists
                                    if let savedZone = savedZone as? CKRecordZone {
                                        self?.customZone = savedZone
                                        print("✅ Zone exists (from partial success)")
                                        completion(.success(()))
                                    } else {
                                        // Try fetching again
                                        self?.ensureZone(completion: completion)
                                    }
                                } else {
                                    print("❌ Failed to create zone: \(ckSaveError.localizedDescription)")
                                    completion(.failure(saveError))
                                }
                            } else {
                                print("❌ Failed to create zone: \(saveError.localizedDescription)")
                                completion(.failure(saveError))
                            }
                        } else {
                            if let savedZone = savedZone as? CKRecordZone {
                                self?.customZone = savedZone
                                print("✅ Zone '\(self?.zoneName ?? "UserData")' created successfully")
                                completion(.success(()))
                            } else {
                                // Zone was created but not returned, try fetching
                                print("⚠️ Zone created but not returned, fetching...")
                                self?.ensureZone(completion: completion)
                            }
                        }
                    }
                } else {
                    print("❌ Error fetching zone: \(error?.localizedDescription ?? "Unknown error")")
                    completion(.failure(error ?? NSError(domain: "CloudKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unknown error"])))
                }
            }
        }
    }
    
    private func checkAccountStatus(completion: @escaping (Result<String, Error>) -> Void) {
        print("🔍 Checking iCloud account status...")
        container.accountStatus { status, error in
            if let error = error {
                let ckError = error as? CKError
                if let ckError = ckError {
                    print("❌ CloudKit error: \(ckError.localizedDescription) (code: \(ckError.code.rawValue))")
                    // Check for specific errors
                    if ckError.code == .notAuthenticated {
                        print("⚠️ Not authenticated - User may need to sign in to iCloud")
                    } else if ckError.code == .invalidArguments {
                        print("⚠️ Invalid arguments - Container ID may be incorrect")
                    }
                } else {
                    print("❌ Error checking account status: \(error.localizedDescription)")
                }
                completion(.failure(error))
                return
            }
            
            print("📱 iCloud account status: \(status.rawValue)")
            switch status {
            case .available:
                print("✅ iCloud account is available")
                completion(.success("available"))
            case .noAccount:
                print("⚠️ No iCloud account signed in on this device")
                completion(.success("noAccount"))
            case .restricted:
                print("⚠️ iCloud account is restricted")
                completion(.success("restricted"))
            case .couldNotDetermine:
                print("⚠️ Could not determine iCloud account status")
                completion(.success("couldNotDetermine"))
            case .temporarilyUnavailable:
                print("⚠️ iCloud is temporarily unavailable")
                completion(.success("temporarilyUnavailable"))
            @unknown default:
                print("⚠️ Unknown iCloud account status")
                completion(.success("unknown"))
            }
        }
    }
    
    // MARK: - Push Operations (preserving exact SQLite format)
    
    /// Push SQLite records to CloudKit
    /// 
    /// Data Format Contract:
    /// - Input: Records in exact SQLite format (Map<String, dynamic>)
    /// - Format: TEXT (String), INTEGER (Int), REAL (Double), NULL (nil)
    /// - Booleans stored as INTEGER 0/1
    /// - This ensures the same format can be used for Android sync in the future
    func pushOperations(
        table: String,
        records: [[String: Any]],
        completion: @escaping (Result<[String], Error>) -> Void
    ) {
        // Ensure zone exists (will create if needed)
        if customZone == nil {
            print("⚠️ Zone not initialized, ensuring zone exists...")
            ensureZone { [weak self] result in
                switch result {
                case .success:
                    print("✅ Zone ready, proceeding with push operation")
                    self?.pushOperations(table: table, records: records, completion: completion)
                case .failure(let error):
                    print("❌ Failed to ensure zone: \(error.localizedDescription)")
                    completion(.failure(error))
                }
            }
            return
        }
        
        guard let zone = customZone else {
            print("❌ Zone is nil after ensureZone")
            completion(.failure(NSError(domain: "CloudKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Zone not available"])))
            return
        }
        
        print("✅ Using zone: \(zone.zoneID.zoneName)")
        
        let recordType = mapTableToRecordType(table)
        var ckRecords: [CKRecord] = []
        var recordMapByID: [String: CKRecord] = [:]
        
        print("📤 Converting \(records.count) SQLite records to CloudKit records for table: \(table) (recordType: \(recordType))")
        
        // Convert SQLite records to CloudKit records (preserving exact SQLite format)
        // This ensures the same format can be used for Android sync in the future
        for (index, recordData) in records.enumerated() {
            guard let uuid = recordData["uuid"] as? String else {
                print("⚠️ Skipping record at index \(index): missing UUID")
                continue
            }
            
            let recordID = CKRecord.ID(recordName: uuid, zoneID: zone.zoneID)
            let record = CKRecord(recordType: recordType, recordID: recordID)
            
            print("   Processing record \(index + 1)/\(records.count): \(uuid)")
            
            // Copy all fields from SQLite to CloudKit (preserving exact format)
            // This ensures data format is identical to SQLite for cross-platform compatibility
            for (key, value) in recordData {
                if key == "uuid" { continue } // UUID is the record ID
                
                // Handle nil/null values (preserve SQLite NULL)
                if value is NSNull {
                    record[key] = nil
                    continue
                }
                
                // Special handling for image_path: convert local file to CKAsset
                // CloudKit schema requires image_path to be ASSETID, not STRING
                // NEVER set image_path as a STRING - it must be CKAsset or not set at all
                if key == "image_path" {
                    // Handle all possible value types
                    guard let imagePath = value as? String, !imagePath.isEmpty else {
                        // Value is nil, NSNull, empty string, or not a string - skip the field
                        print("   ⚠️ Skipping empty/null/non-string image_path for record \(uuid)")
                        continue // Don't set the field at all
                    }
                    
                    // Skip system images (assets/) - they don't need to be synced
                    if imagePath.hasPrefix("assets/") {
                        print("   ⚠️ Skipping system image: \(imagePath)")
                        continue // Don't sync system images
                    }
                    
                    // Only set image_path if we have a valid file that exists
                    guard let imageURL = getImageFileURL(filename: imagePath) else {
                        print("   ⚠️ Image file not found: \(imagePath), skipping image_path field (CloudKit requires ASSETID)")
                        // Don't set image_path if file doesn't exist - CloudKit requires ASSETID, not STRING
                        continue
                    }
                    
                    // Check file size (CloudKit has limits)
                    if let fileSize = try? FileManager.default.attributesOfItem(atPath: imageURL.path)[.size] as? Int64 {
                        let sizeInMB = Double(fileSize) / (1024 * 1024)
                        if sizeInMB > 15.0 {
                            print("   ⚠️ Image file too large (\(String(format: "%.2f", sizeInMB)) MB): \(imagePath). Skipping image_path field.")
                            // Don't set image_path if file is too large - CloudKit requires ASSETID, not STRING
                            continue
                        }
                    }
                    
                    // File exists and is valid - create CKAsset
                    let asset = CKAsset(fileURL: imageURL)
                    record[key] = asset
                    if let fileSize = try? FileManager.default.attributesOfItem(atPath: imageURL.path)[.size] as? Int64 {
                        let sizeInMB = Double(fileSize) / (1024 * 1024)
                        print("   📸 Converted image to CKAsset: \(imagePath) (\(String(format: "%.2f", sizeInMB)) MB)")
                    } else {
                        print("   📸 Converted image to CKAsset: \(imagePath)")
                    }
                    continue // Skip general handling
                }
                
                // Preserve exact SQLite types for cross-platform compatibility
                // SQLite stores: TEXT, INTEGER, REAL, NULL
                // IMPORTANT: Skip image_path here - it's already handled above and must be CKAsset or not set
                if key == "image_path" {
                    // This should never happen - image_path should have been handled above
                    // But as a safety measure, skip it here to prevent setting it as STRING
                    print("   ⚠️ WARNING: image_path fell through to general handling - skipping to prevent STRING type")
                    continue
                }
                
                if let stringValue = value as? String {
                    // TEXT fields - preserve as-is
                    record[key] = stringValue as CKRecordValue
                } else if let intValue = value as? Int {
                    // INTEGER fields (including booleans stored as 0/1)
                    record[key] = intValue as CKRecordValue
                } else if let doubleValue = value as? Double {
                    // REAL fields (floating point numbers)
                    record[key] = doubleValue as CKRecordValue
                } else if let numValue = value as? NSNumber {
                    // Handle NSNumber (could be Int, Double, or Bool)
                    // Preserve the exact numeric value
                    if CFGetTypeID(numValue) == CFBooleanGetTypeID() {
                        // Boolean stored as 0/1 in SQLite
                        record[key] = (numValue.boolValue ? 1 : 0) as CKRecordValue
                    } else {
                        // Preserve as NSNumber (CloudKit will handle type)
                        record[key] = numValue
                    }
                } else if let boolValue = value as? Bool {
                    // Boolean: SQLite stores as INTEGER 0/1, preserve that format
                    record[key] = (boolValue ? 1 : 0) as CKRecordValue
                }
                // Note: We don't convert types - we preserve SQLite format exactly
            }
            
            // Validate record before adding
            let recordSize = record.allKeys().count
            if recordSize == 0 {
                print("   ⚠️ Warning: Record \(uuid) has no fields (only UUID)")
            }
            
            ckRecords.append(record)
            print("   ✅ Record \(uuid) converted successfully (\(recordSize) fields)")
            recordMapByID[uuid] = record
        }
        
        print("📤 Successfully converted \(ckRecords.count) records for CloudKit")
        
        guard !ckRecords.isEmpty else {
            completion(.success([]))
            return
        }
        
        // CloudKit has a batch limit (typically 400 records or 1MB)
        // Push in smaller batches to avoid "Atomic failure" errors
        // Atomic failure (error code 22) occurs when one record in a batch fails, causing all to fail
        let batchSize = 50  // Smaller batches to reduce atomic failure impact
        var allSavedUUIDs: [String] = []
        let totalBatches = (ckRecords.count + batchSize - 1) / batchSize
        
        print("📦 Pushing \(ckRecords.count) records in \(totalBatches) batch(es) of \(batchSize)")
        
        // Process batches sequentially to avoid overwhelming CloudKit
        func pushBatch(_ batchIndex: Int) {
            let startIndex = batchIndex * batchSize
            let endIndex = min(startIndex + batchSize, ckRecords.count)
            let batch = Array(ckRecords[startIndex..<endIndex])
            
            print("📤 Pushing batch \(batchIndex + 1)/\(totalBatches) (\(batch.count) records)")
            
            // Save to CloudKit (like SQLite insert)
            let operation = CKModifyRecordsOperation(recordsToSave: batch, recordIDsToDelete: nil)
            operation.savePolicy = .changedKeys
            operation.qualityOfService = .utility
            
            var batchSavedUUIDs: [String] = []
            var batchFailedRecords: [(String, Error)] = []
        
            operation.perRecordCompletionBlock = { record, error in
                let recordName = record.recordID.recordName
                if let error = error {
                    print("❌ Failed to save record \(recordName): \(error.localizedDescription)")
                    if let ckError = error as? CKError {
                        print("   CloudKit error code: \(ckError.code.rawValue)")
                        print("   Error details: \(ckError.localizedDescription)")
                    }
                    batchFailedRecords.append((recordName, error))
                } else {
                    print("✅ Successfully saved record: \(recordName)")
                    batchSavedUUIDs.append(recordName)
                }
            }
        
            operation.modifyRecordsCompletionBlock = { savedRecords, deletedRecordIDs, error in
                func remediateTypeConflictsThenContinue(conflictIDs: [CKRecord.ID], completionAfterRemediation: @escaping () -> Void) {
                    guard !conflictIDs.isEmpty else {
                        completionAfterRemediation()
                        return
                    }
                    var remaining = conflictIDs
                    let current = remaining.removeFirst()
                    // 1) Delete the conflicting record (regardless of its existing type)
                    let deleteOp = CKModifyRecordsOperation(recordsToSave: nil, recordIDsToDelete: [current])
                    deleteOp.qualityOfService = .utility
                    deleteOp.modifyRecordsCompletionBlock = { _, _, deleteError in
                        if let deleteError = deleteError {
                            print("❌ Remediation delete failed for \(current.recordName): \(deleteError.localizedDescription)")
                            // Even if delete failed, try to continue with next conflict to avoid blocking others
                        } else {
                            print("🧹 Remediation delete succeeded for \(current.recordName). Retrying save...")
                            // 2) Retry saving the intended record (single-record op)
                            if let retryRecord = recordMapByID[current.recordName] {
                                let saveOp = CKModifyRecordsOperation(recordsToSave: [retryRecord], recordIDsToDelete: nil)
                                saveOp.savePolicy = .changedKeys
                                saveOp.qualityOfService = .utility
                                saveOp.perRecordCompletionBlock = { rec, recError in
                                    if let recError = recError {
                                        print("❌ Remediation save still failed for \(rec.recordID.recordName): \(recError.localizedDescription)")
                                    } else {
                                        print("✅ Remediation save succeeded for \(rec.recordID.recordName)")
                                        if !batchSavedUUIDs.contains(rec.recordID.recordName) {
                                            batchSavedUUIDs.append(rec.recordID.recordName)
                                        }
                                    }
                                }
                                self.database.add(saveOp)
                            }
                        }
                        // Continue with next conflict after attempting remediation
                        remediateTypeConflictsThenContinue(conflictIDs: remaining, completionAfterRemediation: completionAfterRemediation)
                    }
                    self.database.add(deleteOp)
                }
                // Add any records that were saved but not in perRecordCompletionBlock
                if let savedRecords = savedRecords {
                    for record in savedRecords {
                        let recordName = record.recordID.recordName
                        if !batchSavedUUIDs.contains(recordName) {
                            print("✅ Added saved record: \(recordName)")
                            batchSavedUUIDs.append(recordName)
                        }
                    }
                }
                
                if let error = error {
                    // Check if it's a partial failure (some records succeeded)
                    if let ckError = error as? CKError, ckError.code == .partialFailure {
                        print("⚠️ Batch \(batchIndex + 1) partial failure: Some records failed, some succeeded")
                        var conflictIDs: [CKRecord.ID] = []
                        if let partialErrors = ckError.partialErrorsByItemID {
                            for (key, recordError) in partialErrors {
                                // Cast the key to CKRecord.ID to access recordName
                                if let recordID = key as? CKRecord.ID {
                                    print("   Record \(recordID.recordName) failed: \(recordError.localizedDescription)")
                                    if let recordCkError = recordError as? CKError {
                                        print("     Error code: \(recordCkError.code.rawValue)")
                                    }
                                    // Detect type-conflict error by message (most reliable across OS versions)
                                    if recordError.localizedDescription.lowercased().contains("invalid attempt to update record from type") {
                                        conflictIDs.append(recordID)
                                    }
                                } else {
                                    print("   Record \(key) failed: \(recordError.localizedDescription)")
                                }
                            }
                        }
                        // Add successful records from this batch before remediation
                        allSavedUUIDs.append(contentsOf: batchSavedUUIDs)
                        // Remediate conflicts (delete conflicting recordName of other type, then retry save)
                        if !conflictIDs.isEmpty {
                            print("🛠️ Detected \(conflictIDs.count) type-conflict(s). Starting remediation...")
                            remediateTypeConflictsThenContinue(conflictIDs: conflictIDs) {
                                // After remediation attempts, proceed to next batch
                                if batchIndex + 1 < totalBatches {
                                    pushBatch(batchIndex + 1)
                                } else {
                                    // All batches processed
                                    if !allSavedUUIDs.isEmpty {
                                        print("✅ Successfully pushed \(allSavedUUIDs.count) records across \(totalBatches) batch(es)")
                                        completion(.success(allSavedUUIDs))
                                    } else {
                                        print("❌ All batches failed - no records were saved")
                                        completion(.failure(NSError(domain: "CloudKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "All batches failed"])))
                                    }
                                }
                            }
                            return
                        }
                        // No conflicts to remediate; continue flow normally
                    } else {
                        // Complete failure for this batch
                        print("❌ Batch \(batchIndex + 1) complete failure: \(error.localizedDescription)")
                        if let ckError = error as? CKError {
                            print("   CloudKit error code: \(ckError.code.rawValue)")
                        }
                    }
                } else {
                    // Batch success
                    print("✅ Batch \(batchIndex + 1)/\(totalBatches) completed: \(batchSavedUUIDs.count) records saved")
                    allSavedUUIDs.append(contentsOf: batchSavedUUIDs)
                }
                
                // Process next batch or complete
                if batchIndex + 1 < totalBatches {
                    // Process next batch
                    pushBatch(batchIndex + 1)
                } else {
                    // All batches processed
                    if !allSavedUUIDs.isEmpty {
                        print("✅ Successfully pushed \(allSavedUUIDs.count) records across \(totalBatches) batch(es)")
                        completion(.success(allSavedUUIDs))
                    } else {
                        print("❌ All batches failed - no records were saved")
                        completion(.failure(NSError(domain: "CloudKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "All batches failed"])))
                    }
                }
            }
            
            // Execute the operation
            database.add(operation)
        }
        
        // Start processing first batch
        pushBatch(0)
    }
    
    // MARK: - Pull Operations (preserving exact SQLite format)
    
    /// Fetch records from CloudKit and return in exact SQLite format
    /// 
    /// Data Format Contract:
    /// - Output: Records in exact SQLite format (Map<String, Any>)
    /// - Format: TEXT (String), INTEGER (Int), REAL (Double), NULL (NSNull)
    /// - Booleans returned as INTEGER 0/1
    /// - This ensures the same format can be used for Android sync in the future
    func fetchDeltas(
        sinceToken: String?,
        completion: @escaping (Result<([String: Any], String?), Error>) -> Void
    ) {
        guard let zone = customZone else {
            ensureZone { [weak self] result in
                switch result {
                case .success:
                    self?.fetchDeltas(sinceToken: sinceToken, completion: completion)
                case .failure(let error):
                    completion(.failure(error))
                }
            }
            return
        }
        
        let zoneID = zone.zoneID
        var options = CKFetchRecordZoneChangesOperation.ZoneConfiguration()
        
        // Decode sync token if provided
        if let tokenString = sinceToken {
            print("🔑 Using sync token: \(tokenString.prefix(20))...")
            if let tokenData = Data(base64Encoded: tokenString) {
                if #available(iOS 11.0, *) {
                    if let token = try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: tokenData) {
                        options.previousServerChangeToken = token
                        print("✅ Sync token decoded successfully - will fetch changes since this token")
                    } else {
                        print("⚠️ Failed to decode sync token - will fetch all records")
                    }
                } else {
                    if let token = NSKeyedUnarchiver.unarchiveObject(with: tokenData) as? CKServerChangeToken {
                        options.previousServerChangeToken = token
                        print("✅ Sync token decoded successfully - will fetch changes since this token")
                    } else {
                        print("⚠️ Failed to decode sync token - will fetch all records")
                    }
                }
            } else {
                print("⚠️ Failed to decode sync token from base64 - will fetch all records")
            }
        } else {
            print("📋 No sync token provided - will fetch all records in zone")
        }
        
        let operation = CKFetchRecordZoneChangesOperation(recordZoneIDs: [zoneID], configurationsByRecordZoneID: [zoneID: options])
        
        // Configure operation
        operation.qualityOfService = .utility
        
        var changes: [[String: Any]] = []
        var deletions: [String] = []
        var nextToken: CKServerChangeToken?
        
        print("🔍 Starting fetchDeltas operation for zone: \(zoneName)")
        
        // Handle record changes (preserving exact SQLite format)
        // This ensures data format matches SQLite exactly for cross-platform compatibility
        operation.recordChangedBlock = { record in
            print("📥 Processing record: \(record.recordID.recordName) of type \(record.recordType)")
            var recordDict: [String: Any] = [:]
            recordDict["uuid"] = record.recordID.recordName
            recordDict["recordType"] = record.recordType
            
            // Copy all fields from CloudKit to dictionary (preserving SQLite format)
            // SQLite format: TEXT (String), INTEGER (Int), REAL (Double), NULL (nil)
            for key in record.allKeys() {
                if let value = record[key] {
                    // Handle CKAsset (images) - download and save locally
                    if let asset = value as? CKAsset {
                        if key == "image_path", let assetURL = asset.fileURL {
                            // Download the image file from CloudKit asset
                            if let localURL = self.downloadImageFromAsset(asset: asset, filename: assetURL.lastPathComponent) {
                                recordDict[key] = assetURL.lastPathComponent // Store filename, matches SQLite TEXT
                                print("📥 Downloaded image from CloudKit: \(assetURL.lastPathComponent)")
                            } else {
                                print("⚠️ Failed to download image from CloudKit asset")
                                recordDict[key] = assetURL.lastPathComponent // Store filename anyway
                            }
                        } else {
                            // CKAsset for other fields - convert to filename string
                            if let assetURL = asset.fileURL {
                                recordDict[key] = assetURL.lastPathComponent
                            }
                        }
                        continue // Skip other type checks for CKAsset
                    }
                    
                    if let stringValue = value as? String {
                        // TEXT fields - preserve as String
                        recordDict[key] = stringValue
                    } else if let intValue = value as? Int {
                        // INTEGER fields (including booleans stored as 0/1)
                        recordDict[key] = intValue
                    } else if let doubleValue = value as? Double {
                        // REAL fields - preserve as Double
                        recordDict[key] = doubleValue
                    } else if let numValue = value as? NSNumber {
                        // NSNumber - convert to appropriate SQLite type
                        if CFGetTypeID(numValue) == CFBooleanGetTypeID() {
                            // Boolean: SQLite stores as INTEGER 0/1
                            recordDict[key] = numValue.boolValue ? 1 : 0
                        } else if numValue.doubleValue == Double(numValue.intValue) {
                            // Integer value (check if double equals int)
                            recordDict[key] = numValue.intValue
                        } else {
                            // Real/Double value
                            recordDict[key] = numValue.doubleValue
                        }
                    } else {
                        // Fallback: convert to string representation
                        recordDict[key] = "\(value)"
                    }
                } else {
                    // NULL value - SQLite uses null for NULL
                    recordDict[key] = NSNull()
                }
            }
            
            changes.append(recordDict)
            print("✅ Added record '\(record.recordID.recordName)' to changes array. Total records so far: \(changes.count)")
            
            // Log record details for debugging
            print("   Record details: type=\(record.recordType), fields=\(record.allKeys().count)")
        }
        
        operation.recordWithIDWasDeletedBlock = { recordID, _ in
            print("🗑️ Processing deletion: \(recordID.recordName)")
            deletions.append(recordID.recordName)
        }
        
        operation.recordZoneChangeTokensUpdatedBlock = { _, token, _ in
            nextToken = token
            print("🔄 Token updated")
        }
        
        operation.recordZoneFetchCompletionBlock = { _, serverChangeToken, _, moreComing, error in
            if let error = error {
                print("❌ Error in recordZoneFetchCompletionBlock: \(error.localizedDescription)")
                // Don't fail if we have records - return what we have
                if !changes.isEmpty || !deletions.isEmpty {
                    print("⚠️ Error occurred but we have \(changes.count) changes and \(deletions.count) deletions. Returning partial results.")
                    var tokenString: String? = nil
                    if let token = nextToken {
                        if #available(iOS 11.0, *) {
                            if let tokenData = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) {
                                tokenString = tokenData.base64EncodedString()
                            }
                        } else {
                            let tokenData = NSKeyedArchiver.archivedData(withRootObject: token)
                            tokenString = tokenData.base64EncodedString()
                        }
                    }
                    let response: [String: Any] = [
                        "changes": changes,
                        "deletions": deletions,
                        "nextToken": tokenString as Any
                    ]
                    completion(.success((response, tokenString)))
                } else {
                    completion(.failure(error))
                }
            } else {
                nextToken = serverChangeToken
                print("📊 Zone fetch completion: moreComing=\(moreComing), changes=\(changes.count), deletions=\(deletions.count)")
                
                // Log all record UUIDs for debugging
                if !changes.isEmpty {
                    print("📋 Records in changes array:")
                    for (index, change) in changes.enumerated() {
                        if let uuid = change["uuid"] as? String, let recordType = change["recordType"] as? String {
                            print("   \(index + 1). UUID: \(uuid), Type: \(recordType)")
                        }
                    }
                }
                
                if !moreComing {
                    var tokenString: String? = nil
                    if let token = nextToken {
                        if #available(iOS 11.0, *) {
                            if let tokenData = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) {
                                tokenString = tokenData.base64EncodedString()
                            }
                        } else {
                            let tokenData = NSKeyedArchiver.archivedData(withRootObject: token)
                            tokenString = tokenData.base64EncodedString()
                        }
                    }
                    
                    print("✅ Returning \(changes.count) changes and \(deletions.count) deletions")
                    let response: [String: Any] = [
                        "changes": changes,
                        "deletions": deletions,
                        "nextToken": tokenString as Any
                    ]
                    completion(.success((response, tokenString)))
                } else {
                    print("⏳ More records coming, waiting for next batch...")
                    // Don't complete yet - wait for more records
                }
            }
        }
        
        operation.fetchRecordZoneChangesCompletionBlock = { error in
            if let error = error {
                print("❌ Error in fetchRecordZoneChangesCompletionBlock: \(error.localizedDescription)")
                // Only fail if we haven't already completed successfully
                // This block is called after all zones are processed, so if we have records, return them
                if !changes.isEmpty || !deletions.isEmpty {
                    print("⚠️ Final error but we have \(changes.count) changes and \(deletions.count) deletions. Results already returned.")
                    // Don't call completion again - it was already called in recordZoneFetchCompletionBlock
                } else {
                    // No records collected, this is a real error
                    completion(.failure(error))
                }
            } else {
                print("✅ All zone changes fetched successfully")
            }
        }
        
        database.add(operation)
    }
    
    // MARK: - Delete Operations
    func deleteOperations(
        table: String,
        uuids: [String],
        completion: @escaping (Result<[String], Error>) -> Void
    ) {
        // Ensure zone exists
        if customZone == nil {
            ensureZone { [weak self] result in
                switch result {
                case .success:
                    self?.deleteOperations(table: table, uuids: uuids, completion: completion)
                case .failure(let error):
                    completion(.failure(error))
                }
            }
            return
        }
        guard let zone = customZone else {
            completion(.failure(NSError(domain: "CloudKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Zone not available"])))
            return
        }
        
        // Build RecordIDs for deletion
        let recordIDs = uuids.map { CKRecord.ID(recordName: $0, zoneID: zone.zoneID) }
        let op = CKModifyRecordsOperation(recordsToSave: nil, recordIDsToDelete: recordIDs)
        op.savePolicy = .changedKeys
        op.qualityOfService = .utility
        
        op.modifyRecordsCompletionBlock = { _, deletedRecordIDs, error in
            var deleted: [String] = deletedRecordIDs?.map { $0.recordName } ?? []
            if let error = error {
                // If partial failure, still return the ones we managed to delete
                if let ckError = error as? CKError, ckError.code == .partialFailure {
                    if let partial = ckError.partialErrorsByItemID {
                        // Log individual failures for debugging
                        for (key, err) in partial {
                            if let rid = key as? CKRecord.ID {
                                print("❌ Failed to delete \(rid.recordName): \(err.localizedDescription)")
                            }
                        }
                    }
                    completion(.success(deleted))
                } else {
                    completion(.failure(error))
                }
            } else {
                completion(.success(deleted))
            }
        }
        database.add(op)
    }
    
    // MARK: - Subscriptions
    
    func subscribe(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let zone = customZone else {
            ensureZone { [weak self] result in
                switch result {
                case .success:
                    self?.subscribe(completion: completion)
                case .failure(let error):
                    completion(.failure(error))
                }
            }
            return
        }
        
        let subscriptionID = "UserDataSubscription"
        let subscription = CKRecordZoneSubscription(zoneID: zone.zoneID, subscriptionID: subscriptionID)
        
        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        subscription.notificationInfo = notificationInfo
        
        database.save(subscription) { _, error in
            if let error = error {
                if let ckError = error as? CKError {
                    if ckError.code == .serverRecordChanged || ckError.code == .partialFailure {
                        // Subscription already exists
                        completion(.success(()))
                    } else {
                        completion(.failure(error))
                    }
                } else {
                    completion(.failure(error))
                }
            } else {
                completion(.success(()))
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func mapTableToRecordType(_ table: String) -> String {
        switch table {
        case "translations": return "Translations"
        case "items": return "Items"
        case "locations": return "Locations"
        case "loc_categories": return "LocCategories"
        case "loc_specs": return "LocSpecs"
        case "loc_spec_values": return "LocSpecValues"
        default: return table.capitalized
        }
    }
    
    func status(completion: @escaping (Result<String, Error>) -> Void) {
        checkAccountStatus(completion: completion)
    }
    
    // MARK: - Image Helpers
    
    /// Get the local file URL for an image filename
    private func getImageFileURL(filename: String) -> URL? {
        guard let imagesDir = getImagesDirectory() else {
            return nil
        }
        let fileURL = imagesDir.appendingPathComponent(filename)
        
        // Check if file exists
        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }
        return nil
    }
    
    /// Download image from CKAsset and save to local images directory
    private func downloadImageFromAsset(asset: CKAsset, filename: String) -> URL? {
        guard let sourceURL = asset.fileURL else {
            return nil
        }
        
        guard let imagesDir = getImagesDirectory() else {
            print("❌ Failed to get images directory")
            return nil
        }
        
        let destinationURL = imagesDir.appendingPathComponent(filename)
        
        do {
            // Copy the file from CloudKit's temporary location to our images directory
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                // Remove existing file
                try FileManager.default.removeItem(at: destinationURL)
            }
            
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            print("✅ Image saved to: \(destinationURL.path)")
            return destinationURL
        } catch {
            print("❌ Failed to save image: \(error.localizedDescription)")
            return nil
        }
    }
}
