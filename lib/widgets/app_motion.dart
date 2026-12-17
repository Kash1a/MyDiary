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

class SheetDismissible extends StatefulWidget {
  const SheetDismissible({super.key, required this.child, this.onDismiss});

  final Widget child;
  final VoidCallback? onDismiss;

  @override
  State<SheetDismissible> createState() => _SheetDismissibleState();
}

class _SheetDismissibleState extends State<SheetDismissible> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, _drag.clamp(0, 240)),
      child: Column(
        children: [
          GestureDetector(
            onVerticalDragUpdate: (d) {
              if (d.delta.dy > 0) setState(() => _drag += d.delta.dy);
            },
            onVerticalDragEnd: (d) {
              if (_drag > 72 || (d.primaryVelocity ?? 0) > 480) {
                setState(() => _drag = 0);
                if (widget.onDismiss != null) {
                  widget.onDismiss!();
                } else {
                  Navigator.maybePop(context);
                }
              } else {
                setState(() => _drag = 0);
              }
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: widget.child),
        ],
      ),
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
