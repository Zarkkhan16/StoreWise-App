import Flutter
import UIKit

class NativeCameraViewFactory: NSObject, FlutterPlatformViewFactory {
    private var messenger: FlutterBinaryMessenger
    private weak var cameraController: CameraController?

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        print("NativeCameraViewFactory: create called with viewId=\(viewId)")
        return NativeCameraView(
            frame: frame,
            viewId: viewId,
            args: args,
            cameraController: cameraController
        )
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }

    func setCameraController(_ controller: CameraController?) {
        print("NativeCameraViewFactory: setCameraController called")
        self.cameraController = controller
    }
}

class NativeCameraView: NSObject, FlutterPlatformView {
    private let containerView: UIView
    private weak var cameraController: CameraController?
    private var previewView: UIView?
    private var overlayView: CameraOverlayView?
    private var isSetup: Bool = false

    init(
        frame: CGRect,
        viewId: Int64,
        args: Any?,
        cameraController: CameraController?
    ) {
        print("NativeCameraView: init called (viewId=\(viewId), frame=\(frame))")
        self.containerView = UIView(frame: frame)
        self.containerView.backgroundColor = .black
        self.cameraController = cameraController
        super.init()

        print("NativeCameraView: CameraController is \(cameraController != nil ? "not nil" : "nil")")

        // Setup views immediately
        setupViews()
    }

    private func setupViews() {
        guard !isSetup else {
            print("NativeCameraView: Already set up")
            return
        }

        guard let controller = cameraController else {
            print("NativeCameraView: ERROR - cameraController is nil!")
            showError("Camera not initialized")
            return
        }

        print("NativeCameraView: Setting up views")

        // Get the preview view and overlay view
        let preview = controller.getPreviewView()
        let overlay = controller.getOverlayView()

        // Store references
        self.previewView = preview
        self.overlayView = overlay

        // Remove from any existing parent before adding
        preview.removeFromSuperview()
        overlay.removeFromSuperview()

        // Set frames to match container
        preview.frame = containerView.bounds
        overlay.frame = containerView.bounds

        // Enable autoresizing
        preview.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // Ensure views are visible
        preview.backgroundColor = .black
        overlay.backgroundColor = .clear
        overlay.isUserInteractionEnabled = false

        // Add views to container
        containerView.addSubview(preview)
        containerView.addSubview(overlay)

        print("NativeCameraView: Views added to containerView")
        print("NativeCameraView: Preview frame: \(preview.frame)")
        print("NativeCameraView: Overlay frame: \(overlay.frame)")
        print("NativeCameraView: Container frame: \(containerView.frame)")

        isSetup = true

        // Start the camera preview with a delay to ensure proper layout
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.startCameraPreviewIfNeeded()
        }
    }

    private func startCameraPreviewIfNeeded() {
        guard let controller = cameraController else {
            print("NativeCameraView: Cannot start preview - controller is nil")
            return
        }

        // Only start if not already running
        if controller.isSessionRunning() {
            print("NativeCameraView: Camera session already running")
            return
        }

        print("NativeCameraView: Checking if camera is initialized...")
        if !controller.isPhotoOutputInitialized() {
            print("NativeCameraView: Camera not initialized, waiting...")
            // Retry after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.startCameraPreviewIfNeeded()
            }
            return
        }

        print("NativeCameraView: Starting camera preview")
        controller.startPreview(result: { result in
            if let error = result as? FlutterError {
                print("NativeCameraView: Error starting preview: \(error.message ?? "unknown")")
            } else {
                print("NativeCameraView: Preview started successfully")
            }
        }, overlayText: nil)
    }

    private func showError(_ message: String) {
        let errorLabel = UILabel(frame: containerView.bounds)
        errorLabel.text = message
        errorLabel.textColor = .white
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        containerView.addSubview(errorLabel)
    }

    func view() -> UIView {
        return containerView
    }
}