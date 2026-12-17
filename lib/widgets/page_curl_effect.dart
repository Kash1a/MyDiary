import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Lightweight top-right page peel used only during a month transition.
class PageCurlEffect extends StatelessWidget {
  const PageCurlEffect({
    super.key,
    required this.animation,
    required this.child,
    required this.paperColor,
    required this.shadowColor,
  });

  final Animation<double> animation;
  final Widget child;
  final Color paperColor;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => CustomPaint(
      foregroundPainter: _CurlPainter(
        progress: animation.value,
        paperColor: paperColor,
        shadowColor: shadowColor,
      ),
      child: child,
    ),
  );
}

class _CurlPainter extends CustomPainter {
  const _CurlPainter({
    required this.progress,
    required this.paperColor,
    required this.shadowColor,
  });

  final double progress;
  final Color paperColor;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final extent =
        math.min(AppTheme.pageCurlExtent, math.min(size.width, size.height)) *
        math.sin(math.pi * progress.clamp(0.0, 1.0));
    if (extent <= 0) return;
    final fold = Path()
      ..moveTo(size.width - extent, 0)
      ..quadraticBezierTo(
        size.width - extent * 0.65,
        extent * 0.65,
        size.width,
        extent,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawShadow(
      fold,
      shadowColor,
      extent * AppTheme.pageCurlShadowOpacity,
      true,
    );
    canvas.drawPath(
      fold,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            paperColor,
            shadowColor.withValues(alpha: AppTheme.pageCurlShadowOpacity),
          ],
        ).createShader(Rect.fromLTWH(size.width - extent, 0, extent, extent)),
    );
  }

  @override
  bool shouldRepaint(_CurlPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      paperColor != oldDelegate.paperColor ||
      shadowColor != oldDelegate.shadowColor;
}
