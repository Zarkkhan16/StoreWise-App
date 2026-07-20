import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../database/database_helper.dart';
import '../l10n/localizations.dart';
import '../services/image_service.dart';
import '../theme/theme.dart';
import '../widgets/top_message.dart';

/// Shared "Transfer" flow (export → upload → QR code) used from multiple screens.
class TransferFlow {
  static Future<void> showTransferDialog(BuildContext context) async {
    final shouldTransfer = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(dialogTheme: AppDialogStyles.getDialogTheme(context)),
          child: AlertDialog(
            title: Text(
              AppLocalizations.of(context).translate('trn_transferTitle'),
            ),
            content: Text(
              AppLocalizations.of(context).translate('trn_transferConfirm'),
            ),
            actions: <Widget>[
              TextButton(
                style: AppDialogStyles.getDialogButtonStyle(context),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  AppLocalizations.of(context).translate('trn_cancel'),
                ),
              ),
              TextButton(
                style: AppDialogStyles.getDialogButtonStyle(context),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  AppLocalizations.of(context).translate('trn_yes'),
                  style: const TextStyle(color: Color(0xFF8DBD8C)),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (shouldTransfer == true) {
      await _startTransfer(context);
    }
  }

  static Future<void> _startTransfer(BuildContext context) async {
    final dbHelper = DatabaseHelper();
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Create SQL dump
      final dump = await dbHelper.exportDatabase();

      // Get image paths from database
      final db = await dbHelper.database;
      final locCategories = await db.query('loc_categories');
      final items = await db.query('items');

      // Collect image paths from non-asset images (custom images)
      final imagePaths = <String>[];
      final imageService = ImageService();

      for (final category in locCategories) {
        final imagePath = category['image_path'] as String?;
        if (imagePath != null && !imagePath.startsWith('assets/')) {
          final fullPath = await imageService.getFullImagePath(imagePath);
          if (fullPath != null) {
            imagePaths.add(fullPath);
          }
        }
      }

      for (final item in items) {
        final imagePath = item['image_path'] as String?;
        if (imagePath != null && !imagePath.startsWith('assets/')) {
          final fullPath = await imageService.getFullImagePath(imagePath);
          if (fullPath != null) {
            imagePaths.add(fullPath);
          }
        }
      }

      // Send to API
      final response = await http.post(
        Uri.parse('https://storewiseapi.myses.pro/transfer/create'),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': 'tW0DD3acXBoFV3GlXYGEWC4PNwt27MBa',
        },
        body: jsonEncode({'sql_dump': dump}),
      );

      // Close loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to create transfer: ${response.statusCode} - ${response.body}',
        );
      }

      final data = jsonDecode(response.body);
      final transferId = data['transfer_id'] as String;

      // Upload images one by one
      bool uploadFailed = false;
      for (final imagePath in imagePaths) {
        try {
          final file = File(imagePath);
          if (!await file.exists()) {
            uploadFailed = true;
            continue;
          }
          final bytes = await file.readAsBytes();
          final fileName = imagePath.split('/').last;

          final request = http.MultipartRequest(
            'POST',
            Uri.parse('https://storewiseapi.myses.pro/transfer/$transferId/image'),
          );
          request.headers['X-API-Key'] = 'tW0DD3acXBoFV3GlXYGEWC4PNwt27MBa';
          request.files.add(
            http.MultipartFile.fromBytes(
              'image',
              bytes,
              filename: fileName,
            ),
          );

          final imageResponse = await request.send();
          if (imageResponse.statusCode != 200) {
            uploadFailed = true;
          }
        } catch (_) {
          uploadFailed = true;
        }
      }

      // Mark transfer as completed or failed
      final completeResponse = await http.post(
        Uri.parse('https://storewiseapi.myses.pro/transfer/$transferId/complete'),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': 'tW0DD3acXBoFV3GlXYGEWC4PNwt27MBa',
        },
        body: jsonEncode({'status': uploadFailed ? 'failed' : 'completed'}),
      );

      if (completeResponse.statusCode != 200) {
        throw Exception(
          'Failed to complete transfer: ${completeResponse.statusCode} - ${completeResponse.body}',
        );
      }

      if (!context.mounted) return;
      final tr = AppLocalizations.of(context);
      TopMessage.show(
        context,
        uploadFailed
            ? tr.translate('trn_transferFailed')
            : tr.translate('trn_transferCompleted'),
        backgroundColor: uploadFailed ? Colors.orange : const Color(0xFF8DBD8C),
      );
      await _showQRCodeDialog(context, transferId);
    } catch (e) {
      // Close loading indicator if it's still showing
      if (context.mounted) {
        Navigator.of(context).pop();
      }
      if (context.mounted) {
        final tr = AppLocalizations.of(context);
        TopMessage.show(
          context,
          '${tr.translate('trn_errorPrefix')}: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    }
  }

  static Future<void> _showQRCodeDialog(
    BuildContext context,
    String transferId,
  ) async {
    try {
      final deviceType = await showDialog<String>(
        context: context,
        builder: (BuildContext context) {
          return Theme(
            data: Theme.of(
              context,
            ).copyWith(dialogTheme: AppDialogStyles.getDialogTheme(context)),
            child: AlertDialog(
              title: Text(
                AppLocalizations.of(context).translate('trn_selectDeviceType'),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(Icons.android),
                    title: Text(
                      AppLocalizations.of(context).translate('trn_deviceAndroid'),
                    ),
                    onTap: () => Navigator.of(context).pop('android'),
                  ),
                  ListTile(
                    leading: Icon(Icons.phone_iphone),
                    title: Text(
                      AppLocalizations.of(context).translate('trn_deviceIphone'),
                    ),
                    onTap: () => Navigator.of(context).pop('ios'),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (deviceType != null && context.mounted) {
        // Use debug-specific deep link for testing
        final deepLink = 'storewise-debug://import/$transferId';
        final qrData =
            {
              'android': deepLink,
              'ios': deepLink,
            }[deviceType] ??
            deepLink;

        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: true,
            builder: (BuildContext context) {
              return Theme(
                data: Theme.of(context).copyWith(
                  dialogTheme: AppDialogStyles.getDialogTheme(context),
                ),
                child: AlertDialog(
                  title: Text(
                    AppLocalizations.of(context).translate('trn_scanQRCode'),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColorConstants.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Image.network(
                          'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=$qrData',
                          errorBuilder: (context, error, stackTrace) {
                            return Column(
                              children: [
                                Icon(
                                  Icons.error,
                                  color: AppColorConstants.red,
                                  size: 50,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppLocalizations.of(
                                    context,
                                  ).translate('trn_failedGenerateQrCode'),
                                  style: TextStyle(
                                    color: AppColorConstants.red,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(
                          context,
                        ).translate('trn_scanInstructions'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        AppLocalizations.of(context).translate('trn_close'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        final tr = AppLocalizations.of(context);
        TopMessage.show(
          context,
          '${tr.translate('trn_errorPrefix')}: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    }
  }
}


