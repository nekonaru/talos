// The pinned tray/window plugin versions expose their stable listener
// API through the legacy entry points. The new native APIs are still
// moving, so this file intentionally stays on the legacy surface until
// the plugins settle. Revisit when the pins are upgraded.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tray_manager/legacy.dart';
import 'package:window_manager/legacy.dart';

import 'download_manager.dart';
import '../gen/app_localizations.dart' as gen;

/// Desktop tray plus minimize-to-tray behavior.
///
/// Everything here is opt-in (Setting "Minimize to tray", default off) and
/// desktop-only. The legacy plugin APIs are used on purpose: they are the
/// stable surface in the pinned versions, while the new native APIs are
/// still moving. Every plugin call is guarded, so a platform without a
/// tray (for example Linux without an appindicator) simply has no icon
/// instead of an error.
class TalosDesktopTray with TrayListener, WindowListener {
  DownloadManager? _manager;
  bool _enabled = false;
  bool _initialized = false;
  bool _quitting = false;
  gen.AppLocalizations? _l;

  bool get enabled => _enabled;

  /// Desktop platforms only. Mobile never creates a tray or touches the
  /// window: the OS owns both there.
  static bool get isDesktopPlatform => !Platform.isAndroid && !Platform.isIOS;

  Future<void> init(DownloadManager manager) async {
    if (!isDesktopPlatform || _initialized) return;
    _initialized = true;
    _manager = manager;
    if (!manager.settings.value.minimizeToTray) return;
    await _enable();
  }

  /// Applies the setting right away when the user flips the switch.
  Future<void> setEnabled(bool value, DownloadManager manager) async {
    if (!isDesktopPlatform) return;
    _manager = manager;
    if (value) {
      await _enable();
    } else {
      await _disable();
    }
  }

  Future<gen.AppLocalizations?> _localizations() async {
    final manager = _manager;
    if (manager == null) return null;
    try {
      final locale = manager.settings.value.locale ?? const Locale('en');
      return await gen.AppLocalizations.delegate.load(locale);
    } catch (_) {
      return null;
    }
  }

  Future<void> _enable() async {
    if (_enabled) return;
    final tray = TrayManager.instance;
    try {
      if (!tray.isSupported) return;
    } catch (_) {
      return;
    }
    _l = await _localizations();
    _enabled = true;
    try {
      tray.addListener(this);
      WindowManager.instance.addListener(this);
      await WindowManager.instance.setPreventClose(true);
      await tray.setIcon(await _iconDataUri());
      await tray.setToolTip('Talos');
      await tray.setContextMenu(_menu());
    } catch (_) {
      // A tray that cannot be created must not break window behavior:
      // fall back to a normal close button.
      await _disable();
    }
  }

  Future<void> _disable() async {
    if (!_enabled) return;
    _enabled = false;
    try {
      TrayManager.instance.removeListener(this);
    } catch (_) {}
    try {
      WindowManager.instance.removeListener(this);
      await WindowManager.instance.setPreventClose(false);
    } catch (_) {}
    try {
      await TrayManager.instance.destroy();
    } catch (_) {}
  }

  Future<String> _iconDataUri() async {
    try {
      final bytes = await rootBundle.load('assets/talos-mark.png');
      final encoded = base64Encode(bytes.buffer.asUint8List());
      return 'data:image/png;base64,$encoded';
    } catch (_) {
      return 'assets/talos-mark.png';
    }
  }

  Menu _menu() {
    final manager = _manager!;
    final paused = manager.settings.value.queuePaused;
    return Menu(
      items: [
        MenuItem(
          key: 'open',
          label: _l?.trayOpen ?? 'Open Talos',
          onClick: (_) => unawaited(_showWindow()),
        ),
        MenuItem(
          key: 'toggleQueue',
          label: paused
              ? (_l?.resumeQueue ?? 'Resume queue')
              : (_l?.pauseQueue ?? 'Pause queue'),
          onClick: (_) => unawaited(_toggleQueue()),
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'quit',
          label: _l?.trayQuit ?? 'Quit',
          onClick: (_) => unawaited(_quit()),
        ),
      ],
    );
  }

  Future<void> _refreshMenu() async {
    if (!_enabled) return;
    try {
      await TrayManager.instance.setContextMenu(_menu());
    } catch (_) {}
  }

  Future<void> _showWindow() async {
    try {
      await WindowManager.instance.show();
      await WindowManager.instance.focus();
    } catch (_) {}
  }

  /// Brings the main window forward (tray click, and warm-start deep
  /// links). Safe to call when the tray is disabled: showing an already
  /// visible window is a no-op in practice.
  Future<void> showWindow() => _showWindow();

  Future<void> _toggleQueue() async {
    final manager = _manager;
    if (manager == null) return;
    await manager.setQueuePaused(!manager.settings.value.queuePaused);
    await _refreshMenu();
  }

  Future<void> _quit() async {
    if (_quitting) return;
    _quitting = true;
    await _disable();
    try {
      await WindowManager.instance.destroy();
    } catch (_) {
      try {
        await WindowManager.instance.close();
      } catch (_) {}
    }
  }

  @override
  void onTrayIconMouseDown() {
    unawaited(_showWindow());
  }

  @override
  void onTrayIconRightMouseDown() {
    unawaited(
      TrayManager.instance.popUpContextMenu().catchError((Object _) {}),
    );
  }

  @override
  void onWindowClose() {
    if (_quitting || !_enabled) return;
    // Minimize to tray: hide the window and keep the queue running.
    unawaited(WindowManager.instance.hide().catchError((Object _) {}));
  }
}

/// Shared instance wired from `main()` and the Settings switch.
final TalosDesktopTray talosDesktopTray = TalosDesktopTray();
