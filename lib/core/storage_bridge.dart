import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Async proxy to the native Storage Access Framework and download-folder
/// bridge. Talos can write downloads to the public Downloads/Talos folder
/// (the default), into a user-picked SAF tree, or into app-private storage.
class TalosStorageBridge {
  const TalosStorageBridge._();

  static const MethodChannel _channel = MethodChannel(
    'id.nekonaru.talos/storage',
  );
  static const MethodChannel _mediaChannel = MethodChannel(
    'id.nekonaru.talos/media',
  );

  /// Current grant state for notifications and storage. Empty off Android.
  ///
  /// Values are copied eagerly so a malformed native answer is caught here
  /// instead of throwing later at the first map access.
  static Future<Map<String, bool>> permissionStatus() async {
    if (!Platform.isAndroid) return const {};
    try {
      final result = await _channel.invokeMethod<Map>('permissionStatus');
      final status = <String, bool>{};
      for (final entry in (result ?? const {}).entries) {
        if (entry.key is String && entry.value is bool) {
          status[entry.key as String] = entry.value as bool;
        }
      }
      return status;
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  /// Available free storage in megabytes on the volume holding [path], or
  /// null when unavailable. Without [path] the app's own storage is measured.
  static Future<int?> freeSpaceMb([String? path]) async {
    if (!Platform.isAndroid) return null;
    try {
      final value = await _channel.invokeMethod<int>('freeSpaceMb', {
        'path': path,
      });
      return value != null && value >= 0 ? value : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// True when Android reports that the device is charging. Null off Android.
  static Future<bool?> isCharging() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('isCharging');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens the system app settings page where permissions can be changed.
  static Future<bool> openAppSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// True when Android reports battery below [threshold] percent and the
  /// device is not charging. Null on platforms without the bridge.
  static Future<bool?> isBatteryLow(int threshold) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('isBatteryLow', {
        'threshold': threshold,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// True when Android reports an active WiFi transport. Null on platforms
  /// without the bridge, so callers can skip the restriction there.
  static Future<bool?> isOnWifi() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('isWifi');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Open the system folder picker and persist the URI grant. Returns the
  /// URI string, or null/empty when cancelled or on an unexpected platform.
  static Future<String?> pickDownloadsTree() async {
    try {
      // A picker that never delivers a result must not leave the UI waiting.
      final result = await _channel
          .invokeMethod<String>('pickTree')
          .timeout(const Duration(minutes: 5));
      return (result != null && result.isNotEmpty) ? result : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  /// Opens the system document picker for one file and returns its
  /// content URI, or null when cancelled. Android-only; desktop callers
  /// use a plain path field instead.
  static Future<String?> pickFile({String mimeType = '*/*'}) async {
    if (!Platform.isAndroid) return null;
    try {
      final result = await _channel
          .invokeMethod<String>('pickFile', {'mimeType': mimeType})
          .timeout(const Duration(minutes: 5));
      return (result != null && result.isNotEmpty) ? result : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  /// Copies a content URI into app-private storage and returns the local
  /// path ("" on failure). Used to materialize picked cookies/ffmpeg
  /// files, whose URIs the engines cannot read directly.
  static Future<String> copyUriToAppFile(String uriString) async {
    try {
      return await _channel.invokeMethod<String>('copyUriToAppFile', {
            'uri': uriString,
          }) ??
          '';
    } on PlatformException {
      return '';
    } on MissingPluginException {
      return '';
    }
  }

  /// Read the currently persisted tree URI, if any. Empty string means unset.
  /// Platform errors are rethrown so a transient channel failure is never
  /// mistaken for a revoked grant, so callers must catch them.
  static Future<String?> treeUri() async {
    if (!Platform.isAndroid) return null;
    return await _channel.invokeMethod<String>('getTreeUri');
  }

  /// Forget the persisted tree, so downloads fall back to app-private storage.
  static Future<bool> clearTree() async {
    try {
      await _channel.invokeMethod<void>('clearTree');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Save a local file into the public Downloads/Talos folder. API 29+ uses a
  /// MediaStore insert and needs no permission; API 24-28 writes the path
  /// directly and needs WRITE_EXTERNAL_STORAGE. Returns the content or file
  /// URI of the saved document, or null on any failure.
  static Future<String?> saveToDownloads(
    String localPath,
    String displayName,
  ) async {
    try {
      final result = await _channel.invokeMethod<String>('saveToDownloads', {
        'localPath': localPath,
        'displayName': displayName,
      });
      return (result != null && result.isNotEmpty) ? result : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Platform SDK integer (for example 29 or 33). Returns -1 off Android.
  static Future<int> androidSdkInt() async {
    if (!Platform.isAndroid) return -1;
    try {
      return await _channel.invokeMethod<int>('androidSdkInt') ?? -1;
    } on PlatformException {
      return -1;
    } on MissingPluginException {
      return -1;
    }
  }

  /// Ask once per install for notifications together with the correct storage
  /// permission for the Android level: READ_MEDIA_* on API 33+,
  /// READ_EXTERNAL_STORAGE on API 29-32, and read plus write on API 24-28.
  /// Best effort.
  static Future<void> requestFirstLaunchPermissions() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<String>('requestFirstLaunchPermissions');
    } on PlatformException {
      // Best effort; downloads work either way.
    } on MissingPluginException {
      // Not an Android host.
    }
  }

  /// Open a content or file URI with the default app for its type. Returns
  /// true when an app took the intent.
  static Future<bool> openUri(String uri) async {
    try {
      return await _channel.invokeMethod<bool>('openUri', {'uri': uri}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Share a content or file URI through the Android share sheet. Returns
  /// true when the share sheet was shown.
  static Future<bool> shareUri(String uri) async {
    try {
      return await _channel.invokeMethod<bool>('shareUri', {'uri': uri}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Copy a file into the persisted tree. Returns the new content URI or
  /// null on any failure.
  static Future<String?> copyToTree(
    String localPath,
    String displayName,
  ) async {
    try {
      return await _channel.invokeMethod<String>('copyToTree', {
        'localPath': localPath,
        'displayName': displayName,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Delete a file by display name inside the persisted tree.
  static Future<bool> deleteInTree(String displayName) async {
    try {
      return await _channel.invokeMethod<bool>('deleteInTree', {
            'displayName': displayName,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Delete a document by its content URI (no tree walk required).
  static Future<bool> deleteUri(String uriString) async {
    try {
      return await _channel.invokeMethod<bool>('deleteUri', {
            'uri': uriString,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Pushes the queue state to the Android home-screen widget. A no-op on
  /// other platforms and when no widget is placed. [status] is the fully
  /// formatted line (localized by the caller); [percent] drives the bar.
  static Future<bool> updateQueueWidget({
    required String status,
    required int percent,
    required bool active,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('updateQueueWidget', {
            'status': status,
            'percent': percent,
            'active': active,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Tells the Android activity whether the player is open, so pressing
  /// Home can enter picture-in-picture. [aspectRatio] is the video aspect
  /// (width / height); ignored when null or non-positive.
  static Future<bool> setPlayerPip({
    required bool enabled,
    double? aspectRatio,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('setPlayerPip', {
            'enabled': enabled,
            'aspectRatio': aspectRatio,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Pushes player state to the Android media session (lock-screen and
  /// notification transport controls). Android-only on the native side;
  /// a no-op everywhere else.
  static Future<bool> setMediaState({
    required String title,
    required bool playing,
    required int positionMs,
    required int durationMs,
  }) async {
    try {
      return await _mediaChannel.invokeMethod<bool>('setMediaState', {
            'title': title,
            'playing': playing,
            'positionMs': positionMs,
            'durationMs': durationMs,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Releases the Android media session and its notification (called
  /// when the player screen closes).
  static Future<bool> hideMediaSession() async {
    try {
      return await _mediaChannel.invokeMethod<bool>('hideMediaSession') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Asks the Android activity to enter picture-in-picture now (used by
  /// the player's explicit PiP button). Returns false on unsupported
  /// platforms or when the system refuses.
  static Future<bool> enterPlayerPip() async {
    try {
      return await _channel.invokeMethod<bool>('enterPlayerPip') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Deletes a finished download by either a content URI or a plain file path.
  /// Returns true when the file is gone (deleted or already missing).
  static Future<bool> deleteDownloadedFile(String path) async {
    if (path.startsWith('content://')) return await deleteUri(path);
    try {
      final file = File(path);
      if (!await file.exists()) return true;
      await file.delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}
