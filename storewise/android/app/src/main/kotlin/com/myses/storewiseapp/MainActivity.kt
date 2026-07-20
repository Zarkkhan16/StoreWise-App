package com.myses.storewiseapp

import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.util.Log
import com.google.api.client.extensions.android.http.AndroidHttp
import com.google.api.client.googleapis.extensions.android.gms.auth.GoogleAccountCredential
import com.google.api.client.googleapis.extensions.android.gms.auth.UserRecoverableAuthIOException
import com.google.api.client.json.gson.GsonFactory
import com.google.api.services.drive.DriveScopes
import com.google.android.gms.auth.api.signin.GoogleSignIn
import com.google.android.gms.auth.api.signin.GoogleSignInAccount
import com.google.android.gms.auth.api.signin.GoogleSignInClient
import com.google.android.gms.auth.api.signin.GoogleSignInOptions
import com.google.android.gms.common.api.ApiException
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.storewise/camera"
    private val DRIVE_CHANNEL = "com.example.storewise/cloudkit" // Same channel name as iOS for compatibility
    private var cameraController: CameraController? = null
    private val REQUEST_CODE_PERMISSIONS = 10
    private val REQUEST_CODE_GOOGLE_SIGN_IN = 11
    private val REQUEST_CODE_DRIVE_SCOPES = 12
    private val REQUEST_AUTHORIZATION = 1001
    private val REQUIRED_PERMISSIONS = arrayOf(android.Manifest.permission.CAMERA)
    private var googleSignInClient: GoogleSignInClient? = null
    private var googleDriveService: GoogleDriveService? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        println("MainActivity: configureFlutterEngine called")
        
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        cameraController = CameraController(context, channel)
        println("MainActivity: CameraController initialized")

        // Register the camera view factory
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "com.example.storewise/camera",
            object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                override fun create(context: android.content.Context, viewId: Int, args: Any?): PlatformView {
                    println("MainActivity: CameraView factory create called (viewId=$viewId)")
                    return CameraView(context, viewId, cameraController)
                }
            }
        )
        println("MainActivity: CameraView factory registered")

        // Set up method channel for permission handling and camera bridge
        channel.setMethodCallHandler { call, result ->
            println("MainActivity: MethodChannel call: ${call.method}")
            when (call.method) {
                "checkCameraPermission" -> {
                    if (allPermissionsGranted()) {
                        println("MainActivity: Camera permission already granted")
                        result.success(true)
                    } else {
                        println("MainActivity: Requesting camera permission")
                        ActivityCompat.requestPermissions(
                            this, REQUIRED_PERMISSIONS, REQUEST_CODE_PERMISSIONS
                        )
                        result.success(false)
                    }
                }
                // Camera bridge methods:
                "initialize" -> {
                    println("MainActivity: CameraController initialize called")
                    cameraController?.initialize(result)
                }
                "startPreview" -> {
                    println("MainActivity: CameraController startPreview called")
                    val overlayText = call.argument<String>("overlayText")
                    cameraController?.startPreview(result, overlayText)
                }
                "takePicture" -> {
                    println("MainActivity: CameraController takePicture called")
                    cameraController?.takePicture(result)
                }
                "dispose" -> {
                    println("MainActivity: CameraController dispose called")
                    cameraController?.dispose(result)
                }
                else -> result.notImplemented()
            }
        }
        
        // Set up Google Drive method channel
        setupGoogleDriveChannel(flutterEngine)
    }
    
    private fun setupGoogleDriveChannel(flutterEngine: FlutterEngine) {
        val driveChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DRIVE_CHANNEL)
        googleDriveService = GoogleDriveService.getInstance(this)
        
        // Initialize Google Sign-In
        // Note: For Google Drive API, you may need to add serverClientId (Web OAuth client ID)
        // To add it, uncomment and replace with your Web client ID:
        // val webClientId = "YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com"
        try {
            val gsoBuilder = GoogleSignInOptions.Builder(GoogleSignInOptions.DEFAULT_SIGN_IN)
                .requestEmail()
                // Use appDataFolder-only scope (least privilege) – required for spaces=appDataFolder access.
                .requestScopes(com.google.android.gms.common.api.Scope(DriveScopes.DRIVE_APPDATA))
            
            // Uncomment to use Web client ID for ID token (optional, but recommended for Drive API)
            // gsoBuilder.requestIdToken(webClientId)
            
            val gso = gsoBuilder.build()
            googleSignInClient = GoogleSignIn.getClient(this, gso)
            Log.i("MainActivity", "Google Sign-In client initialized successfully")
        } catch (e: Exception) {
            Log.e("MainActivity", "Failed to initialize Google Sign-In: ${e.message}", e)
        }
        
        driveChannel.setMethodCallHandler { call, result ->
            println("MainActivity: Google Drive method call: ${call.method}")
            when (call.method) {
                "ck_init" -> {
                    try {
                        // Ensure Google Sign-In client is initialized
                        if (googleSignInClient == null) {
                            Log.w("MainActivity", "Google Sign-In client not initialized, attempting to initialize...")
                            try {
                                val gsoBuilder = GoogleSignInOptions.Builder(GoogleSignInOptions.DEFAULT_SIGN_IN)
                                    .requestEmail()
                                    .requestScopes(com.google.android.gms.common.api.Scope(DriveScopes.DRIVE_APPDATA))
                                
                                // Uncomment to use Web client ID for ID token (optional, but recommended for Drive API)
                                // val webClientId = "YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com"
                                // gsoBuilder.requestIdToken(webClientId)
                                
                                val gso = gsoBuilder.build()
                                googleSignInClient = GoogleSignIn.getClient(this, gso)
                                Log.i("MainActivity", "Google Sign-In client initialized successfully")
                            } catch (e: Exception) {
                                Log.e("MainActivity", "Failed to initialize Google Sign-In client: ${e.message}", e)
                                result.error("INIT_ERROR", "Failed to initialize Google Sign-In: ${e.message}", null)
                                return@setMethodCallHandler
                            }
                        }
                        
                        // Check if already signed in
                        var account = GoogleSignIn.getLastSignedInAccount(this)
                        
                        // If no account found via Google Sign-In, try to get accounts from AccountManager
                        if (account == null) {
                            Log.i("MainActivity", "No account from Google Sign-In, checking device accounts...")
                            try {
                                val accountManager = android.accounts.AccountManager.get(this)
                                val accounts = accountManager.getAccountsByType("com.google")
                                if (accounts.isNotEmpty()) {
                                    Log.i("MainActivity", "Found ${accounts.size} Google account(s) on device")
                                    // Try to use the first Google account
                                    val firstAccount = accounts[0]
                                    Log.i("MainActivity", "Attempting to use account: ${firstAccount.name}")
                                    
                                    // Create a GoogleSignInAccount from the Account object
                                    // We'll need to trigger sign-in to properly authenticate
                                    // But first, let's try to see if we can use it directly
                                    account = null // Will trigger sign-in below
                                } else {
                                    Log.w("MainActivity", "No Google accounts found on device")
                                }
                            } catch (e: Exception) {
                                Log.w("MainActivity", "Could not access device accounts: ${e.message}")
                            }
                        }
                        
                        if (account != null) {
                            Log.i("MainActivity", "Found existing Google account, initializing Drive service...")

                            // Ensure we actually have the required Drive scope; otherwise request it.
                            val requiredScope = com.google.android.gms.common.api.Scope(DriveScopes.DRIVE_APPDATA)
                            if (!GoogleSignIn.hasPermissions(account, requiredScope)) {
                                Log.i("MainActivity", "Drive scope not granted yet, requesting permissions...")
                                pendingInitResult = result
                                GoogleSignIn.requestPermissions(
                                    this,
                                    REQUEST_CODE_DRIVE_SCOPES,
                                    account,
                                    requiredScope
                                )
                                return@setMethodCallHandler
                            }

                            googleDriveService?.initialize(account) { serviceResult ->
                                serviceResult.fold(
                                    onSuccess = { status ->
                                        Log.i("MainActivity", "✅ Drive service initialized: $status")
                                        result.success(status)
                                    },
                                    onFailure = { error ->
                                        if (error is UserRecoverableAuthIOException) {
                                            // Launch the consent dialog
                                            Log.i("MainActivity", "🔐 Launching authorization dialog...")
                                            startActivityForResult(error.intent, REQUEST_AUTHORIZATION)
                                            // Store result callback for after permission is granted
                                            pendingInitResult = result
                                        } else {
                                            Log.e("MainActivity", "❌ Drive service initialization failed: ${error.message}")
                                            result.error("INIT_ERROR", error.toString(), null)
                                        }
                                    }
                                )
                            }
                        } else {
                            // Request sign-in - this will show account picker if multiple accounts exist
                            Log.i("MainActivity", "No Google account found, requesting sign-in...")
                            val signInIntent = googleSignInClient?.signInIntent
                            if (signInIntent != null) {
                                Log.i("MainActivity", "Starting Google Sign-In activity...")
                                // Start sign-in activity - this is async, user will complete it
                                startActivityForResult(signInIntent, REQUEST_CODE_GOOGLE_SIGN_IN)
                                // Store result callback - will be called when sign-in completes
                                pendingInitResult = result

                                // Start timeout timer in case sign-in gets stuck
                                signInTimeoutTimer?.cancel()
                                signInTimeoutTimer = java.util.Timer()
                                signInTimeoutTimer?.schedule(object : java.util.TimerTask() {
                                    override fun run() {
                                        Log.w("MainActivity", "Sign-in timeout - sending error to Flutter")
                                        runOnUiThread {
                                            pendingInitResult?.error("SIGN_IN_TIMEOUT", "Google Sign-In timed out. Please try again.", null)
                                            pendingInitResult = null
                                            signInTimeoutTimer?.cancel()
                                            signInTimeoutTimer = null
                                        }
                                    }
                                }, 30000) // 30 second timeout

                                // Note: We don't return anything here - the result will be sent in onActivityResult
                                // The Dart side will wait for the sign-in to complete
                            } else {
                                Log.e("MainActivity", "Failed to create sign-in intent - googleSignInClient is null")
                                result.error("INIT_ERROR", "Failed to create sign-in intent. Please ensure Google Play Services is installed.", null)
                            }
                        }
                    } catch (e: Exception) {
                        Log.e("MainActivity", "Google Sign-In error: ${e.message}", e)
                        result.error("INIT_ERROR", "Sign-in failed: ${e.message}", null)
                    }
                }
                "ck_status" -> {
                    googleDriveService?.status { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("STATUS_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_pushOps" -> {
                    val args = call.arguments as? Map<*, *>
                    val table = args?.get("table") as? String
                    val rawRecords = args?.get("records") as? List<*>
                    
                    if (table == null || rawRecords == null) {
                        result.error("INVALID_ARGS", "Invalid arguments", null)
                        return@setMethodCallHandler
                    }

                    // Robustly convert Flutter List<dynamic> to List<Map<String, Any?>>
                    val records = rawRecords.mapNotNull { rec ->
                        when (rec) {
                            is Map<*, *> -> {
                                val out = mutableMapOf<String, Any?>()
                                for ((k, v) in rec) {
                                    if (k is String) out[k] = v
                                }
                                out
                            }
                            else -> null
                        }
                    }
                    
                    googleDriveService?.pushOperations(table, records) { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("PUSH_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_fetchDeltas" -> {
                    val args = call.arguments as? Map<*, *>
                    val sinceToken = args?.get("sinceToken") as? String
                    
                    googleDriveService?.fetchDeltas(sinceToken) { serviceResult ->
                        if (serviceResult.isSuccess) {
                            val (response, nextToken) = serviceResult.getOrNull()!!
                            val resultMap = mutableMapOf<String, Any?>()
                            resultMap.putAll(response)
                            resultMap["nextToken"] = nextToken
                            result.success(resultMap)
                        } else {
                            result.error("FETCH_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_deleteOps" -> {
                    val args = call.arguments as? Map<*, *>
                    val table = args?.get("table") as? String
                    val uuids = (args?.get("uuids") as? List<*>)?.mapNotNull { it as? String }
                    
                    if (table == null || uuids == null) {
                        result.error("INVALID_ARGS", "Invalid arguments", null)
                        return@setMethodCallHandler
                    }
                    
                    googleDriveService?.deleteOperations(table, uuids) { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("DELETE_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_subscribe" -> {
                    // Google Drive doesn't have push notifications like CloudKit
                    // We'll rely on periodic sync instead
                    result.success(true)
                }
                "ck_listFiles" -> {
                    // Debug method to list all files in appDataFolder
                    googleDriveService?.listAllFiles { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("LIST_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_debugState" -> {
                    googleDriveService?.debugState { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("DEBUG_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_resetDrive" -> {
                    googleDriveService?.resetAppDataFolder { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("RESET_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_syncImagesUpload" -> {
                    val args = call.arguments as? Map<*, *>
                    val filenames = (args?.get("filenames") as? List<*>)?.mapNotNull { it as? String } ?: emptyList()
                    googleDriveService?.uploadImages(filenames) { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("IMG_UPLOAD_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                "ck_syncImagesDownload" -> {
                    val args = call.arguments as? Map<*, *>
                    val filenames = (args?.get("filenames") as? List<*>)?.mapNotNull { it as? String } ?: emptyList()
                    googleDriveService?.downloadImages(filenames) { serviceResult ->
                        if (serviceResult.isSuccess) {
                            result.success(serviceResult.getOrNull())
                        } else {
                            result.error("IMG_DOWNLOAD_ERROR", serviceResult.exceptionOrNull()?.message ?: "Unknown error", null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    
    private var pendingInitResult: MethodChannel.Result? = null
    private var signInTimeoutTimer: java.util.Timer? = null
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQUEST_CODE_GOOGLE_SIGN_IN) {
            Log.i("MainActivity", "Google Sign-In activity result: resultCode=$resultCode")

            // Google Sign-In can trigger multiple onActivityResult calls during the flow
            // We should only process definitive results and ignore intermediate failures
            if (resultCode != android.app.Activity.RESULT_OK) {
                Log.w("MainActivity", "Google Sign-In result: $resultCode (not OK)")
                // Don't send error immediately - wait for final result or timeout
                // The sign-in flow might still succeed despite intermediate failures
                return
            }
            
            try {
                val account = GoogleSignIn.getSignedInAccountFromIntent(data).getResult(ApiException::class.java)

                if (account == null) {
                    Log.e("MainActivity", "Google Sign-In account is null")
                    pendingInitResult?.error("SIGN_IN_ERROR", "Sign-in succeeded but account is null", null)
                    pendingInitResult = null
                    return
                }

                Log.i("MainActivity", "Google Sign-In successful, initializing Drive service...")
                googleDriveService?.initialize(account) { serviceResult ->
                    serviceResult.fold(
                        onSuccess = { status ->
                            Log.i("MainActivity", "✅ Drive service initialized successfully after sign-in")
                            // Cancel timeout timer
                            signInTimeoutTimer?.cancel()
                            signInTimeoutTimer = null
                            // If there was a pending result from ck_init, notify it
                            pendingInitResult?.success(status)
                            pendingInitResult = null
                        },
                        onFailure = { error ->
                            if (error is UserRecoverableAuthIOException) {
                                // Launch the consent dialog
                                Log.i("MainActivity", "🔐 Launching authorization dialog after sign-in...")
                                startActivityForResult(error.intent, REQUEST_AUTHORIZATION)
                                // Keep the pending result - it will be resolved after permission is granted
                            } else {
                                Log.e("MainActivity", "❌ Drive service initialization failed: ${error.message}")
                                signInTimeoutTimer?.cancel()
                                signInTimeoutTimer = null
                                pendingInitResult?.error("INIT_ERROR", error.toString(), null)
                                pendingInitResult = null
                            }
                        }
                    )
                }
            } catch (e: ApiException) {
                Log.e("MainActivity", "Google Sign-In API error: ${e.statusCode} - ${e.message}", e)
                signInTimeoutTimer?.cancel()
                signInTimeoutTimer = null
                pendingInitResult?.error("SIGN_IN_ERROR", "Sign-in failed: ${e.message}", null)
                pendingInitResult = null
            } catch (e: Exception) {
                Log.e("MainActivity", "Google Sign-In error: ${e.message}", e)
                signInTimeoutTimer?.cancel()
                signInTimeoutTimer = null
                pendingInitResult?.error("SIGN_IN_ERROR", "Sign-in failed: ${e.message}", null)
                pendingInitResult = null
            }
        } else if (requestCode == REQUEST_AUTHORIZATION) {
            if (resultCode == android.app.Activity.RESULT_OK) {
                Log.i("MainActivity", "✅ Authorization granted, retrying initialization...")
                // Retry initialization
                val account = GoogleSignIn.getLastSignedInAccount(this)
                if (account != null) {
                    googleDriveService?.initialize(account) { serviceResult ->
                        serviceResult.fold(
                            onSuccess = { status ->
                                Log.i("MainActivity", "✅ Drive service initialized successfully after permission grant")
                                signInTimeoutTimer?.cancel()
                                signInTimeoutTimer = null
                                // If there was a pending result from ck_init, notify it
                                pendingInitResult?.success(status)
                                pendingInitResult = null
                            },
                            onFailure = { error ->
                                Log.e("MainActivity", "❌ Drive service initialization failed after permission: ${error.message}")
                                pendingInitResult?.error("INIT_ERROR", error.toString(), null)
                                pendingInitResult = null
                            }
                        )
                    }
                } else {
                    Log.e("MainActivity", "No account available after permission grant")
                    pendingInitResult?.error("INIT_ERROR", "No account available after permission grant", null)
                    pendingInitResult = null
                }
            } else {
                Log.e("MainActivity", "❌ User denied Drive access")
                pendingInitResult?.error("AUTH_DENIED", "User denied Drive access", null)
                pendingInitResult = null
            }
        } else if (requestCode == REQUEST_CODE_DRIVE_SCOPES) {
            if (resultCode == android.app.Activity.RESULT_OK) {
                Log.i("MainActivity", "✅ Drive scope granted, retrying initialization...")
                val account = GoogleSignIn.getLastSignedInAccount(this)
                if (account != null) {
                    googleDriveService?.initialize(account) { serviceResult ->
                        serviceResult.fold(
                            onSuccess = { status ->
                                pendingInitResult?.success(status)
                                pendingInitResult = null
                            },
                            onFailure = { error ->
                                pendingInitResult?.error("INIT_ERROR", error.toString(), null)
                                pendingInitResult = null
                            }
                        )
                    }
                } else {
                    pendingInitResult?.error("INIT_ERROR", "No account after scope grant", null)
                    pendingInitResult = null
                }
            } else {
                Log.e("MainActivity", "❌ User denied Drive scope")
                pendingInitResult?.error("AUTH_DENIED", "User denied Drive scope", null)
                pendingInitResult = null
            }
        } else if (requestCode == REQUEST_AUTHORIZATION) {
            if (resultCode == android.app.Activity.RESULT_OK) {
                Log.i("MainActivity", "✅ Authorization granted, retrying initialization...")
                // Retry initialization
                val account = GoogleSignIn.getLastSignedInAccount(this)
                if (account != null) {
                    googleDriveService?.initialize(account) { serviceResult ->
                        serviceResult.fold(
                            onSuccess = { status ->
                                Log.i("MainActivity", "✅ Drive service initialized successfully after permission grant")
                                signInTimeoutTimer?.cancel()
                                signInTimeoutTimer = null
                                // If there was a pending result from ck_init, notify it
                                pendingInitResult?.success(status)
                                pendingInitResult = null
                            },
                            onFailure = { error ->
                                Log.e("MainActivity", "❌ Drive service initialization failed after permission: ${error.message}")
                                pendingInitResult?.error("INIT_ERROR", error.toString(), null)
                                pendingInitResult = null
                            }
                        )
                    }
                } else {
                    Log.e("MainActivity", "No account available after permission grant")
                    pendingInitResult?.error("INIT_ERROR", "No account available after permission grant", null)
                    pendingInitResult = null
                }
            } else {
                Log.e("MainActivity", "❌ User denied Drive access")
                pendingInitResult?.error("AUTH_DENIED", "User denied Drive access", null)
                pendingInitResult = null
            }
        }
    }

    private fun allPermissionsGranted() = REQUIRED_PERMISSIONS.all {
        ContextCompat.checkSelfPermission(baseContext, it) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        println("MainActivity: onRequestPermissionsResult called")
        if (requestCode == REQUEST_CODE_PERMISSIONS) {
            if (allPermissionsGranted()) {
                println("MainActivity: Invoking onCameraPermissionGranted on Dart side")
                MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, CHANNEL)
                    .invokeMethod("onCameraPermissionGranted", null)
            } else {
                println("MainActivity: Invoking onCameraPermissionDenied on Dart side")
                MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, CHANNEL)
                    .invokeMethod("onCameraPermissionDenied", null)
            }
        }
    }

    override fun onDestroy() {
        println("MainActivity: onDestroy called")
        cameraController?.dispose()
        super.onDestroy()
    }
}
