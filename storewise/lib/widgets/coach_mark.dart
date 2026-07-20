import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/localizations.dart';
import '../theme/theme.dart';

class CoachMark {
  static OverlayEntry? _entry;
  static AnimationController? _fadeForHide;
  static VoidCallback? _onClosed;

  static String _pendingKey(String onceKey) => '${onceKey}_pending';

  // Mark a tip as pending to be shown soon
  static Future<void> markPending(String onceKey) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(onceKey) == true) return; // already seen
    await prefs.setBool(_pendingKey(onceKey), true);
  }

  static Future<bool> isPending(String onceKey) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getBool(_pendingKey(onceKey)) ?? false) &&
        (prefs.getBool(onceKey) != true);
  }

  static Future<void> show({
    required BuildContext context,
    required GlobalKey targetKey,
    required String message,
    required String onceKey,
    double highlightInset = 6,
    int delayMs = 1200,
    bool? preferBelow,
    VoidCallback? onClosed,
    bool swipeMode = false,
    double swipeFraction = 0.5,
    double fingerOffsetX = 0,
    double fingerOffsetY = 0,
    bool showFinger = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(onceKey) == true) return;
    final overlay = Overlay.of(context);

    final RenderBox? box =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final targetSize = box.size;
    final targetPos = box.localToGlobal(Offset.zero);
    final media = MediaQuery.of(context);

    // Hole leicht innerhalb des Buttons halten und exakt zentrieren
    final insetX = min(highlightInset, targetSize.width / 6);
    final insetY = min(highlightInset, targetSize.height / 6);
    double rectW = max(0.0, targetSize.width - insetX * 2);
    final rectH = max(0.0, targetSize.height - insetY * 2);
    final centerX = targetPos.dx + targetSize.width / 2;
    final centerY = targetPos.dy + targetSize.height / 2;
    // Horizontal clamping to screen padding (matches list padding ~16)
    const double horizontalPadding = 16.0;
    final double maxWidth = max(0.0, media.size.width - horizontalPadding * 2);
    rectW = rectW.clamp(0.0, maxWidth);
    final double leftClamped = (centerX - rectW / 2)
        .clamp(horizontalPadding, media.size.width - horizontalPadding - rectW);
    final spotlightRect = Rect.fromLTWH(
      leftClamped,
      centerY - rectH / 2,
      rectW,
      rectH,
    );

    final tooltipAbove = targetPos.dy > media.size.height * 0.4;
    final showBelow = preferBelow == true ? true : !tooltipAbove ? true : false;
    final tooltipMaxWidth = min(media.size.width * 0.8, 320.0);

    final controller =
        AnimationController(vsync: overlay, duration: Duration(milliseconds: 240));
    final pulse = CurvedAnimation(parent: controller, curve: Curves.easeOut);
    controller.forward();
    // Finger-Animation Controller
    final fingerCtrl = AnimationController(
      vsync: overlay,
      duration: Duration(milliseconds: swipeMode ? 1200 : 400),
    );
    final fingerScale = Tween<double>(begin: 1.0, end: 0.88)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(fingerCtrl);
    final swipeAnim = CurvedAnimation(
      parent: fingerCtrl,
      curve: Curves.easeInOutCubicEmphasized,
    );

    // Fade-in controller for whole overlay
    final fadeCtrl = AnimationController(
      vsync: overlay,
      duration: Duration(milliseconds: 400),
    );
    final fade = CurvedAnimation(parent: fadeCtrl, curve: Curves.easeIn);
    _fadeForHide = fadeCtrl;

    _entry = OverlayEntry(
      builder: (context) {
        return AnimatedBuilder(
          animation: fade,
          builder: (_, __) {
            return Opacity(
              opacity: fade.value,
              child: Stack(
                children: [
                  // Scrim with hole
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => _hide(onceKey),
                      child: CustomPaint(
                        painter: _ScrimWithHolePainter(spotlightRect),
                      ),
                    ),
                  ),
                  // Pulsing ring
                  Positioned(
                    left: spotlightRect.center.dx - (spotlightRect.width / 2),
                    top: spotlightRect.center.dy - (spotlightRect.height / 2),
                    width: spotlightRect.width,
                    height: spotlightRect.height,
                    child: AnimatedBuilder(
                      animation: pulse,
                      builder: (_, __) {
                        final scale = 1.0 + 0.05 * sin(pulse.value * pi);
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColorConstants.white90,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Finger hint (press or swipe)
                  if (showFinger)
                    AnimatedBuilder(
                    animation: fingerCtrl,
                    builder: (_, __) {
                      double left;
                      if (swipeMode) {
                        // travel centered around the button's center: width * fraction
                        final start = spotlightRect.left +
                            spotlightRect.width * (0.5 + swipeFraction / 2);
                        final end = spotlightRect.left +
                            spotlightRect.width * (0.5 - swipeFraction / 2);
                        final raw = start + (end - start) * swipeAnim.value - 20;
                        left = raw.clamp(
                          spotlightRect.left + 4,
                          spotlightRect.right - 40 - 4,
                        );
                      } else {
                        left = (spotlightRect.center.dx - 20)
                            .clamp(spotlightRect.left + 4, spotlightRect.right - 40 - 4);
                      }
                      return Positioned(
                        left: left,
                        top: swipeMode
                            ? spotlightRect.center.dy - 11 // noch etwas tiefer bei Swipe
                            : (spotlightRect.center.dy - 20 + fingerOffsetY),
                        child: swipeMode
                            ? Image.asset(
                                'assets/images/finger_icon.png',
                                width: 40,
                                height: 40,
                              )
                            : Transform.scale(
                                scale: fingerScale.value,
                                child: Image.asset(
                                  'assets/images/finger_icon.png',
                                  width: 40,
                                  height: 40,
                                ),
                              ),
                      );
                    },
                  ),
                  // Tooltip bubble
                  Positioned(
                    left: (spotlightRect.center.dx - tooltipMaxWidth / 2)
                        .clamp(12.0, media.size.width - tooltipMaxWidth - 12.0),
                    top: showBelow
                        ? min(media.size.height - 140, spotlightRect.bottom + 12)
                        : max(12.0, spotlightRect.top - 12 - 110),
                    width: tooltipMaxWidth,
                    child: _TooltipBubble(
                      message: message,
                      onClose: () => _hide(onceKey),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    // Show after optional delay and fade-in
    await Future.delayed(Duration(milliseconds: delayMs));
    // If route no longer current or target vanished, abort
    if (ModalRoute.of(context)?.isCurrent != true ||
        targetKey.currentContext == null) {
      return;
    }
    overlay.insert(_entry!);
    fadeCtrl.forward();
    // clear pending now that it is shown
    final prefsAfter = await SharedPreferences.getInstance();
    await prefsAfter.setBool(_pendingKey(onceKey), false);
    // Start animation loop based on mode
    if (swipeMode) {
      () async {
        while (_entry != null) {
          try {
            // swipe to the left by swipeFraction
            await fingerCtrl.forward(from: 0.0);
            // small hold at end
            await Future.delayed(const Duration(milliseconds: 400));
            if (_entry == null) break;
            // jump back instantly to start
            fingerCtrl.reset();
            // idle so user recognizes gesture
            await Future.delayed(const Duration(milliseconds: 1800));
          } catch (_) {
            break;
          }
        }
      }();
    } else {
      fingerCtrl.addStatusListener((status) async {
        if (status == AnimationStatus.completed) {
          await Future.delayed(const Duration(seconds: 2));
          fingerCtrl.value = 0.0;
          await Future.delayed(const Duration(seconds: 3));
          if (_entry != null) {
            fingerCtrl.forward();
          }
        }
      });
      fingerCtrl.forward();
    }
    // store onClosed
    _onClosed = onClosed;
  }

  static Future<void> _hide(String onceKey) async {
    try {
      await _fadeForHide?.reverse();
    } catch (_) {}
    try {
      _entry?.remove();
    } catch (e) {
      // Overlay might be null or invalid during navigation
      // This can happen when coach marks are disposed during app transitions
    }
    _entry = null;
    try {
      _fadeForHide?.dispose();
    } catch (_) {}
    _fadeForHide = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onceKey, true);
    await prefs.setBool(_pendingKey(onceKey), false);
    final cb = _onClosed;
    _onClosed = null;
    cb?.call();
  }
}

class _ScrimWithHolePainter extends CustomPainter {
  final Rect hole;
  _ScrimWithHolePainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()..addRect(Offset.zero & size);
    final rrect = RRect.fromRectAndRadius(hole, Radius.circular(12));
    final holePath = Path()..addRRect(rrect);
    final path = Path.combine(PathOperation.difference, scrim, holePath);
    canvas.drawPath(
      path,
      Paint()..color = const Color.fromRGBO(0, 0, 0, 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TooltipBubble extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _TooltipBubble({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColorConstants.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 211, 193, 155),
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.5),
              offset: Offset(4, 4),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
                   Row(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Image.asset(
                         'assets/images/tip_icon.png',
                         width: 26,
                         height: 26,
                       ),
                       Expanded(
                         child: Text(
                           message,
                           textAlign: TextAlign.center,
                           style: const TextStyle(
                             color: Color.fromARGB(255, 76, 76, 76),
                             fontSize: 15,
                             fontWeight: FontWeight.w500,
                           ),
                         ),
                       ),
                     ],
                   ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onClose,
                child: Text(
                  AppLocalizations.of(context).translate('trn_gotIt'),
                  style: const TextStyle(
                    color: Color.fromARGB(255, 33, 83, 36),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


