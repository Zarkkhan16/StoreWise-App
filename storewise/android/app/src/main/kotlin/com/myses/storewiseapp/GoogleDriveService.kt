package com.myses.storewiseapp

import android.content.Context
import android.content.Intent
import android.util.Log
import com.google.api.client.googleapis.extensions.android.gms.auth.UserRecoverableAuthIOException
import com.google.android.gms.common.api.Scope
import com.google.api.client.extensions.android.http.AndroidHttp
import com.google.api.client.googleapis.extensions.android.gms.auth.GoogleAccountCredential
import com.google.api.client.json.gson.GsonFactory
import com.google.api.services.drive.Drive
import com.google.api.services.drive.DriveScopes
import com.google.api.services.drive.model.File
import com.google.api.services.drive.model.FileList
import com.google.android.gms.auth.api.signin.GoogleSignInAccount
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File as AndroidFile
import java.util.concurrent.Executors

/**
 * Google Drive sync service that works like SQLite operations
 * Push: Insert/Update records (like SQLite insert/update)
 * Pull: Fetch records (like SQLite query)
 *
 * Data Format Contract:
 * - Records are stored in exact SQLite format (Map<String, dynamic>)
 * - Format: TEXT (String), INTEGER (Int), REAL (Double), NULL (null)
 * - Booleans stored as INTEGER 0/1
 * - This ensures the same format as iOS CloudKit sync
 */


class GoogleDriveService private constructor(private val context: Context) {
    companion object {
        private const val TAG = "GoogleDriveService"
        private const val APP_DATA_FOLDER = "appDataFolder" // Hidden folder, not visible to users
        private const val METADATA_FILE_NAME = "sync_metadata.json"
        private const val RECORDS_FILE_PREFIX = "records_"
        private const val RECORDS_FILE_SUFFIX = ".json"
        
        @Volatile
        private var INSTANCE: GoogleDriveService? = null
        
        fun getInstance(context: Context): GoogleDriveService {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: GoogleDriveService(context.applicationContext).also { INSTANCE = it }
            }
        }
    }
    
    private var driveService: Drive? = null
    // Only true after we successfully verified appDataFolder access with valid credentials.
    private var isReady: Boolean = false
    private var lastEmail: String? = null
    private var lastSelectedAccountName: String? = null
    private var lastSelectedAccountObjName: String? = null
    private var lastInitError: String? = null
    private var lastInitStage: String? = null
    private val executor = Executors.newSingleThreadExecutor()
    
    // Helper to get images directory path (matches Flutter ImageService)
    private fun getImagesDirectory(): AndroidFile? {
        // Flutter's getApplicationDocumentsDirectory() on Android maps to: /data/user/0/<pkg>/app_flutter
        // Images live under <docs>/images (see lib/services/image_service.dart).
        val appDir = context.filesDir.parentFile // /data/user/0/<pkg>
        val flutterDocsDir = AndroidFile(appDir, "app_flutter")
        val imagesDir = AndroidFile(flutterDocsDir, "images")
        if (!imagesDir.exists()) {
            imagesDir.mkdirs()
        }
        // Backward compat: some older builds may have saved images under files/images
        if (!imagesDir.exists()) {
            val fallback = AndroidFile(context.filesDir, "images")
            fallback.mkdirs()
            return fallback
        }
        return imagesDir
    }

    // Store image blobs in appDataFolder.
    // Backward compatible: if the filename already starts with "img_", don't prefix again.
    private fun driveImageName(filename: String): String =
        if (filename.startsWith("img_")) filename else "img_$filename"

    private fun findFileIdByName(drive: Drive, name: String): String? {
        val query = "name='$name' and trashed=false"
        val listRequest = drive.files().list()
            .setQ(query)
            .setSpaces("appDataFolder")
            .setFields("files(id, name)")
            .setPageSize(1)
        val fileList: FileList = listRequest.execute()
        return if (fileList.files.isNotEmpty()) fileList.files[0].id else null
    }

    private fun upsertBinaryFile(drive: Drive, name: String, bytes: ByteArray): String? {
        val existingId = findFileIdByName(drive, name)
        val content = ByteArrayInputStream(bytes)
        val media = com.google.api.client.http.InputStreamContent("application/octet-stream", content)
        return if (existingId != null) {
            drive.files().update(existingId, null, media).setFields("id").execute().id
        } else {
            val meta = File()
            meta.name = name
            meta.parents = listOf(APP_DATA_FOLDER)
            drive.files().create(meta, media).setFields("id").execute().id
        }
    }

    fun uploadImages(filenames: List<String>, completion: (Result<List<String>>) -> Unit) {
        executor.execute {
            try {
                if (!isReady) {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val imagesDir = getImagesDirectory() ?: run {
                    completion(Result.failure(Exception("Images directory not available")))
                    return@execute
                }

                val uploaded = mutableListOf<String>()
                for (filename in filenames.distinct()) {
                    if (filename.isBlank() || filename.startsWith("assets/")) continue
                    val localFile = AndroidFile(imagesDir, filename)
                    if (!localFile.exists()) continue
                    val bytes = localFile.readBytes()
                    val driveName = driveImageName(filename)
                    val id = upsertBinaryFile(drive, driveName, bytes)
                    if (id != null) {
                        uploaded.add(filename)
                    }
                }
                completion(Result.success(uploaded))
            } catch (e: Exception) {
                completion(Result.failure(e))
            }
        }
    }

    fun downloadImages(filenames: List<String>, completion: (Result<List<String>>) -> Unit) {
        executor.execute {
            try {
                if (!isReady) {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val imagesDir = getImagesDirectory() ?: run {
                    completion(Result.failure(Exception("Images directory not available")))
                    return@execute
                }

                val downloaded = mutableListOf<String>()
                for (filename in filenames.distinct()) {
                    if (filename.isBlank() || filename.startsWith("assets/")) continue
                    val localFile = AndroidFile(imagesDir, filename)
                    if (localFile.exists()) continue
                    val driveName = driveImageName(filename)
                    val fileId = findFileIdByName(drive, driveName) ?: continue

                    val outputStream = ByteArrayOutputStream()
                    drive.files().get(fileId).executeMediaAndDownloadTo(outputStream)
                    val bytes = outputStream.toByteArray()
                    if (bytes.isNotEmpty()) {
                        localFile.writeBytes(bytes)
                        downloaded.add(filename)
                    }
                }
                completion(Result.success(downloaded))
            } catch (e: Exception) {
                completion(Result.failure(e))
            }
        }
    }
    
    // MARK: - Initialization
    
    fun initialize(account: GoogleSignInAccount?, completion: (Result<String>) -> Unit) {
        executor.execute {
            try {
                lastInitStage = "start"
                if (account == null) {
                    Log.w(TAG, "No Google account signed in")
                    driveService = null
                    isReady = false
                    lastEmail = null
                    lastSelectedAccountName = null
                    lastSelectedAccountObjName = null
                    lastInitError = "No Google account signed in"
                    lastInitStage = "no_account"
                    completion(Result.failure(Exception("No Google account signed in")))
                    return@execute
                }

                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "🔧 GoogleDriveService initializing")
                val email = account.email
                lastEmail = email
                Log.i(TAG, "📱 Account: ${email ?: "unknown"}")
                Log.i(TAG, "═══════════════════════════════════════")

                lastInitStage = "build_credential"
                // Create credential
                val credential = GoogleAccountCredential.usingOAuth2(
                    context,
                    // appDataFolder-only scope (required for spaces=appDataFolder)
                    listOf(DriveScopes.DRIVE_APPDATA)
                )
                // IMPORTANT:
                // GoogleSignInAccount#getAccount() can be null on some devices/build variants even though the user is signed in.
                // GoogleAccountCredential supports selecting the account by name (email), which is more reliable.
                val accountObj = account.account
                if (accountObj != null && !accountObj.name.isNullOrBlank()) {
                    credential.selectedAccount = accountObj
                    lastSelectedAccountObjName = accountObj.name
                } else {
                    lastSelectedAccountObjName = null
                }

                // Always prefer selecting by email when available; this is more robust across devices/build variants.
                if (!email.isNullOrBlank()) {
                    credential.selectedAccountName = email
                    lastSelectedAccountName = email
                } else {
                    lastSelectedAccountName = null
                }

                if ((credential.selectedAccount == null) && credential.selectedAccountName.isNullOrBlank()) {
                    Log.e(TAG, "Google account is missing (account object + email are empty)")
                    driveService = null
                    isReady = false
                    lastInitError = "Google account is missing (account object + email are empty)"
                    lastInitStage = "missing_account_fields"
                    completion(Result.failure(Exception("Google account is missing")))
                    return@execute
                }

                lastInitError = null
                lastInitStage = "build_drive_service"

                // Build Drive service
                driveService = Drive.Builder(
                    AndroidHttp.newCompatibleTransport(),
                    GsonFactory.getDefaultInstance(),
                    credential
                )
                    .setApplicationName("StoreWise")
                    .build()

                // Verify access to appDataFolder (hidden folder, always exists)
                lastInitStage = "ensure_appdata"
                ensureAppDataFolder { folderResult ->
                    if (folderResult.isSuccess) {
                        isReady = true
                        lastInitStage = "ready"
                        Log.i(TAG, "✅ Google Drive initialized successfully (using hidden appDataFolder)")
                        completion(Result.success("available"))
                    } else {
                        Log.e(TAG, "❌ Failed to access appDataFolder: ${folderResult.exceptionOrNull()?.message}")
                        // Mark service unavailable so ck_status won't claim 'available'
                        driveService = null
                        isReady = false
                        val ex = folderResult.exceptionOrNull()
                        lastInitError = if (ex == null) {
                            "Unknown error"
                        } else {
                            val stack = Log.getStackTraceString(ex)
                            val stackShort = if (stack.length > 1400) stack.take(1400) + "…" else stack
                            "${ex::class.java.name}: ${ex.message ?: ""}\n$stackShort"
                        }
                        lastInitStage = "ensure_appdata_failed"
                        completion(folderResult)
                    }
                }
            } catch (e: com.google.api.client.googleapis.extensions.android.gms.auth.UserRecoverableAuthIOException) {
                // Pass the auth exception back so MainActivity can handle it
                Log.w(TAG, "⚠️ User consent required")
                driveService = null
                isReady = false
                lastInitError = "${e::class.java.name}: ${e.message ?: e.toString()}"
                lastInitStage = "recoverable_auth"
                completion(Result.failure(e))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Initialization failed: ${e.message}", e)
                driveService = null
                isReady = false
                val stack = Log.getStackTraceString(e)
                val stackShort = if (stack.length > 1400) stack.take(1400) + "…" else stack
                lastInitError = "${e::class.java.name}: ${e.message ?: ""}\n$stackShort"
                lastInitStage = "exception"
                completion(Result.failure(e))
            }
        }
    }

    fun debugState(completion: (Result<Map<String, Any?>>) -> Unit) {
        executor.execute {
            try {
                completion(
                    Result.success(
                        mapOf(
                            "isReady" to isReady,
                            "hasDriveService" to (driveService != null),
                            "lastEmail" to (lastEmail ?: ""),
                            "selectedAccountName" to (lastSelectedAccountName ?: ""),
                            "selectedAccountObjName" to (lastSelectedAccountObjName ?: ""),
                            "lastInitError" to (lastInitError ?: ""),
                            "lastInitStage" to (lastInitStage ?: ""),
                        )
                    )
                )
            } catch (e: Exception) {
                completion(Result.failure(e))
            }
        }
    }
    
    private fun ensureAppDataFolder(completion: (Result<String>) -> Unit) {
        executor.execute {
            try {
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }

                // Verify access to appDataFolder by attempting to list files
                // appDataFolder is a special reserved folder that always exists
                // NOTE: Avoid setQ() here; some devices/builds have thrown IllegalArgumentException during init.
                // Scoping via spaces="appDataFolder" is sufficient for a health check.
                val listRequest = drive.files().list()
                    .setSpaces("appDataFolder")
                    .setFields("files(id, name)")
                    .setPageSize(1) // Just verify access, don't need all files
                
                listRequest.execute()
                
                Log.i(TAG, "✅ AppDataFolder access verified (hidden folder)")
                completion(Result.success("ready"))
            } catch (e: com.google.api.client.googleapis.extensions.android.gms.auth.UserRecoverableAuthIOException) {
                // Pass the auth exception back
                Log.w(TAG, "⚠️ User consent required in ensureAppDataFolder")
                completion(Result.failure(e))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Failed to access appDataFolder: ${e.message}", e)
                completion(Result.failure(e))
            }
        }
    }
    
    // MARK: - Status
    
    fun status(completion: (Result<String>) -> Unit) {
        executor.execute {
            try {
                if (driveService == null || !isReady) {
                    completion(Result.success("notAvailable"))
                    return@execute
                }
                completion(Result.success("available"))
            } catch (e: Exception) {
                completion(Result.failure(e))
            }
        }
    }
    
    // MARK: - Push Operations (preserving exact SQLite format)
    
    fun pushOperations(
        table: String,
        records: List<Map<String, Any?>>,
        completion: (Result<List<String>>) -> Unit
    ) {
        executor.execute {
            try {
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "📤 PUSH OPERATIONS - Table: $table")
                Log.i(TAG, "   Records count: ${records.size}")
                if (records.isNotEmpty()) {
                    val sampleUUIDs = records.take(3).mapNotNull { it["uuid"] as? String }
                    Log.i(TAG, "   Sample UUIDs: ${sampleUUIDs.joinToString(", ")}${if (records.size > 3) "..." else ""}")
                }
                Log.i(TAG, "═══════════════════════════════════════")
                
                // Get or create records file for this table
                val fileName = "$RECORDS_FILE_PREFIX$table$RECORDS_FILE_SUFFIX"
                val fileId = findOrCreateRecordsFile(drive, fileName, APP_DATA_FOLDER)
                
                if (fileId == null) {
                    completion(Result.failure(Exception("Failed to create records file")))
                    return@execute
                }
                
                // Read existing records
                val existingRecords = readRecordsFile(drive, fileId)
                Log.i(TAG, "   Read ${existingRecords.size} existing records from Drive")
                val recordsMap = existingRecords.associateBy { it.getString("uuid") }.toMutableMap()
                
                // Update or add records
                val savedUUIDs = mutableListOf<String>()
                for (record in records) {
                    val uuid = record["uuid"] as? String ?: continue
                    val jsonRecord = convertToJSONObject(record)
                    recordsMap[uuid] = jsonRecord
                    savedUUIDs.add(uuid)
                }
                
                // Write back to Drive
                val allRecords = recordsMap.values.toList()
                Log.i(TAG, "   Writing ${allRecords.size} total records to Drive (${savedUUIDs.size} new/updated)")
                
                // Log sample of what we're writing
                if (allRecords.isNotEmpty()) {
                    try {
                        val sampleRecord = allRecords.first()
                        val sampleKeys = sampleRecord.keys().asSequence().take(5).joinToString(", ")
                        val sampleUUID = sampleRecord.optString("uuid", "no-uuid")
                        Log.i(TAG, "   Sample record being written - UUID: $sampleUUID, Keys: $sampleKeys...")
                    } catch (e: Exception) {
                        Log.w(TAG, "   Could not log sample record: ${e.message}")
                    }
                }
                
                val writeStartTime = System.currentTimeMillis()
                writeRecordsFile(drive, fileId, allRecords)
                val writeDuration = System.currentTimeMillis() - writeStartTime
                
                // Verify the write by reading back immediately
                try {
                    val verifyRecords = readRecordsFile(drive, fileId)
                    Log.i(TAG, "   ✅ Verification: Read back ${verifyRecords.size} records from Drive")
                    if (verifyRecords.size != allRecords.size) {
                        Log.w(TAG, "   ⚠️ WARNING: Record count mismatch! Written: ${allRecords.size}, Read back: ${verifyRecords.size}")
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "   Could not verify write: ${e.message}")
                }
                
                // Verify file was updated by reading its metadata
                try {
                    val updatedFile = drive.files().get(fileId).setFields("id, name, modifiedTime").execute()
                    val updatedModifiedTime = updatedFile.modifiedTime?.value ?: 0L
                    val updatedDate = if (updatedModifiedTime > 0) java.util.Date(updatedModifiedTime).toString() else "unknown"
                    Log.i(TAG, "   File updated - Modified time: $updatedModifiedTime ($updatedDate)")
                } catch (e: Exception) {
                    Log.w(TAG, "   Could not verify file update: ${e.message}")
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "✅ PUSH SUCCESS - Table: $table")
                Log.i(TAG, "   File ID: $fileId")
                Log.i(TAG, "   Records pushed: ${savedUUIDs.size}")
                Log.i(TAG, "   Total records in file: ${allRecords.size}")
                Log.i(TAG, "   Write duration: ${writeDuration}ms")
                Log.i(TAG, "═══════════════════════════════════════")
                completion(Result.success(savedUUIDs))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Push failed: ${e.message}", e)
                completion(Result.failure(e))
            }
        }
    }
    
    private fun findOrCreateRecordsFile(drive: Drive, fileName: String, parentId: String): String? {
        try {
            // Search for existing file in appDataFolder
            // In appDataFolder scope, parents filtering is unnecessary and can cause odd API errors.
            val query = "name='$fileName' and trashed=false"
            val listRequest = drive.files().list()
                .setQ(query)
                .setSpaces("appDataFolder")
                .setFields("files(id, name)")
            
            val fileList: FileList = listRequest.execute()
            
            if (fileList.files.isNotEmpty()) {
                return fileList.files[0].id
            }
            
            // Create file if it doesn't exist
            val fileMetadata = File()
            fileMetadata.name = fileName
            fileMetadata.parents = listOf(parentId)
            
            // Create empty JSON array as initial content
            val emptyArray = JSONArray()
            val content = ByteArrayInputStream(emptyArray.toString().toByteArray())
            
            val file = drive.files().create(fileMetadata, com.google.api.client.http.InputStreamContent(
                "application/json", content
            ))
                .setFields("id, name")
                .execute()
            
            Log.i(TAG, "✅ Created records file: $fileName (${file.id})")
            return file.id
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error finding/creating records file $fileName: ${e.message}", e)
            return null
        }
    }
    
    private fun readRecordsFile(drive: Drive, fileId: String): List<JSONObject> {
        try {
            val outputStream = ByteArrayOutputStream()
            drive.files().get(fileId).executeMediaAndDownloadTo(outputStream)
            val content = outputStream.toString("UTF-8")
            
            if (content.isBlank()) {
                Log.i(TAG, "   File $fileId is empty")
                return emptyList()
            }
            
            // Log content size for debugging
            Log.d(TAG, "   Read ${content.length} bytes from file $fileId")
            
            val jsonArray = JSONArray(content)
            val records = mutableListOf<JSONObject>()
            for (i in 0 until jsonArray.length()) {
                records.add(jsonArray.getJSONObject(i))
            }
            
            Log.d(TAG, "   Parsed ${records.size} records from JSON array")
            return records
        } catch (e: org.json.JSONException) {
            Log.e(TAG, "❌ JSON parsing error reading records file $fileId: ${e.message}", e)
            Log.e(TAG, "   This might indicate corrupted data in Drive")
            return emptyList()
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error reading records file $fileId: ${e.message}", e)
            return emptyList()
        }
    }
    
    private fun writeRecordsFile(drive: Drive, fileId: String, records: List<JSONObject>) {
        try {
            val jsonArray = JSONArray()
            for (record in records) {
                jsonArray.put(record)
            }
            
            val content = ByteArrayInputStream(jsonArray.toString().toByteArray())
            drive.files().update(
                fileId,
                null,
                com.google.api.client.http.InputStreamContent("application/json", content)
            ).execute()
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error writing records file: ${e.message}", e)
            throw e
        }
    }
    
    // MARK: - Pull Operations (preserving exact SQLite format)
    
    fun fetchDeltas(
        sinceToken: String?,
        completion: (Result<Pair<Map<String, Any>, String?>>) -> Unit
    ) {
        executor.execute {
            try {
                if (!isReady) {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "📥 FETCH DELTAS - Google Drive")
                Log.i(TAG, "   Requested token: ${sinceToken ?: "null"}")
                
                // Read metadata to get last sync token
                val metadataFileId = findOrCreateMetadataFile(drive, APP_DATA_FOLDER)
                val metadata = readMetadataFile(drive, metadataFileId)
                val lastToken = metadata.optString("lastToken", null)
                Log.i(TAG, "   Stored token: ${lastToken ?: "null"}")
                
                // If sinceToken is provided and different from lastToken, use it
                val tokenToUse = sinceToken ?: lastToken
                Log.i(TAG, "   Using token: ${tokenToUse ?: "null (full sync)"}")
                Log.i(TAG, "═══════════════════════════════════════")
                
                // Get all record files from appDataFolder
                // NOTE: For appDataFolder, filtering by parents can be fragile; spaces="appDataFolder" is the correct scoping.
                val query = "trashed=false and name contains '$RECORDS_FILE_PREFIX' and name contains '$RECORDS_FILE_SUFFIX'"
                val listRequest = drive.files().list()
                    .setQ(query)
                    .setSpaces("appDataFolder")
                    .setFields("files(id, name, modifiedTime)")
                
                val fileList: FileList = listRequest.execute()
                
                val changes = mutableListOf<Map<String, Any?>>()
                val deletions = mutableListOf<String>()
                
                // IMPORTANT: correctness > micro-optimizations.
                // appDataFolder changes are file-based; filtering by modifiedTime/token can miss updates
                // when different tables are edited at different times (e.g. categories change after items).
                // So we always read all records_*.json files each pull.
                Log.i(TAG, "   Found ${fileList.files.size} record files (reading all)")
                
                for (file in fileList.files) {
                    val fileId = file.id
                    val fileName = file.name
                    if (fileId.isNullOrBlank() || fileName.isNullOrBlank()) {
                        Log.w(TAG, "   ⚠️ Skipping Drive file with missing id/name (id=$fileId, name=$fileName)")
                        continue
                    }
                    val tableName = fileName.removePrefix(RECORDS_FILE_PREFIX).removeSuffix(RECORDS_FILE_SUFFIX)
                    
                    // Get file modified time in milliseconds
                    val fileModified = file.modifiedTime?.value ?: 0L
                    val fileModifiedDate = if (fileModified > 0) java.util.Date(fileModified).toString() else "unknown"
                    
                    val shouldSync = true
                    
                    Log.i(TAG, "   File: $fileName (table: $tableName)")
                    Log.i(TAG, "      File ID: ${file.id}")
                    Log.i(TAG, "      File modified: $fileModified ($fileModifiedDate)")
                    Log.i(TAG, "      Should sync: $shouldSync (always read all files)")
                    
                    if (shouldSync) {
                        val readStartTime = System.currentTimeMillis()
                        val records = readRecordsFile(drive, fileId)
                        val readDuration = System.currentTimeMillis() - readStartTime
                        Log.i(TAG, "      ✅ Reading file - Found ${records.size} records in ${readDuration}ms")
                        
                        // Log sample record UUIDs for debugging
                        if (records.isNotEmpty()) {
                            val sampleUUIDs = records.take(3).mapNotNull { 
                                try { it.getString("uuid") } catch (e: Exception) { null }
                            }
                            Log.i(TAG, "      Sample UUIDs: ${sampleUUIDs.joinToString(", ")}${if (records.size > 3) "..." else ""}")
                            
                            // Log a sample record to verify data structure
                            try {
                                val sampleRecord = records[0]
                                val sampleKeys = sampleRecord.keys().asSequence().take(5).joinToString(", ")
                                Log.i(TAG, "      Sample record keys: $sampleKeys...")
                            } catch (e: Exception) {
                                Log.w(TAG, "      Could not log sample record: ${e.message}")
                            }
                        } else {
                            Log.w(TAG, "      ⚠️ File exists but contains no records!")
                        }
                        
                        // Add all records to changes list
                        var recordsAdded = 0
                        for (record in records) {
                            try {
                                val recordMap = convertFromJSONObject(record).toMutableMap()
                                recordMap["recordType"] = mapTableToRecordType(tableName)
                                changes.add(recordMap)
                                recordsAdded++
                            } catch (e: Exception) {
                                Log.e(TAG, "      ❌ Failed to convert record: ${e.message}")
                            }
                        }
                        Log.i(TAG, "      ✅ Added $recordsAdded records to changes list")
                    } else {
                        Log.i(TAG, "      ⏭️ Skipping file - no changes since last sync")
                    }
                }
                
                // Generate new token (use current timestamp)
                val newToken = System.currentTimeMillis().toString()
                
                // Update metadata
                metadata.put("lastToken", newToken)
                writeMetadataFile(drive, metadataFileId, metadata)
                
                val response = mapOf(
                    "changes" to changes,
                    "deletions" to deletions,
                    "nextToken" to newToken
                )
                
                // Log changes by type
                val changesByType = mutableMapOf<String, Int>()
                for (change in changes) {
                    val recordType = change["recordType"] as? String ?: "Unknown"
                    changesByType[recordType] = (changesByType[recordType] ?: 0) + 1
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "✅ FETCH DELTAS SUCCESS")
                Log.i(TAG, "   Changes: ${changes.size}")
                if (changesByType.isNotEmpty()) {
                    Log.i(TAG, "   Changes by type: ${changesByType.entries.joinToString(", ") { "${it.key}: ${it.value}" }}")
                }
                Log.i(TAG, "   Deletions: ${deletions.size}")
                Log.i(TAG, "   New token: $newToken")
                Log.i(TAG, "═══════════════════════════════════════")
                completion(Result.success(Pair(response, newToken)))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Pull failed: ${e.message}", e)
                completion(Result.failure(e))
            }
        }
    }
    
    private fun findOrCreateMetadataFile(drive: Drive, parentId: String): String {
        try {
            // In appDataFolder scope, parents filtering is unnecessary and can cause odd API errors.
            val query = "name='$METADATA_FILE_NAME' and trashed=false"
            val listRequest = drive.files().list()
                .setQ(query)
                .setSpaces("appDataFolder")
                .setFields("files(id, name)")
            
            val fileList: FileList = listRequest.execute()
            
            if (fileList.files.isNotEmpty()) {
                return fileList.files[0].id
            }
            
            // Create metadata file
            val fileMetadata = File()
            fileMetadata.name = METADATA_FILE_NAME
            fileMetadata.parents = listOf(parentId)
            
            val emptyMetadata = JSONObject()
            val content = ByteArrayInputStream(emptyMetadata.toString().toByteArray())
            
            val file = drive.files().create(fileMetadata, com.google.api.client.http.InputStreamContent(
                "application/json", content
            ))
                .setFields("id, name")
                .execute()
            
            return file.id
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error finding/creating metadata file: ${e.message}", e)
            throw e
        }
    }
    
    private fun readMetadataFile(drive: Drive, fileId: String): JSONObject {
        try {
            val outputStream = ByteArrayOutputStream()
            drive.files().get(fileId).executeMediaAndDownloadTo(outputStream)
            val content = outputStream.toString("UTF-8")
            
            if (content.isBlank()) {
                return JSONObject()
            }
            
            return JSONObject(content)
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error reading metadata file: ${e.message}", e)
            return JSONObject()
        }
    }
    
    private fun writeMetadataFile(drive: Drive, fileId: String, metadata: JSONObject) {
        try {
            val content = ByteArrayInputStream(metadata.toString().toByteArray())
            drive.files().update(
                fileId,
                null,
                com.google.api.client.http.InputStreamContent("application/json", content)
            ).execute()
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error writing metadata file: ${e.message}", e)
            throw e
        }
    }
    
    // MARK: - Delete Operations
    
    fun deleteOperations(
        table: String,
        uuids: List<String>,
        completion: (Result<List<String>>) -> Unit
    ) {
        executor.execute {
            try {
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "🗑️ DELETE OPERATIONS - Table: $table")
                Log.i(TAG, "   UUIDs to delete: ${uuids.size}")
                if (uuids.isNotEmpty()) {
                    Log.i(TAG, "   Sample UUIDs: ${uuids.take(3).joinToString(", ")}${if (uuids.size > 3) "..." else ""}")
                }
                Log.i(TAG, "═══════════════════════════════════════")
                
                val fileName = "$RECORDS_FILE_PREFIX$table$RECORDS_FILE_SUFFIX"
                val fileId = findOrCreateRecordsFile(drive, fileName, APP_DATA_FOLDER)
                
                if (fileId == null) {
                    completion(Result.failure(Exception("Failed to find records file")))
                    return@execute
                }
                
                // Read existing records
                val existingRecords = readRecordsFile(drive, fileId)
                val recordsMap = existingRecords.associateBy { it.getString("uuid") }.toMutableMap()
                
                // Remove deleted records
                val deletedUUIDs = mutableListOf<String>()
                for (uuid in uuids) {
                    if (recordsMap.remove(uuid) != null) {
                        deletedUUIDs.add(uuid)
                    }
                }
                
                // Write back to Drive
                val remainingRecords = recordsMap.values.toList()
                val writeStartTime = System.currentTimeMillis()
                writeRecordsFile(drive, fileId, remainingRecords)
                val writeDuration = System.currentTimeMillis() - writeStartTime
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "✅ DELETE SUCCESS - Table: $table")
                Log.i(TAG, "   Records deleted: ${deletedUUIDs.size}")
                Log.i(TAG, "   Remaining records: ${remainingRecords.size}")
                Log.i(TAG, "   Write duration: ${writeDuration}ms")
                Log.i(TAG, "═══════════════════════════════════════")
                completion(Result.success(deletedUUIDs))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Delete failed: ${e.message}", e)
                completion(Result.failure(e))
            }
        }
    }
    
    // MARK: - Debug/Verification Functions
    
    fun listAllFiles(completion: (Result<List<Map<String, Any>>>) -> Unit) {
        executor.execute {
            try {
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                
                // In appDataFolder scope, parents filtering is unnecessary and can cause odd API errors.
                val query = "trashed=false"
                val listRequest = drive.files().list()
                    .setQ(query)
                    .setSpaces("appDataFolder")
                    .setFields("files(id, name, modifiedTime, size)")
                
                val fileList: FileList = listRequest.execute()
                val files = fileList.files.map { file ->
                    mapOf(
                        "id" to (file.id ?: ""),
                        "name" to (file.name ?: ""),
                        "modifiedTime" to (file.modifiedTime?.value ?: 0L),
                        "modifiedDate" to (if (file.modifiedTime?.value != null) java.util.Date(file.modifiedTime.value).toString() else "unknown"),
                        "size" to (file.size ?: 0L)
                    )
                }
                
                Log.i(TAG, "═══════════════════════════════════════")
                Log.i(TAG, "📋 LIST ALL FILES - Found ${files.size} files")
                for (file in files) {
                    Log.i(TAG, "   File: ${file["name"]} (ID: ${file["id"]})")
                    Log.i(TAG, "      Modified: ${file["modifiedDate"]} (${file["modifiedTime"]})")
                    Log.i(TAG, "      Size: ${file["size"]} bytes")
                }
                Log.i(TAG, "═══════════════════════════════════════")
                
                completion(Result.success(files))
            } catch (e: Exception) {
                Log.e(TAG, "❌ Failed to list files: ${e.message}", e)
                completion(Result.failure(e))
            }
        }
    }

    /** Deletes all files in appDataFolder (records_*.json, sync_metadata.json, img_*). */
    fun resetAppDataFolder(completion: (Result<Map<String, Any>>) -> Unit) {
        executor.execute {
            try {
                if (!isReady) {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }
                val drive = driveService ?: run {
                    completion(Result.failure(Exception("Drive service not initialized")))
                    return@execute
                }

                var pageToken: String? = null
                var total = 0
                var deleted = 0
                val failures = mutableListOf<Map<String, Any>>()

                do {
                    val listRequest = drive.files().list()
                        .setSpaces("appDataFolder")
                        .setPageSize(1000)
                        .setPageToken(pageToken)
                        .setFields("nextPageToken, files(id, name)")

                    val fileList: FileList = listRequest.execute()
                    val files = fileList.files ?: emptyList()
                    total += files.size
                    for (file in files) {
                        val id = file.id
                        val name = file.name ?: "(unknown)"
                        if (id.isNullOrBlank()) continue
                        try {
                            drive.files().delete(id).execute()
                            deleted++
                        } catch (e: Exception) {
                            Log.w(TAG, "Failed to delete Drive file $name ($id): ${e.message}")
                            failures.add(
                                mapOf(
                                    "name" to name,
                                    "id" to id,
                                    "error" to (e.javaClass.simpleName + ": " + (e.message ?: ""))
                                )
                            )
                        }
                    }
                    pageToken = fileList.nextPageToken
                } while (!pageToken.isNullOrBlank())

                completion(
                    Result.success(
                        mapOf(
                            "total" to total,
                            "deleted" to deleted,
                            "failed" to failures
                        )
                    )
                )
            } catch (e: Exception) {
                completion(Result.failure(e))
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private fun mapTableToRecordType(table: String): String {
        return when (table) {
            "translations" -> "Translations"
            "items" -> "Items"
            "locations" -> "Locations"
            "loc_categories" -> "LocCategories"
            "loc_specs" -> "LocSpecs"
            "loc_spec_values" -> "LocSpecValues"
            else -> table.capitalize()
        }
    }
    
    private fun convertToJSONObject(record: Map<String, Any?>): JSONObject {
        val json = JSONObject()
        for ((key, value) in record) {
            when (value) {
                null -> json.put(key, JSONObject.NULL)
                is String -> json.put(key, value)
                is Int -> json.put(key, value)
                is Long -> json.put(key, value)
                is Double -> json.put(key, value)
                is Float -> json.put(key, value.toDouble())
                is Boolean -> json.put(key, if (value) 1 else 0) // SQLite format: 0/1
                else -> json.put(key, value.toString())
            }
        }
        return json
    }
    
    private fun convertFromJSONObject(json: JSONObject): Map<String, Any?> {
        val map = mutableMapOf<String, Any?>()
        val keys = json.keys()
        while (keys.hasNext()) {
            val key = keys.next()
            val value = json.get(key)
            when {
                value == JSONObject.NULL -> map[key] = null
                value is String -> map[key] = value
                value is Int -> map[key] = value
                value is Long -> map[key] = value.toInt()
                value is Double -> map[key] = value
                value is Boolean -> map[key] = if (value) 1 else 0 // SQLite format: 0/1
                else -> map[key] = value.toString()
            }
        }
        return map
    }
}



