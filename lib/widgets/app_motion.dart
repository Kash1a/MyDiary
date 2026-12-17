import 'package:material_ui/material_ui.dart';

import 'liquid_glass.dart';

const appMotionDuration = liquidGlassMotionDuration;

Duration motionDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : appMotionDuration;

class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionDuration: appMotionDuration,
        reverseTransitionDuration: appMotionDuration,
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
      child: child,
    );
  }
}

class AppSheetRoute<T> extends LiquidGlassSheetRoute<T> {
  AppSheetRoute({required super.builder});
}

class SheetBackdropScale extends LiquidGlassBackdropScale {
  const SheetBackdropScale({super.key, required super.child});
}

class SheetDismissible extends StatelessWidget {
  const SheetDismissible({
    super.key,
    required this.child,
    this.onClose,
    this.onVerticalDragStart,
    this.onVerticalDragUpdate,
    this.onVerticalDragEnd,
    this.onVerticalDragCancel,
  });

  final Widget child;
  final VoidCallback? onClose;
  final GestureDragStartCallback? onVerticalDragStart;
  final GestureDragUpdateCallback? onVerticalDragUpdate;
  final GestureDragEndCallback? onVerticalDragEnd;
  final GestureDragCancelCallback? onVerticalDragCancel;

  @override
  Widget build(BuildContext context) {
    Widget handle = Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Center(
        child: Container(
          key: const Key('sheet_drag_handle'),
          width: 36,
          height: 5,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
    final customDrag = onVerticalDragUpdate != null || onVerticalDragEnd != null;
    if (customDrag) {
      handle = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragStart: onVerticalDragStart,
        onVerticalDragUpdate: onVerticalDragUpdate,
        onVerticalDragEnd: onVerticalDragEnd,
        onVerticalDragCancel: onVerticalDragCancel,
        child: handle,
      );
    } else if (onClose != null) {
      var dragDistance = 0.0;
      handle = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (details) {
          if (details.delta.dy > 0) dragDistance += details.delta.dy;
        },
        onVerticalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity > 300 || dragDistance > 80) {
            onClose!();
          }
          dragDistance = 0;
        },
        onVerticalDragCancel: () => dragDistance = 0,
        child: handle,
      );
    }
    return Column(
      children: [
        handle,
        Expanded(child: child),
      ],
    );
  }
}

class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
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
    return LiquidGlassIconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: onPressed,
      background: background,
      foreground: foreground,
    );
  }
}

Widget motionSwitcherTransition(Widget child, Animation<double> animation) =>
    FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
      child: child,
    );
