import 'package:flutter/material.dart';

import '../core/design_tokens.dart';
import '../core/motion.dart';

/// Fades and rises a list item into place on first display.
///
/// The delay grows with [index] up to a cap, so a long list settles quickly
/// instead of cascading forever. Reduced motion renders the child as-is.
/// Callers in lazy lists pass [animate] as false after an item's first
/// appearance, so scrolling an item off-screen and back does not replay
/// the entrance every time ListView recycles it.
class TalosStaggerItem extends StatelessWidget {
  const TalosStaggerItem({
    super.key,
    required this.index,
    required this.child,
    this.animate = true,
  });

  final int index;
  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || !motionEnabled(context)) return child;
    final delay = staggerDelay(context, index);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: delay + TalosMotion.standard,
      curve: TalosMotion.standardCurve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, TalosSpacing.md * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A single pulsing placeholder block for skeleton loading states. Static
/// (no pulse) when the user prefers reduced motion.
class TalosSkeleton extends StatefulWidget {
  const TalosSkeleton({
    super.key,
    this.width,
    this.height = TalosSpacing.lg,
    this.radius = TalosRadius.chip,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<TalosSkeleton> createState() => _TalosSkeletonState();
}

class _TalosSkeletonState extends State<TalosSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    );
    if (!motionEnabled(context)) {
      // Stop the pulse instead of leaving the ticker running behind a
      // static box. Deferred: mutating the controller during build is
      // not safe.
      if (_controller.isAnimating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _controller.stop();
        });
      }
      return box;
    }
    if (!_controller.isAnimating) _controller.repeat(reverse: true);
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1).animate(_controller),
        child: box,
      ),
    );
  }
}

/// Skeleton lines that mirror a list of cards, used while content loads.
class TalosSkeletonList extends StatelessWidget {
  const TalosSkeletonList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: TalosSpacing.md),
            child: Row(
              children: [
                TalosSkeleton(
                  width: 48,
                  height: 48,
                  radius: TalosRadius.button,
                ),
                const SizedBox(width: TalosSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TalosSkeleton(width: 180 - (i % 3) * 40),
                      const SizedBox(height: TalosSpacing.sm),
                      const TalosSkeleton(width: 120, height: TalosSpacing.md),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
