import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/theme.dart';

Future<void> showFullscreenImage(BuildContext context, String filePath) async {
  if (filePath.isEmpty) return;
  await Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: AppColorConstants.black90Opacity,
      pageBuilder: (_, __, ___) => _FullscreenImagePage(filePath: filePath),
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class _FullscreenImagePage extends StatelessWidget {
  final String filePath;
  const _FullscreenImagePage({Key? key, required this.filePath}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        color: AppColorConstants.black95Opacity,
        alignment: Alignment.center,
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5.0,
          panEnabled: true,
          child: Image.file(
            File(filePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) {
              return const Icon(Icons.broken_image, color: AppColorConstants.white70, size: 64);
            },
          ),
        ),
      ),
    );
  }
}


