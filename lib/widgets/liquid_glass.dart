import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';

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
    final radius = borderRadius ?? BorderRadius.circular(glass.cardRadius);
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
      final dragging = _SheetDragState.of(context);
      body = ClipRRect(
        borderRadius: radius,
        child: ValueListenableBuilder<bool>(
          valueListenable: dragging,
          child: body,
          builder: (context, isDragging, child) => BackdropFilter(
            enabled: !isDragging,
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: child,
          ),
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
    final fill =
        background ??
        (isLight
            ? Color.alphaBlend(
                onSurface.withValues(alpha: 0.08),
                glass.glassFill,
              )
            : glass.glassFill);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fill,
        shape: CircleBorder(
          side: BorderSide(
            color: isLight
                ? onSurface.withValues(alpha: 0.22)
                : glass.glassBorderTop,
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
            child: Icon(icon, size: 22, color: foreground ?? onSurface),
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
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: child,
    );
  }
}

class _SheetDragState extends InheritedWidget {
  const _SheetDragState({required this.dragging, required super.child});
  final ValueListenable<bool> dragging;
  static const _notDragging = AlwaysStoppedAnimation<bool>(false);

  static ValueListenable<bool> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetDragState>()?.dragging ??
      _notDragging;

  @override
  bool updateShouldNotify(_SheetDragState oldWidget) =>
      dragging != oldWidget.dragging;
}

class _SheetSimulation extends Simulation {
  _SheetSimulation(this.begin, this.end, this.duration);
  final double begin;
  final double end;
  final double duration;

  @override
  double x(double time) =>
      begin +
      (end - begin) *
          Curves.easeOutCubic.transform((time / duration).clamp(0.0, 1.0));
  @override
  double dx(double time) => 0;
  @override
  bool isDone(double time) => time >= duration;
}

class LiquidGlassSheetRoute<T> extends PageRouteBuilder<T> {
  LiquidGlassSheetRoute({
    required WidgetBuilder builder,
    this.enableDrag = true,
    super.barrierDismissible = true,
  }) : super(
         opaque: false,
         barrierColor: const Color(0x4D000000),
         barrierLabel: 'Dismiss',
         transitionDuration: const Duration(milliseconds: 220),
         reverseTransitionDuration: const Duration(milliseconds: 180),
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
       );

  /// When false, the sheet is not dragged by the route (use a custom handle).
  final bool enableDrag;

  @override
  Curve get barrierCurve => Curves.linear;

  @override
  Simulation? createSimulation({required bool forward}) {
    final current = controller!.value;
    final duration = forward
        ? controller!.duration!
        : controller!.reverseDuration!;
    final remaining = forward ? 1 - current : current;
    return _SheetSimulation(
      current,
      forward ? 1 : 0,
      (duration.inMicroseconds / Duration.microsecondsPerSecond * remaining)
          .clamp(0.000001, double.infinity),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final glass = LiquidGlassTheme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    controller?.duration = Duration(milliseconds: reduceMotion ? 40 : 220);
    controller?.reverseDuration = Duration(
      milliseconds: reduceMotion ? 40 : 180,
    );
    final radius = BorderRadius.vertical(
      top: Radius.circular(glass.sheetRadius),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: 0.92,
        widthFactor: 1,
        child: SlideTransition(
          position: animation.drive(
            Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero),
          ),
          child: () {
            final sheet = RepaintBoundary(
              child: Material(
                color: glass.sheetBackground,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
            );
            if (!enableDrag) return sheet;
            return _DraggableSheet(
              controller: controller!,
              route: this,
              child: sheet,
            );
          }(),
        ),
      ),
    );
  }
}

class _DraggableSheet extends StatefulWidget {
  const _DraggableSheet({
    required this.child,
    required this.controller,
    required this.route,
  });
  final Widget child;
  final AnimationController controller;
  final ModalRoute<dynamic> route;

  @override
  State<_DraggableSheet> createState() => _DraggableSheetState();
}

class _DraggableSheetState extends State<_DraggableSheet> {
  bool _dragging = false;
  final _dragState = ValueNotifier<bool>(false);
  bool _isDismissing = false;

  @override
  void dispose() {
    _dragState.dispose();
    super.dispose();
  }

  VelocityTracker? _velocityTracker;

  bool get _canDrag =>
      mounted &&
      !_isDismissing &&
      widget.route.isActive &&
      widget.route.isCurrent &&
      widget.controller.status != AnimationStatus.reverse;

  void _update(double delta, double height) {
    if (!_canDrag || height <= 0) return;
    _dragging = true;
    _dragState.value = true;
    widget.controller.value = (widget.controller.value - delta / height).clamp(
      0.02,
      1.0,
    );
  }

  void _restore() {
    if (!_canDrag) return;
    widget.controller.animateTo(
      1,
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 40 : 170,
      ),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _settle(double velocity, {bool cancelled = false}) async {
    if (!_canDrag || !_dragging) return;
    _dragging = false;
    _dragState.value = false;
    if (cancelled || (widget.controller.value >= 0.75 && velocity <= 550)) {
      _restore();
      return;
    }
    _isDismissing = true;
    final route = widget.route;
    final disposition = route.popDisposition;
    final handled = await Navigator.of(context).maybePop();
    if (!mounted) return;
    // maybePop returns true even when PopScope rejects the pop.
    if ((!handled || disposition == RoutePopDisposition.doNotPop) &&
        route.isActive &&
        route.isCurrent &&
        widget.controller.status != AnimationStatus.reverse) {
      _isDismissing = false;
      _restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return _SheetDragState(
          dragging: _dragState,
          child: Listener(
            onPointerDown: (event) {
              if (!_canDrag) return;
              _velocityTracker = VelocityTracker.withKind(event.kind)
                ..addPosition(event.timeStamp, event.position);
            },
            onPointerMove: (event) =>
                _velocityTracker?.addPosition(event.timeStamp, event.position),
            onPointerUp: (event) {
              if (_dragging) {
                final velocity =
                    _velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0;
                _settle(velocity);
              }
              _velocityTracker = null;
            },
            onPointerCancel: (_) {
              _settle(0, cancelled: true);
              _velocityTracker = null;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragUpdate: (details) =>
                  _update(details.delta.dy, constraints.maxHeight),
              onVerticalDragEnd: (details) =>
                  _settle(details.primaryVelocity ?? 0),
              onVerticalDragCancel: () => _settle(0, cancelled: true),
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.axis != Axis.vertical ||
                      notification.depth != 0) {
                    return false;
                  }
                  if (notification is ScrollUpdateNotification &&
                      notification.dragDetails != null &&
                      notification.metrics.pixels <
                          notification.metrics.minScrollExtent) {
                    _update(
                      notification.dragDetails!.delta.dy,
                      constraints.maxHeight,
                    );
                  } else if (notification is OverscrollNotification &&
                      notification.dragDetails != null &&
                      notification.overscroll < 0 &&
                      notification.metrics.pixels <=
                          notification.metrics.minScrollExtent) {
                    _update(-notification.overscroll, constraints.maxHeight);
                  } else if (notification is ScrollEndNotification &&
                      _dragging) {
                    _settle(notification.dragDetails?.primaryVelocity ?? 0);
                  }
                  return false;
                },
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class LiquidGlassBackdropScale extends StatelessWidget {
  const LiquidGlassBackdropScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final secondary = ModalRoute.of(context)?.secondaryAnimation;
    final disabled = MediaQuery.disableAnimationsOf(context);
    final animation = disabled || secondary == null
        ? const AlwaysStoppedAnimation<double>(0)
        : secondary;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(
          animation.value.clamp(0.0, 1.0),
        );
        return Transform.scale(scale: 1 - 0.04 * t, child: child);
      },
    );
  }
}
