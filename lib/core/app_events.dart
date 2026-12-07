import 'package:flutter/foundation.dart';

/// Cross-screen requests that are not tied to one widget.
///
/// [talosTabRequest] holds the tab index the shell should show next, or null
/// when nothing was requested. It is set by the foreground notification tap
/// and by Android app shortcuts.
final ValueNotifier<int?> talosTabRequest = ValueNotifier<int?>(null);
