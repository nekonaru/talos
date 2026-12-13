import 'package:flutter/foundation.dart';

/// Cross-screen requests that are not tied to one widget.
///
/// [talosTabRequest] holds the tab index the shell should show next, or null
/// when nothing was requested. It is set by the foreground notification tap
/// and by Android app shortcuts.
final ValueNotifier<int?> talosTabRequest = ValueNotifier<int?>(null);

/// A link passed on the command line at desktop launch (for example via
/// the Linux .desktop file's %u handling or `talos https://...`), already
/// resolved by the caller. Home consumes it once into the URL field.
/// Null when the app was launched without a link argument.
final ValueNotifier<String?> talosInitialLink = ValueNotifier<String?>(null);
