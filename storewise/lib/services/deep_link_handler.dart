import 'dart:convert';
import 'package:flutter/material.dart';
import '../widgets/top_message.dart';
import '../theme/theme.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:storewise/database/database_helper.dart';
import 'package:storewise/services/image_service.dart';
import 'package:path/path.dart' as path;

class DeepLinkHandler {
  static const String _baseUrl = 'https://storewiseapi.myses.pro';
  static const String _apiKey = 'tW0DD3acXBoFV3GlXYGEWC4PNwt27MBa';
  final _log = Logger('DeepLinkHandler');
  final _dbHelper = DatabaseHelper();
  final _imageService = ImageService();

  Future<void> handleDeepLink(String transferId, BuildContext context) async {
    _log.info('Starting deep link handling for transfer: $transferId');

    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // First check if transfer exists and get its data
      _log.info('Fetching transfer data from API');
      final response = await http.get(
        Uri.parse('$_baseUrl/transfer/$transferId'),
        headers: {
          'X-API-Key': _apiKey,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to fetch transfer data: ${response.statusCode}',
        );
      }

      final data = json.decode(response.body);
      _log.info('Transfer data received: ${data.toString()}');

      // Check transfer status
      if (data['status'] != 'completed') {
        throw Exception('Transfer is not completed yet');
      }

      // Check expiration
      final expiration = DateTime.parse(data['expires_at']);
      if (DateTime.now().isAfter(expiration)) {
        throw Exception('Transfer has expired');
      }

      // Get the SQL dump
      _log.info('Fetching SQL dump from API');
      final sqlDumpResponse = await http.get(
        Uri.parse('$_baseUrl/transfer/$transferId/sql'),
        headers: {'X-API-Key': _apiKey, 'Accept': 'application/sql'},
      );

      if (sqlDumpResponse.statusCode != 200) {
        throw Exception(
          'Failed to fetch SQL dump: ${sqlDumpResponse.statusCode}',
        );
      }

      // Convert bytes to string using UTF-8 encoding
      final sqlDump = utf8.decode(sqlDumpResponse.bodyBytes);
      _log.info('SQL dump received, starting import');
      await _dbHelper.importDatabase(sqlDump);
      _log.info('Database import completed');

      // Download images from transfer data
      final List<dynamic> images = [];
      if (data['images'] != null) {
        if (data['images'] is List) {
          images.addAll(data['images']);
        } else if (data['images'] is String) {
          images.add(data['images']);
        }
      }
      if (data['processed_images'] != null) {
        if (data['processed_images'] is List) {
          images.addAll(data['processed_images']);
        } else if (data['processed_images'] is String) {
          images.add(data['processed_images']);
        }
      }
      _log.info('Downloading ${images.length} images');

      final List<String> savedFilenames = [];
      for (final image in images) {
        _log.info('Downloading image: $image');
        final imageResponse = await http.get(
          Uri.parse('$_baseUrl/transfer/$transferId/image/$image'),
          headers: {'X-API-Key': _apiKey, 'Accept': 'image/*'},
        );

        if (imageResponse.statusCode == 200) {
          // Extract just the filename from the image path
          final filename = path.basename(image.toString());
          final savedPath = await _imageService.saveImage(
            imageResponse.bodyBytes,
            filename,
          );
          savedFilenames.add(filename);
          _log.info('Image saved successfully: $filename at path: $savedPath');
        } else {
          _log.warning(
            'Failed to download image: $image (${imageResponse.statusCode})',
          );
        }
      }

      // Update image paths in the database
      if (savedFilenames.isNotEmpty) {
        _log.info('Updating image paths in database');
        await _dbHelper.updateImagePaths(savedFilenames);
      }

      // Close loading dialog
      Navigator.of(context).pop();

      // Show success message
      TopMessage.show(context, 'Data imported successfully', backgroundColor: AppColorConstants.green);
    } catch (e, stackTrace) {
      _log.severe('Error handling deep link', e, stackTrace);

      // Close loading dialog
      Navigator.of(context).pop();

      // Show error message
      TopMessage.show(context, 'Error: ${e.toString()}', backgroundColor: AppColorConstants.red);
    }
  }

  Future<List<String>> _downloadImages(List<String> imageUrls) async {
    final List<String> savedImages = [];

    for (final url in imageUrls) {
      try {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode == 200) {
          final filename = path.basename(url);
          final savedPath = await _imageService.saveImage(
            response.bodyBytes,
            filename,
          );
          savedImages.add(filename); // Store only the filename
          _log.info('Image saved to: $savedPath');
        } else {
          _log.warning(
            'Failed to download image: $url (Status: ${response.statusCode})',
          );
        }
      } catch (e) {
        _log.severe('Error downloading image: $e');
      }
    }

    return savedImages;
  }

  Future<List<String>> _processImages(List<String> imagePaths) async {
    final List<String> processedImages = [];

    for (final imagePath in imagePaths) {
      try {
        // Extract just the filename from the path
        final filename = path.basename(imagePath);
        final validPath = await _imageService.getValidImagePath(filename);
        if (validPath != null) {
          processedImages.add(filename); // Store only the filename
        } else {
          _log.warning('Image not found: $filename');
        }
      } catch (e) {
        _log.severe('Error processing image: $e');
      }
    }

    return processedImages;
  }
}
