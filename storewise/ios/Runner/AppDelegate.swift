import Flutter
import UIKit
import AVFoundation
import CloudKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var cameraViewFactory: NativeCameraViewFactory?
    private var cameraController: CameraController?
    private var cameraChannel: FlutterMethodChannel?
    private var cloudKitChannel: FlutterMethodChannel?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)

        // Register native camera view factory
        guard let controller = window?.rootViewController as? FlutterViewController else {
            print("AppDelegate: Error - FlutterViewController not found")
            return super.application(application, didFinishLaunchingWithOptions: launchOptions)
        }

        let messenger = controller.binaryMessenger
        
        // Create camera channel FIRST
        cameraChannel = FlutterMethodChannel(
            name: "com.example.storewise/camera",
            binaryMessenger: messenger
        )
        print("AppDelegate: Camera channel created")
        
        // Create camera controller with the channel
        cameraController = CameraController(channel: cameraChannel!)
        print("AppDelegate: Camera controller created")
        
        // Create camera view factory
        cameraViewFactory = NativeCameraViewFactory(messenger: messenger)
        cameraViewFactory?.setCameraController(cameraController)
        print("AppDelegate: Camera view factory created and controller set")

        // Register the platform view for the camera
        let registrar = registrar(forPlugin: "com.example.storewise/camera")
        registrar?.register(
            cameraViewFactory!,
            withId: "com.example.storewise/camera"
        )
        print("AppDelegate: Platform view registered")

        // Setup camera method channel handler
        cameraChannel?.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            self?.handleCameraMethodCall(call: call, result: result)
        }
        print("AppDelegate: Method call handler set")
        
        // Setup CloudKit channel
        cloudKitChannel = FlutterMethodChannel(
            name: "com.example.storewise/cloudkit",
            binaryMessenger: messenger
        )
        cloudKitChannel?.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            self?.handleCloudKitMethodCall(call: call, result: result)
        }
        print("AppDelegate: CloudKit channel created")
        
        // Register for remote notifications
        application.registerForRemoteNotifications()

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    // Override methods to properly handle plugin registration
    override func registrar(forPlugin pluginKey: String) -> FlutterPluginRegistrar? {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            return super.registrar(forPlugin: pluginKey)
        }
        return controller.registrar(forPlugin: pluginKey)
    }

    override func hasPlugin(_ pluginKey: String) -> Bool {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            return super.hasPlugin(pluginKey)
        }
        return controller.hasPlugin(pluginKey)
    }

    override func valuePublished(byPlugin pluginKey: String) -> NSObject? {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            return super.valuePublished(byPlugin: pluginKey)
        }
        return controller.valuePublished(byPlugin: pluginKey)
    }

    private func handleCameraMethodCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
        print("AppDelegate: Method call received: \(call.method)")

        guard let controller = cameraController else {
            print("AppDelegate: ERROR - Camera controller is nil!")
            result(FlutterError(
                code: "NO_CONTROLLER",
                message: "Camera controller not initialized",
                details: nil
            ))
            return
        }

        switch call.method {
        case "checkCameraPermission":
            print("AppDelegate: Handling checkCameraPermission")
            checkCameraPermission(result: result)
            
        case "initialize":
            print("AppDelegate: Handling initialize")
            controller.initialize(result: result)
            
        case "startPreview":
            print("AppDelegate: Handling startPreview")
            let args = call.arguments as? [String: Any]
            let overlayText = args?["overlayText"] as? String
            controller.startPreview(result: result, overlayText: overlayText)
            
        case "takePicture":
            print("AppDelegate: Handling takePicture")
            print("AppDelegate: Session running: \(controller.isSessionRunning())")
            print("AppDelegate: Photo output initialized: \(controller.isPhotoOutputInitialized())")
            controller.takePicture(result: result)
            
        case "dispose":
            print("AppDelegate: Handling dispose")
            controller.dispose(result: result)
            
        default:
            print("AppDelegate: Method not implemented: \(call.method)")
            result(FlutterMethodNotImplemented)
        }
    }

    private func checkCameraPermission(result: @escaping FlutterResult) {
        print("AppDelegate: checkCameraPermission called")
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        print("AppDelegate: Current permission status: \(status.rawValue)")
        
        switch status {
        case .authorized:
            print("AppDelegate: Permission already authorized")
            result(true)
            
        case .notDetermined:
            print("AppDelegate: Requesting permission")
            AVCaptureDevice.requestAccess(for: .video) { granted in
                print("AppDelegate: Permission request result: \(granted)")
                DispatchQueue.main.async {
                    if granted {
                        self.cameraChannel?.invokeMethod("onCameraPermissionGranted", arguments: nil)
                    } else {
                        self.cameraChannel?.invokeMethod("onCameraPermissionDenied", arguments: nil)
                    }
                    result(granted)
                }
            }
            
        case .denied, .restricted:
            print("AppDelegate: Permission denied or restricted")
            result(false)
            
        @unknown default:
            print("AppDelegate: Unknown permission status")
            result(false)
        }
    }

    override func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey : Any] = [:]
    ) -> Bool {
        print("Deep link received: \(url.absoluteString)")
        if let scheme = url.scheme, scheme.lowercased() == "storewise-debug" {
            print("Scheme matched: \(scheme)")
            let controller = window?.rootViewController as? FlutterViewController
            if controller == nil {
                print("Error: FlutterViewController not found")
                return false
            }
            let channel = FlutterMethodChannel(
                name: "app.channel.shared.data",
                binaryMessenger: controller!.binaryMessenger
            )
            print("Invoking handleDeepLink with URL: \(url.absoluteString)")
            channel.invokeMethod("handleDeepLink", arguments: url.absoluteString)
            return true
        }
        print("Scheme not matched or invalid URL")
        return false
    }
    
    // MARK: - CloudKit Methods
    
    private func handleCloudKitMethodCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
        let service = CloudKitService.shared
        
        switch call.method {
        case "ck_init":
            service.initialize { serviceResult in
                switch serviceResult {
                case .success(let status):
                    result(status)
                case .failure(let error):
                    result(FlutterError(code: "INIT_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        case "ck_pushOps":
            guard let args = call.arguments as? [String: Any],
                  let table = args["table"] as? String,
                  let records = args["records"] as? [[String: Any]] else {
                result(FlutterError(code: "INVALID_ARGS", message: "Invalid arguments", details: nil))
                return
            }
            service.pushOperations(table: table, records: records) { serviceResult in
                switch serviceResult {
                case .success(let uuids):
                    result(uuids)
                case .failure(let error):
                    result(FlutterError(code: "PUSH_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        case "ck_fetchDeltas":
            let args = call.arguments as? [String: Any]
            let sinceToken = args?["sinceToken"] as? String
            service.fetchDeltas(sinceToken: sinceToken) { serviceResult in
                switch serviceResult {
                case .success(let (response, _)):
                    result(response)
                case .failure(let error):
                    result(FlutterError(code: "FETCH_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        case "ck_subscribe":
            service.subscribe { serviceResult in
                switch serviceResult {
                case .success:
                    result(true)
                case .failure(let error):
                    result(FlutterError(code: "SUBSCRIBE_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        case "ck_deleteOps":
            guard let args = call.arguments as? [String: Any],
                  let table = args["table"] as? String,
                  let uuids = args["uuids"] as? [String] else {
                result(FlutterError(code: "INVALID_ARGS", message: "Invalid arguments", details: nil))
                return
            }
            service.deleteOperations(table: table, uuids: uuids) { serviceResult in
                switch serviceResult {
                case .success(let deleted):
                    result(deleted)
                case .failure(let error):
                    result(FlutterError(code: "DELETE_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        case "ck_status":
            service.status { serviceResult in
                switch serviceResult {
                case .success(let status):
                    result(status)
                case .failure(let error):
                    result(FlutterError(code: "STATUS_ERROR", message: error.localizedDescription, details: nil))
                }
            }
            
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // MARK: - Remote Notifications
    
    override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        print("AppDelegate: Registered for remote notifications")
    }
    
    override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("AppDelegate: Failed to register for remote notifications: \(error.localizedDescription)")
    }
    
    override func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable : Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        let notification = CKNotification(fromRemoteNotificationDictionary: userInfo)
        
        if let subscriptionID = notification?.subscriptionID, subscriptionID == "UserDataSubscription" {
            // CloudKit subscription notification
            print("AppDelegate: Received CloudKit subscription notification")
            cloudKitChannel?.invokeMethod("onCloudKitNotification", arguments: nil)
            completionHandler(.newData)
        } else {
            completionHandler(.noData)
        }
    }
}
