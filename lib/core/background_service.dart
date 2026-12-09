import 'dart:async';
import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Thin wrapper over the Android foreground service.
/// Used to keep downloads running while the app is in the background.
/// No-ops on other platforms.

@pragma('vm:entry-point')
void talosForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(_TalosTaskHandler());
}

class _TalosTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.sendDataToMain('open_downloads');
  }

  @override
  void onNotificationButtonPressed(String id) {
    FlutterForegroundTask.sendDataToMain(id);
  }
}

/// Receives taps from the foreground service notification. Payload values:
/// `open_downloads` opens the Downloads tab; `pause_queue` pauses starting
/// new downloads. Wired in main() with the app manager.
void registerTalosNotificationActions(Future<void> Function(String action) handler) {
  FlutterForegroundTask.addTaskDataCallback((data) {
    if (data is String) unawaited(handler(data));
  });
}

void initForegroundTask() {
  if (!Platform.isAndroid) return;
  FlutterForegroundTask.initCommunicationPort();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'talos_downloads',
      channelName: 'Talos',
      channelDescription: 'Keeps downloads running while you use other apps',
      onlyAlertOnce: true,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: false,
      playSound: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      // No periodic callback is needed: progress is driven by the download
      // engine. Repeating every second only woke the Dart isolate for nothing.
      eventAction: ForegroundTaskEventAction.nothing(),
      autoRunOnBoot: false,
      allowWakeLock: true,
      allowWifiLock: true,
    ),
  );
}

Future<void> requestTalosNotificationPermission() async {
  if (!Platform.isAndroid) return;
  final permission = await FlutterForegroundTask.checkNotificationPermission();
  if (permission != NotificationPermission.granted) {
    await FlutterForegroundTask.requestNotificationPermission();
  }
}

/// Updates the notification text without starting the service. Used for
/// throttled progress updates while a download runs.
List<NotificationButton> _talosNotificationButtons({bool paused = false}) => [
      paused
          ? const NotificationButton(id: 'resume_queue', text: 'Resume')
          : const NotificationButton(id: 'pause_queue', text: 'Pause'),
    ];

int? _lastTextUpdateMs;
bool _textUpdateInFlight = false;
String _lastNotificationText = '';
bool _queuePaused = false;

/// Re-renders the notification action after the queue is paused or resumed.
/// The text is the last one shown, so the notification does not flicker.
Future<void> refreshForegroundQueueState(bool paused) async {
  _queuePaused = paused;
  if (!Platform.isAndroid || _lastNotificationText.isEmpty) return;
  try {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'Talos',
        notificationText: _lastNotificationText,
        notificationButtons: _talosNotificationButtons(paused: paused),
      );
    }
  } catch (_) {
    // Notification updates are best effort.
  }
}

/// Updates the notification text without starting the service. Used for
/// throttled progress updates while a download runs. At most one update is
/// pushed per 500 ms, so progress bursts cannot flood the system.
Future<void> updateForegroundServiceText(String text) async {
  if (!Platform.isAndroid || _textUpdateInFlight) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final last = _lastTextUpdateMs;
  if (last != null && now - last < 500) return;
  _textUpdateInFlight = true;
  try {
    _lastNotificationText = text;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'Talos',
        notificationText: text,
        notificationButtons: _talosNotificationButtons(paused: _queuePaused),
      );
      // Only a pushed update consumes the throttle slot.
      _lastTextUpdateMs = DateTime.now().millisecondsSinceEpoch;
    }
  } catch (_) {
    // Notification updates are best effort and must never affect downloads.
  } finally {
    _textUpdateInFlight = false;
  }
}

Future<void> ensureForegroundService({required String text}) async {
  if (!Platform.isAndroid) return;
  final running = await FlutterForegroundTask.isRunningService;
  if (running) {
    await FlutterForegroundTask.updateService(
      notificationTitle: 'Talos',
      notificationText: text,
      notificationButtons: _talosNotificationButtons(),
    );
    return;
  }
  try {
    await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'Talos',
      notificationText: text,
      notificationButtons: _talosNotificationButtons(),
      callback: talosForegroundCallback,
    );
  } catch (_) {
    // A download must never fail because the service could not start.
  }
}

Future<void> stopForegroundService() async {
  if (!Platform.isAndroid) return;
  try {
    await FlutterForegroundTask.stopService();
  } catch (_) {
    // Stopping is best effort.
  }
}
