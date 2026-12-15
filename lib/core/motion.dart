import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';

/// Motion constants for Talos. Personality: Premium with a Corporate base.
/// Reduced motion is honored everywhere through [motionEnabled].
abstract final class TalosMotion {
  static const Duration feedback = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration sheet = Duration(milliseconds: 320);
  static const Duration staggerStep = Duration(milliseconds: 40);
  static const int maxStaggerItems = 10;

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve enterCurve = Curves.easeOut;
  static const Curve exitCurve = Curves.easeIn;
  static const Curve sheetCurve = Curves.easeOutCubic;
  // Emphasized curve for shared elements (hero flights, tab switches).
  static const Curve emphasizedCurve = Curves.easeOutQuint;

  /// Horizontal travel for shared-axis tab transitions, as a fraction of
  /// the page width. Small enough to feel directional without motion sickness.
  static const double sharedAxisTravel = 0.04;
}

/// In-app reduce-motion override, set by the app root from settings.
/// Null follows the system setting; false forces animations off even when
/// the OS allows them. Kept as a plain field because helpers here receive
/// only a BuildContext, not the settings store.
bool? motionOverride;

bool motionEnabled(BuildContext context) {
  if (motionOverride != null) return motionOverride!;
  final media = MediaQuery.maybeOf(context);
  return media == null || !media.disableAnimations;
}

/// Zero when motion is disabled, so callers can pass the result straight to
/// an animation duration without branching.
Duration motionDuration(BuildContext context, Duration duration) =>
    motionEnabled(context) ? duration : Duration.zero;

Duration staggerDelay(BuildContext context, int index) {
  if (!motionEnabled(context)) return Duration.zero;
  final capped = index < TalosMotion.maxStaggerItems
      ? index
      : TalosMotion.maxStaggerItems - 1;
  return TalosMotion.staggerStep * capped;
}

/// A short tick for navigation and switches. The error handler keeps widget
/// tests quiet when no platform channel is attached.
void feedbackTap(bool enabled) {
  if (!enabled) return;
  unawaited(
    HapticFeedback.selectionClick().then((_) {}, onError: (Object _) {}),
  );
}

/// A stronger tick for consequential actions such as cancel and retry.
void feedbackImpact(bool enabled) {
  if (!enabled) return;
  unawaited(HapticFeedback.mediumImpact().then((_) {}, onError: (Object _) {}));
}

/// Context-aware variants: read the haptics setting from the inherited
/// scope so call sites stay one-liners and cannot forget the gate.
/// A missing scope (bare widget tests) simply means no feedback.
void feedbackTapAt(BuildContext context) {
  feedbackTap(
    TalosScope.tryRead(context)?.settings.value.hapticsEnabled ?? false,
  );
}

void feedbackImpactAt(BuildContext context) {
  feedbackImpact(
    TalosScope.tryRead(context)?.settings.value.hapticsEnabled ?? false,
  );
}
