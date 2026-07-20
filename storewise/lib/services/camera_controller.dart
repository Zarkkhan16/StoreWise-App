import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../l10n/localizations.dart';
import '../theme/theme.dart';

/*
// OLD CAMERA CONTROLLER - COMMENTED OUT FOR NEW APPROACH
class CameraController {
  static const platform = MethodChannel('com.example.storewise/camera');
  bool _isInitialized = false;
  bool _isPreviewStarted = false;

  CameraController() {
    print('[Dart] CameraController: Constructor called');
  }

  Future<void> initialize() async {
    if (_isInitialized) {
      print('[Dart] CameraController: Already initialized');
      return;
    }

    try {
      print('[Dart] CameraController: Calling initialize on platform');
      await platform.invokeMethod('initialize');
      _isInitialized = true;
      print('[Dart] CameraController: Initialize successful');
    } catch (e) {
      print('[Dart] CameraController: Initialize error: $e');
      rethrow;
    }
  }

  Future<void> startPreview({String? overlayText}) async {
    if (!_isInitialized) {
      print('[Dart] CameraController: Not initialized, initializing first...');
      await initialize();
    }

    if (_isPreviewStarted) {
      print('[Dart] CameraController: Preview already started');
      return;
    }

    try {
      print('[Dart] CameraController: Calling startPreview on platform');
      await platform.invokeMethod('startPreview', {
        'overlayText': overlayText ?? 'Place expiration date here',
      });
      _isPreviewStarted = true;
      print('[Dart] CameraController: StartPreview successful');

      // Add a small delay to ensure session is fully running
      await Future.delayed(Duration(milliseconds: 500));
      print('[Dart] CameraController: Preview should be fully running now');
    } catch (e) {
      print('[Dart] CameraController: StartPreview error: $e');
      rethrow;
    }
  }

  Future<String?> takePicture() async {
    print('[Dart] CameraController.takePicture() called');

    if (!_isInitialized) {
      print('[Dart] CameraController: ERROR - Not initialized!');
      throw PlatformException(
        code: 'NOT_INITIALIZED',
        message: 'Camera not initialized',
      );
    }

    if (!_isPreviewStarted) {
      print('[Dart] CameraController: ERROR - Preview not started!');
      throw PlatformException(
        code: 'PREVIEW_NOT_STARTED',
        message: 'Preview not started',
      );
    }

    try {
      print('[Dart] CameraController: Invoking takePicture on platform');
      final String? path = await platform.invokeMethod('takePicture');
      print('[Dart] CameraController: takePicture returned path: $path');
      return path;
    } catch (e) {
      print('[Dart] CameraController.takePicture() error: $e');
      rethrow;
    }
  }

  Widget buildPreview() {
    print('[Dart] CameraController.buildPreview() called');

    return FutureBuilder<void>(
      future: _ensureInitialized(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Initializing camera...'),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, color: AppColorConstants.red, size: 48),
                SizedBox(height: 16),
                Text('Error: ${snapshot.error}'),
              ],
            ),
          );
        }

        // Use a stack to layer the native view and overlay
        return Stack(
          children: [
            // Native camera preview - use correct view type for platform
            if (Platform.isIOS)
              const UiKitView(
                viewType: 'com.example.storewise/camera',
                creationParams: <String, dynamic>{},
                creationParamsCodec: StandardMessageCodec(),
              )
            else
              const AndroidView(
                viewType: 'com.example.storewise/camera',
                creationParams: <String, dynamic>{},
                creationParamsCodec: StandardMessageCodec(),
              ),
          ],
        );
      },
    );
  }

  Future<void> _ensureInitialized() async {
    print('[Dart] CameraController._ensureInitialized() called');

    if (!_isInitialized) {
      print('[Dart] CameraController: Initializing camera...');
      await initialize();
    }

    if (!_isPreviewStarted) {
      print('[Dart] CameraController: Starting preview...');
      await startPreview();
    }

    print('[Dart] CameraController: Camera is ready');
  }

  Future<void> dispose() async {
    print('[Dart] CameraController: dispose called');
    try {
      await platform.invokeMethod('dispose');
      _isInitialized = false;
      _isPreviewStarted = false;
      print('[Dart] CameraController: dispose successful');
    } catch (e) {
      print('[Dart] CameraController: dispose error: $e');
    }
  }
}*/

// NEW CAMERA CONTROLLER - FLUTTER CAMERA PLUGIN APPROACH
class FlutterCameraController {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isPreviewStarted = false;
  String? _overlayText;

  FlutterCameraController() {
  }

  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }

    try {
      _cameras = await availableCameras();
      
      if (_cameras == null || _cameras!.isEmpty) {
        throw Exception('No cameras available');
      }

      // Use the back camera
      final backCamera = _cameras!.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.veryHigh, // Use veryHigh for better OCR accuracy
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid 
            ? ImageFormatGroup.jpeg // Use JPEG on Android for better compatibility
            : ImageFormatGroup.yuv420, // Use YUV on iOS for better performance
      );
 
      await _cameraController!.initialize();
      _isInitialized = true;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> startPreview({String? overlayText}) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_isPreviewStarted) {
      return;
    }

    try {
      _overlayText = overlayText ?? 'Place expiration date here';
      _isPreviewStarted = true;
    } catch (e) {
      rethrow;
    }
  }

  Future<String?> takePicture() async {
    if (!_isInitialized) {
      throw PlatformException(
        code: 'NOT_INITIALIZED',
        message: 'Camera not initialized',
      );
    }

    if (!_isPreviewStarted) {
      throw PlatformException(
        code: 'PREVIEW_NOT_STARTED',
        message: 'Preview not started',
      );
    }

    try {
      final XFile imageFile = await _cameraController!.takePicture();

      // Crop the image to the center area (where the overlay rectangle would be)
      final croppedImagePath = await _cropImageToCenterArea(imageFile.path);
      
      return croppedImagePath;
    } catch (e) {
      rethrow;
    }
  }

  Future<String> _cropImageToCenterArea(String imagePath) async {
    try {
      // Read the image file
      final File imageFile = File(imagePath);
      final Uint8List imageBytes = await imageFile.readAsBytes();
      img.Image? originalImage = img.decodeImage(imageBytes);
      
      if (originalImage == null) {
        throw Exception('Failed to decode image');
      }

      // CRITICAL FIX: Handle image orientation differences between iOS and Android
      // iOS: Flutter camera plugin returns images already in correct orientation
      // Android: Flutter camera plugin may return images in landscape orientation (sensor orientation 90°)
      // We need to detect if image is landscape and rotate it to portrait before cropping
      
      int imageWidth = originalImage.width;
      int imageHeight = originalImage.height;
      
      // If image is landscape (width > height), rotate it to portrait
      // This is common on Android where camera sensor is in landscape orientation
      if (imageWidth > imageHeight) {
        originalImage = img.copyRotate(originalImage, angle: 90);
        // Swap dimensions after rotation
        imageWidth = originalImage.width;
        imageHeight = originalImage.height;
      }

      // Calculate the center crop area (65% width, 15% height - slightly larger for better OCR)
      // This helps capture the full date including day on Android where OCR might be less accurate
      final int cropWidth = (imageWidth * 0.65).round();
      final int cropHeight = (imageHeight * 0.15).round(); // Increased from 12% to 15%
      final int cropX = ((imageWidth - cropWidth) / 2).round();
      final int cropY = ((imageHeight - cropHeight) / 2).round();

      // Crop the image
      img.Image croppedImage = img.copyCrop(
        originalImage,
        x: cropX,
        y: cropY,
        width: cropWidth,
        height: cropHeight,
      );

      // Enhance image for better OCR recognition (especially important for Android)
      // Increase contrast and brightness to improve text recognition
      try {
        croppedImage = img.adjustColor(
          croppedImage,
          contrast: 1.2, // Increase contrast by 20%
          brightness: 1.05, // Slight brightness increase
        );
        
        // Apply slight sharpening to improve text clarity
        croppedImage = img.convolution(croppedImage, filter: [
          0, -1, 0,
          -1, 5, -1,
          0, -1, 0,
        ]);
      } catch (e) {
        // If image enhancement fails, continue with original cropped image
      }

      // Save the cropped and enhanced image with higher quality for better OCR
      final String croppedPath = imagePath.replaceAll('.jpg', '_cropped.jpg');
      final File croppedFile = File(croppedPath);
      await croppedFile.writeAsBytes(img.encodeJpg(croppedImage, quality: 95)); // Increased from 90 to 95

      return croppedPath;
    } catch (e) {
      rethrow;
    }
  }

  Widget buildPreview() {
    return FutureBuilder<void>(
      future: _ensureInitialized(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context).translate('trn_initializingCamera'),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, color: AppColorConstants.red, size: 48),
                SizedBox(height: 16),
                Text(
                  '${AppLocalizations.of(context).translate('trn_errorPrefix')}: ${snapshot.error}',
                ),
              ],
            ),
          );
        }

        // Use Stack to layer camera preview and overlay
        return Stack(
          children: [
            // Camera preview
            if (_cameraController != null && _isPreviewStarted)
              CameraPreview(_cameraController!),
            
            // Overlay with cutout rectangle
            if (_isPreviewStarted)
              _buildOverlay(),
          ],
        );
      },
    );
  }

  Widget _buildOverlay() {
    return CustomPaint(
      painter: OverlayPainter(overlayText: _overlayText),
      size: Size.infinite,
    );
  }

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await initialize();
    }

    if (!_isPreviewStarted) {
      await startPreview();
    }
  }

  Future<void> dispose() async {
    try {
      await _cameraController?.dispose();
      _isInitialized = false;
      _isPreviewStarted = false;
    } catch (e) {
      // Error disposing camera
    }
  }
}

// Custom painter for the overlay with cutout rectangle
class OverlayPainter extends CustomPainter {
  final String? overlayText;

  OverlayPainter({this.overlayText});

  @override
  void paint(Canvas canvas, Size size) {
    // Calculate the cutout rectangle (65% width, 15% height, centered)
    // Increased from 12% to 15% to capture more of the date for better OCR accuracy
    final double cutoutWidth = size.width * 0.65;
    final double cutoutHeight = size.height * 0.15;
    final double cutoutX = (size.width - cutoutWidth) / 2;
    final double cutoutY = (size.height - cutoutHeight) / 2;

    final cutoutRect = Rect.fromLTWH(cutoutX, cutoutY, cutoutWidth, cutoutHeight);

    // Create a path that covers the entire screen but excludes the cutout area
    final Path overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(cutoutRect)
      ..fillType = PathFillType.evenOdd;

    // Draw the semi-transparent overlay with the cutout
    final paint = Paint()
      ..color = AppColorConstants.black50Opacity
      ..style = PaintingStyle.fill;

    canvas.drawPath(overlayPath, paint);

    // Draw white border around cutout
    final borderPaint = Paint()
      ..color = AppColorConstants.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRect(cutoutRect, borderPaint);

    // Draw corner markers
    final cornerLength = 50.0;
    final cornerPaint = Paint()
      ..color = AppColorConstants.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    // Top-left corner
    canvas.drawLine(
      Offset(cutoutRect.left, cutoutRect.top + cornerLength),
      Offset(cutoutRect.left, cutoutRect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(cutoutRect.left, cutoutRect.top),
      Offset(cutoutRect.left + cornerLength, cutoutRect.top),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(cutoutRect.right - cornerLength, cutoutRect.top),
      Offset(cutoutRect.right, cutoutRect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(cutoutRect.right, cutoutRect.top),
      Offset(cutoutRect.right, cutoutRect.top + cornerLength),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(cutoutRect.left, cutoutRect.bottom - cornerLength),
      Offset(cutoutRect.left, cutoutRect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(cutoutRect.left, cutoutRect.bottom),
      Offset(cutoutRect.left + cornerLength, cutoutRect.bottom),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(cutoutRect.right - cornerLength, cutoutRect.bottom),
      Offset(cutoutRect.right, cutoutRect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(cutoutRect.right, cutoutRect.bottom),
      Offset(cutoutRect.right, cutoutRect.bottom - cornerLength),
      cornerPaint,
    );

    // Draw instruction text below the rectangle
    if (overlayText != null) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: overlayText!,
          style: TextStyle(
            color: AppColorConstants.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            shadows: [
              Shadow(
                color: AppColorConstants.black,
                offset: Offset(1, 1),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (size.width - textPainter.width) / 2,
          cutoutRect.bottom + 20,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(OverlayPainter oldDelegate) {
    return oldDelegate.overlayText != overlayText;
  }
}
