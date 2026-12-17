import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/liquid_glass_theme.dart';

const liquidGlassMotionDuration = Duration(milliseconds: 300);

class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.enableBlur = false,
    this.borderRadius,
    this.padding,
  });

  final Widget child;
  final bool enableBlur;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final radius =
        borderRadius ?? BorderRadius.circular(glass.cardRadius);
    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        color: glass.glassFill,
        borderRadius: radius,
        border: Border.all(color: glass.glassBorderTop, width: 1),
        boxShadow: glass.glassShadow,
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
    if (enableBlur) {
      body = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: body,
        ),
      );
    }
    return RepaintBoundary(child: body);
  }
}

class LiquidGlassIconButton extends StatelessWidget {
  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final fill = background ??
        (isLight
            ? Color.alphaBlend(onSurface.withValues(alpha: 0.08), glass.glassFill)
            : glass.glassFill);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fill,
        shape: CircleBorder(
          side: BorderSide(
            color: isLight ? onSurface.withValues(alpha: 0.22) : glass.glassBorderTop,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              icon,
              size: 22,
              color: foreground ?? onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class LiquidGlassPill extends StatelessWidget {
  const LiquidGlassPill({
    super.key,
    required this.child,
    this.enableBlur = true,
    this.padding,
  });

  final Widget child;
  final bool enableBlur;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return LiquidGlassSurface(
      enableBlur: enableBlur,
      borderRadius: BorderRadius.circular(glass.pillRadius),
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: child,
    );
  }
}

class LiquidGlassSheetRoute<T> extends PageRouteBuilder<T> {
  LiquidGlassSheetRoute({required WidgetBuilder builder})
    : super(
        opaque: false,
        barrierDismissible: true,
        barrierColor: const Color(0x4D000000),
        barrierLabel: 'Dismiss',
        transitionDuration: liquidGlassMotionDuration,
        reverseTransitionDuration: liquidGlassMotionDuration,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final glass = LiquidGlassTheme.of(context);
    final radius = BorderRadius.vertical(
      top: Radius.circular(glass.sheetRadius),
    );
    final sheet = Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: 0.92,
        widthFactor: 1,
        child: Material(
          color: glass.sheetBackground,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return sheet;
    return SlideTransition(
      position: animation.drive(
        Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).chain(
          CurveTween(curve: Curves.easeOutCubic),
        ),
      ),
      child: sheet,
    );
  }
}

class LiquidGlassBackdropScale extends StatelessWidget {
  const LiquidGlassBackdropScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final secondary = ModalRoute.of(context)?.secondaryAnimation;
    if (secondary == null) return child;
    return AnimatedBuilder(
      animation: secondary,
      builder: (context, _) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        final t = Curves.easeOutCubic.transform(
          secondary.value.clamp(0.0, 1.0),
        );
        return Transform.scale(scale: 1 - 0.04 * t, child: child);
      },
    );
  }
}
