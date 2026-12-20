import 'package:flutter/material.dart';

import '../core/design_tokens.dart';
import '../core/motion.dart';

/// Compact status label. Color is always paired with an icon and text so the
/// meaning does not depend on color alone.
///
/// Status changes (queued to running, running to failed) cross-fade the icon
/// and tint the pill instead of snapping; the final state is always set
/// directly, the animation only softens the transition. Reduced motion
/// collapses both to an instant swap.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = motionDuration(
      context,
      const Duration(milliseconds: 200),
    );
    return Semantics(
      label: label,
      // The label already contains the visible text; without this the
      // screen reader announces it twice.
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: TalosMotion.standardCurve,
        padding: const EdgeInsets.symmetric(
          horizontal: TalosSpacing.sm,
          vertical: TalosSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(TalosRadius.chip),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              AnimatedSwitcher(
                duration: duration,
                switchInCurve: TalosMotion.emphasizedCurve,
                switchOutCurve: TalosMotion.exitCurve,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.7,
                      end: 1,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Icon(icon, key: ValueKey(icon), size: 14, color: color),
              ),
              const SizedBox(width: TalosSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
