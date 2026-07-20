import 'package:image_picker/image_picker.dart';
import '../services/image_service.dart';

class FileUtils {
  static final _imageService = ImageService();

  static Future<String> saveImageToAppDirectory(XFile image) async {
    final String filename = image.name.replaceAll(
      ' ',
      '_',
    ); // 🔹 Replace spaces
    final bytes = await image.readAsBytes();
    return await _imageService.saveImage(
      bytes,
      filename,
    ); // Returns only the filename
  }
}
