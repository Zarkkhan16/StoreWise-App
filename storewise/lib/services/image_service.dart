import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:gal/gal.dart';

class ImageService {
  static const String _imageSubdir = 'images';

  Future<String> getImageDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final imageDir = Directory(path.join(directory.path, _imageSubdir));
    if (!await imageDir.exists()) {
      await imageDir.create(recursive: true);
    }
    return imageDir.path;
  }

  Future<String> saveImage(List<int> bytes, String filename) async {
    final imageDir = await getImageDirectory();
    final file = File(path.join(imageDir, filename));
    await file.writeAsBytes(bytes);
    return filename; // Return only the filename
  }

  Future<bool> imageExists(String filename) async {
    if (isSystemImage(filename)) {
      return true; // System images are always considered to exist
    }
    final imageDir = await getImageDirectory();
    final file = File(path.join(imageDir, filename));
    return await file.exists();
  }

  Future<void> deleteImage(String filename) async {
    if (isSystemImage(filename)) {
      return; // Don't delete system images
    }
    final imageDir = await getImageDirectory();
    final file = File(path.join(imageDir, filename));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> getImagePath(String filename) async {
    if (isSystemImage(filename)) {
      return filename; // Return the asset path for system images
    }
    final imageDir = await getImageDirectory();
    return path.join(imageDir, filename);
  }

  bool isSystemImage(String filename) {
    return filename.startsWith('assets/');
  }

  Future<String?> getValidImagePath(String? filename) async {
    if (filename == null) return null;

    if (isSystemImage(filename)) {
      return filename;
    }

    // For non-system images, check if the file exists in the images directory
    final imageDir = await getImageDirectory();
    final fullPath = path.join(imageDir, filename);

    if (await File(fullPath).exists()) {
      return filename; // Return only the filename
    }

    return null;
  }

  /// Gets the full path for an image, whether it's a system image or user-generated
  Future<String?> getFullImagePath(String? filename) async {
    if (filename == null) return null;

    if (isSystemImage(filename)) {
      return filename;
    }

    final imageDir = await getImageDirectory();
    final fullPath = path.join(imageDir, filename);

    if (await File(fullPath).exists()) {
      return fullPath;
    }

    return null;
  }

  /// Saves an absolute file path to the device media gallery (album "Storewise").
  /// Silently ignores failures.
  Future<void> saveToGallery(String absolutePath) async {
    try {
      // Save without specifying an album to place it in the default Photos/Gallery
      await Gal.putImage(absolutePath);
    } catch (_) {
      // ignore
    }
  }
}
