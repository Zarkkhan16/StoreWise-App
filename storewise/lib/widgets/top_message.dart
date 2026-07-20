import 'package:flutter/material.dart';
import '../theme/theme.dart';

class TopMessage {
  static OverlayEntry? _activeEntry;

  static void show(
    BuildContext context,
    String message, {
    Color backgroundColor = const Color(0xFF323232),
    Color textColor = AppColorConstants.white,
    Duration duration = const Duration(seconds: 3),
  }) {
    _activeEntry?.remove();
    _activeEntry = _buildEntry(
      context,
      message,
      backgroundColor,
      textColor,
      duration,
    );
    Overlay.of(context, rootOverlay: true).insert(_activeEntry!);
  }

  static OverlayEntry _buildEntry(
    BuildContext context,
    String message,
    Color backgroundColor,
    Color textColor,
    Duration duration,
  ) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final top = media.size.height * 0.25; // move slightly lower (~25% from top)

    return OverlayEntry(
      builder:
          (ctx) => Positioned(
            top: top,
            width: width,
            child: _TopMessageAnimated(
              width: width,
              message: message,
              backgroundColor: backgroundColor,
              textColor: textColor,
              duration: duration,
              onDismissed: () {
                _activeEntry?.remove();
                _activeEntry = null;
              },
            ),
          ),
    );
  }
}

class _TopMessageAnimated extends StatefulWidget {
  final double width;
  final String message;
  final Color backgroundColor;
  final Color textColor;
  final Duration duration;
  final VoidCallback onDismissed;

  const _TopMessageAnimated({
    required this.width,
    required this.message,
    required this.backgroundColor,
    required this.textColor,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_TopMessageAnimated> createState() => _TopMessageAnimatedState();
}

class _TopMessageAnimatedState extends State<_TopMessageAnimated>
    with SingleTickerProviderStateMixin {
  double _opacity = 0.0;
  late final Duration _fadeDuration;

  @override
  void initState() {
    super.initState();
    _fadeDuration = const Duration(milliseconds: 250);
    // Fade in
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _opacity = 1.0);
    });
    // Wait, then fade out and remove
    Future.delayed(widget.duration, () async {
      if (!mounted) return;
      setState(() => _opacity = 0.0);
      await Future.delayed(_fadeDuration);
      if (mounted) widget.onDismissed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColorConstants.transparent,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.width * 0.5, // up to 50% of screen width
          ),
          child: AnimatedOpacity(
            duration: _fadeDuration,
            curve: Curves.easeInOut,
            opacity: _opacity,
            child: Container(
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  // Match button-like shadow (right & bottom)
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.5),
                    offset: Offset(4, 4),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                widget.message,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  color: widget.textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
