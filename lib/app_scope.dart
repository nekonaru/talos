import 'package:flutter/material.dart';

import 'core/download_manager.dart';

/// Inherited access to the shared download manager.
///
/// Rebuilds dependents when a store changes, so screens that read
/// `settings.value` or `history.entries` during build always reflect the
/// latest values.
///
/// The manager itself is deliberately not part of the notifier: it notifies
/// on every progress tick (up to 10 per second while downloading), and only
/// the Downloads screen needs those. That screen listens with a
/// [ListenableBuilder] instead, so the other tabs stay idle.
class TalosScope extends InheritedNotifier<Listenable> {
  TalosScope({
    super.key,
    required DownloadManager manager,
    required super.child,
  }) : _manager = manager,
       super(
         notifier: Listenable.merge([
           manager.settings,
           manager.history,
           manager.savedLinks,
           manager.presets,
         ]),
       );

  final DownloadManager _manager;

  static DownloadManager of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TalosScope>();
    assert(scope != null, 'TalosScope is missing in the widget tree');
    return scope!._manager;
  }

  /// Non-listening access that returns null instead of asserting when no
  /// scope is present (bare widget tests, previews). Prefer [read] in
  /// app code; this is for best-effort helpers such as haptic feedback.
  static DownloadManager? tryRead(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<TalosScope>();
    return scope?._manager;
  }

  /// Non-listening access for one-off reads, safe in initState and callbacks.
  static DownloadManager read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<TalosScope>();
    assert(scope != null, 'TalosScope is missing in the widget tree');
    return scope!._manager;
  }
}
