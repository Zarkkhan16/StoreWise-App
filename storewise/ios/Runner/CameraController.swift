import Flutter
import UIKit
import AVFoundation

class CameraController: NSObject {
    private var captureSession: AVCaptureSession?
    private var photoOutput: AVCapturePhotoOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var videoDevice: AVCaptureDevice?
    private var overlayView: CameraOverlayView?
    private var channel: FlutterMethodChannel
    private var previewView: UIView?
    private var overlayText: String = "Place expiration date here"
    private var photoCompletionHandler: ((Result<String, Error>) -> Void)?
    
    init(channel: FlutterMethodChannel) {
        self.channel = channel
        super.init()
    }
    
    func getPreviewView() -> UIView {
        if previewView == nil {
            print("CameraController: Creating new UIView for preview")
            previewView = UIView()
            previewView?.backgroundColor = .black
        }
        return previewView!
    }
    
    func getOverlayView() -> CameraOverlayView {
        if overlayView == nil {
            overlayView = CameraOverlayView()
        }
        overlayView?.setOverlayText(self.overlayText)
        return overlayView!
    }
    
    func isSessionRunning() -> Bool {
        return captureSession?.isRunning ?? false
    }
    
    func isPhotoOutputInitialized() -> Bool {
        return photoOutput != nil
    }
    
    func initialize(result: @escaping FlutterResult) {
        print("CameraController: initialize called")
        
        // Ensure preview view is created during initialization
        if previewView == nil {
            print("CameraController: Creating preview view during initialization")
            previewView = UIView()
            previewView?.backgroundColor = .black
        }
        
        // Check if we already have permission
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .authorized {
            print("CameraController: Camera permission already granted")
            setupCamera(result: result)
        } else if status == .notDetermined {
            // Request camera permission
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if !granted {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "PERMISSION_DENIED", message: "Camera permission denied", details: nil))
                    }
                    return
                }
                
                DispatchQueue.main.async {
                    self.setupCamera(result: result)
                }
            }
        } else {
            // Permission denied or restricted
            result(FlutterError(code: "PERMISSION_DENIED", message: "Camera permission denied", details: nil))
        }
    }
    
    private func setupCamera(result: @escaping FlutterResult) {
        print("CameraController: setupCamera called")
        captureSession = AVCaptureSession()
        
        guard let session = captureSession else {
            print("CameraController: ERROR - Failed to create capture session")
            result(FlutterError(code: "CAMERA_ERROR", message: "Failed to create capture session", details: nil))
            return
        }
        
        print("CameraController: Capture session created successfully")
        
        // Find the back camera explicitly
        guard let backCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            result(FlutterError(code: "CAMERA_ERROR", message: "No back camera found", details: nil))
            return
        }
        
        videoDevice = backCamera
        print("CameraController: Using back camera")
        
        do {
            // Set session preset for high quality photo
            session.sessionPreset = .photo
            
            let input = try AVCaptureDeviceInput(device: backCamera)
            
            if session.canAddInput(input) {
                session.addInput(input)
            } else {
                result(FlutterError(code: "CAMERA_ERROR", message: "Cannot add camera input", details: nil))
                return
            }
            
            // Setup photo output
            print("CameraController: Setting up photo output")
            photoOutput = AVCapturePhotoOutput()
            photoOutput?.isHighResolutionCaptureEnabled = true
            print("CameraController: Photo output created: \(photoOutput != nil ? "success" : "failed")")
            
            if let output = photoOutput, session.canAddOutput(output) {
                session.addOutput(output)
                print("CameraController: Photo output added successfully")
            } else {
                print("CameraController: ERROR - Cannot add photo output to session")
                result(FlutterError(code: "CAMERA_ERROR", message: "Cannot add photo output", details: nil))
                return
            }
            
            // Get actual capture dimensions
            let format = backCamera.activeFormat
            let dimensions = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            print("CameraController: Camera resolution: \(dimensions.width)x\(dimensions.height)")
            
            print("CameraController: Camera initialized successfully")
            print("CameraController: photoOutput is now: \(photoOutput != nil ? "initialized" : "nil")")
            result(nil)
            
        } catch {
            result(FlutterError(code: "CAMERA_ERROR", message: "Failed to setup camera: \(error.localizedDescription)", details: nil))
        }
    }
    
    func startPreview(result: @escaping FlutterResult, overlayText: String?) {
        print("CameraController: startPreview called")
        
        if let text = overlayText {
            self.overlayText = text
            print("CameraController: Set overlay text to: \(text)")
        }
        
        // If session is not initialized, set it up first
        if captureSession == nil {
            print("CameraController: Setting up camera session in startPreview")
            setupCamera { setupResult in
                if let error = setupResult as? FlutterError {
                    result(error)
                    return
                }
                self.startPreviewInternal(result: result)
            }
        } else {
            startPreviewInternal(result: result)
        }
    }
    
    private func startPreviewInternal(result: @escaping FlutterResult) {
        guard let session = captureSession else {
            print("CameraController: ERROR - Capture session not initialized")
            result(FlutterError(code: "CAMERA_ERROR", message: "Capture session not initialized", details: nil))
            return
        }

        guard let view = previewView else {
            print("CameraController: ERROR - Preview view not created")
            result(FlutterError(code: "CAMERA_ERROR", message: "Preview view not created", details: nil))
            return
        }

        print("CameraController: startPreviewInternal - view bounds: \(view.bounds)")
        print("CameraController: startPreviewInternal - view frame: \(view.frame)")

        // IMPORTANT: Ensure view has proper size
        if view.bounds.width == 0 || view.bounds.height == 0 {
            print("CameraController: WARNING - View has zero size, setting default size")
            // Set a default size if the view doesn't have proper bounds yet
            view.frame = CGRect(x: 0, y: 0, width: 375, height: 667) // Default iPhone size
            print("CameraController: Set default frame: \(view.frame)")
        }

        // Remove old preview layer if exists
        DispatchQueue.main.async {
            self.previewLayer?.removeFromSuperlayer()

            // Create new preview layer
            let preview = AVCaptureVideoPreviewLayer(session: session)
            preview.frame = view.bounds
            preview.videoGravity = .resizeAspectFill

            // CRITICAL: Set connection orientation
            if let connection = preview.connection {
                connection.videoOrientation = .portrait
                print("CameraController: Set video orientation to portrait")
            }

            print("CameraController: Preview layer frame: \(preview.frame)")
            print("CameraController: View layer bounds: \(view.layer.bounds)")

            view.layer.addSublayer(preview)
            self.previewLayer = preview

            print("CameraController: Preview layer added to view")

            // Force layout update
            view.setNeedsLayout()
            view.layoutIfNeeded()

            // Start session on background thread
            DispatchQueue.global(qos: .userInitiated).async {
                print("CameraController: Starting capture session...")
                session.startRunning()

                DispatchQueue.main.async {
                    print("CameraController: Capture session is running: \(session.isRunning)")

                    // Update preview layer frame again after session starts
                    preview.frame = view.bounds

                    result(nil)
                }
            }
        }
    }

    func takePicture(result: @escaping FlutterResult) {
        print("CameraController: takePicture called")
        print("CameraController: captureSession is \(captureSession != nil ? "initialized" : "nil")")
        print("CameraController: photoOutput is \(photoOutput != nil ? "initialized" : "nil")")
        print("CameraController: session is running: \(captureSession?.isRunning ?? false)")

        guard let session = captureSession else {
            print("CameraController: ERROR - Capture session is nil!")
            result(FlutterError(code: "CAMERA_ERROR", message: "Capture session not initialized", details: nil))
            return
        }

        guard session.isRunning else {
            print("CameraController: ERROR - Capture session is not running!")
            result(FlutterError(code: "CAMERA_ERROR", message: "Capture session not running", details: nil))
            return
        }

        guard let output = photoOutput else {
            print("CameraController: ERROR - Photo output is nil!")
            result(FlutterError(code: "CAMERA_ERROR", message: "Photo output not initialized", details: nil))
            return
        }

        let settings = AVCapturePhotoSettings()
        settings.isHighResolutionPhotoEnabled = true

        // Store completion handler
        photoCompletionHandler = { captureResult in
            switch captureResult {
            case .success(let path):
                result(path)
            case .failure(let error):
                result(FlutterError(code: "CAMERA_ERROR", message: "Failed to capture photo: \(error.localizedDescription)", details: nil))
            }
        }

        output.capturePhoto(with: settings, delegate: self)
    }

    func dispose(result: FlutterResult) {
        dispose()
        result(nil)
    }

    func dispose() {
        print("CameraController: dispose called")
        captureSession?.stopRunning()
        previewLayer?.removeFromSuperlayer()
        captureSession = nil
        photoOutput = nil
        previewLayer = nil
        videoDevice = nil
        overlayView = nil
        previewView = nil
        photoCompletionHandler = nil
        print("CameraController: dispose completed")
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension CameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        print("CameraController: Photo captured")

        if let error = error {
            print("CameraController: Error capturing photo: \(error.localizedDescription)")
            photoCompletionHandler?(.failure(error))
            return
        }

        guard let imageData = photo.fileDataRepresentation() else {
            print("CameraController: Failed to get image data")
            photoCompletionHandler?(.failure(NSError(domain: "CameraController", code: -1, userInfo: [NSLocalizedDescriptionKey: "No image data"])))
            return
        }

        guard let originalImage = UIImage(data: imageData) else {
            print("CameraController: Failed to create UIImage from data")
            photoCompletionHandler?(.failure(NSError(domain: "CameraController", code: -2, userInfo: [NSLocalizedDescriptionKey: "Invalid image data"])))
            return
        }

        print("CameraController: Original image size: \(originalImage.size.width)x\(originalImage.size.height)")

        // Get overlay rectangle for cropping
        guard let overlay = overlayView else {
            print("CameraController: Overlay view not found")
            photoCompletionHandler?(.failure(NSError(domain: "CameraController", code: -3, userInfo: [NSLocalizedDescriptionKey: "Overlay not found"])))
            return
        }

        let relativeRect = overlay.getCaptureRectRelative()
        print("CameraController: Overlay rectangle (relative): \(relativeRect)")

        // Transform coordinates based on image orientation
        let transformedRect = transformCoordinates(
            relativeRect: relativeRect,
            imageSize: originalImage.size,
            imageOrientation: originalImage.imageOrientation
        )

        print("CameraController: Transformed crop rect: \(transformedRect)")

        // Crop the image
        guard let croppedImage = cropImage(originalImage, toRect: transformedRect) else {
            print("CameraController: Failed to crop image")
            photoCompletionHandler?(.failure(NSError(domain: "CameraController", code: -4, userInfo: [NSLocalizedDescriptionKey: "Failed to crop image"])))
            return
        }

        print("CameraController: Cropped image size: \(croppedImage.size.width)x\(croppedImage.size.height)")

        // Save to temporary file
        guard let croppedData = croppedImage.jpegData(compressionQuality: 0.9) else {
            print("CameraController: Failed to convert cropped image to JPEG")
            photoCompletionHandler?(.failure(NSError(domain: "CameraController", code: -5, userInfo: [NSLocalizedDescriptionKey: "Failed to create JPEG data"])))
            return
        }

        let tempDir = NSTemporaryDirectory()
        let fileName = "IMG_\(Date().timeIntervalSince1970).jpg"
        let filePath = (tempDir as NSString).appendingPathComponent(fileName)

        do {
            try croppedData.write(to: URL(fileURLWithPath: filePath))
            print("CameraController: Image saved to: \(filePath)")
            photoCompletionHandler?(.success(filePath))
        } catch {
            print("CameraController: Failed to save image: \(error.localizedDescription)")
            photoCompletionHandler?(.failure(error))
        }
    }

    private func transformCoordinates(relativeRect: CGRect, imageSize: CGSize, imageOrientation: UIImage.Orientation) -> CGRect {
        var rect = relativeRect

        // Handle different image orientations
        // Most iOS back cameras capture in .right orientation (90° rotation)
        switch imageOrientation {
        case .right: // 90° clockwise (most common for back camera)
            // Portrait overlay -> Landscape image
            let left = relativeRect.minY
            let top = 1.0 - relativeRect.maxX
            let right = relativeRect.maxY
            let bottom = 1.0 - relativeRect.minX
            rect = CGRect(x: left, y: top, width: right - left, height: bottom - top)

        case .left: // 90° counter-clockwise
            let left = 1.0 - relativeRect.maxY
            let top = relativeRect.minX
            let right = 1.0 - relativeRect.minY
            let bottom = relativeRect.maxX
            rect = CGRect(x: left, y: top, width: right - left, height: bottom - top)

        case .down: // 180°
            let left = 1.0 - relativeRect.maxX
            let top = 1.0 - relativeRect.maxY
            let right = 1.0 - relativeRect.minX
            let bottom = 1.0 - relativeRect.minY
            rect = CGRect(x: left, y: top, width: right - left, height: bottom - top)

        default: // .up (0°) - no transformation needed
            break
        }

        // Convert to pixel coordinates
        let x = rect.minX * imageSize.width
        let y = rect.minY * imageSize.height
        let width = rect.width * imageSize.width
        let height = rect.height * imageSize.height

        // Ensure bounds are valid
        let safeX = max(0, min(x, imageSize.width - 1))
        let safeY = max(0, min(y, imageSize.height - 1))
        let safeWidth = min(width, imageSize.width - safeX)
        let safeHeight = min(height, imageSize.height - safeY)

        return CGRect(x: safeX, y: safeY, width: safeWidth, height: safeHeight)
    }

    private func cropImage(_ image: UIImage, toRect rect: CGRect) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }

        // Validate crop rect
        guard rect.width > 0 && rect.height > 0 else {
            print("CameraController: Invalid crop dimensions")
            return nil
        }

        guard let croppedCGImage = cgImage.cropping(to: rect) else {
            print("CameraController: Failed to crop CGImage")
            return nil
        }

        return UIImage(cgImage: croppedCGImage, scale: image.scale, orientation: image.imageOrientation)
    }
}