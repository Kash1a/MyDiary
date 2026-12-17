import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';

class LiquidGlassTabBar extends StatelessWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.controller,
    required this.labels,
  });

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final onBar = theme.onAccent;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: isDark ? 0.16 : 0.28),
              Colors.white.withValues(alpha: isDark ? 0.08 : 0.14),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.28 : 0.55),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SizedBox(
          height: 40,
          child: AnimatedBuilder(
            animation: controller.animation ?? controller,
            builder: (context, _) {
              final anim =
                  controller.animation?.value ?? controller.index.toDouble();
              final count = labels.length;
              final span = math.max(count - 1, 1);
              final alignX = -1.0 + 2.0 * (anim / span);
              final frac = (anim - anim.floorToDouble()).clamp(0.0, 1.0);
              final stretch = math.sin(math.pi * frac) * 0.06;
              return Stack(
                children: [
                  Align(
                    alignment: Alignment(alignX, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 3,
                        ),
                        child: Transform.scale(
                          scaleX: 1 + stretch,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: isDark ? 0.92 : 0.94,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              final reduce =
                                  MediaQuery.disableAnimationsOf(context);
                              controller.animateTo(
                                i,
                                duration: reduce
                                    ? Duration.zero
                                    : const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            child: Center(
                              child: Text(
                                labels[i],
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13,
                                  fontWeight: (anim - i).abs() < 0.5
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: (anim - i).abs() < 0.5
                                      ? const Color(0xFF1A222B)
                                      : onBar.withValues(alpha: 0.92),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
