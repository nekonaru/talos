import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'android_engine.dart';
import 'desktop_engine.dart';
import 'engine.dart';
import 'models.dart';

TalosEngine createEngine() {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return AndroidEngine();
  }
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return const UnsupportedEngine();
  }
  return DesktopEngine();
}

/// Reports the engine as unavailable instead of crashing startup.
/// iOS has no subprocess or Chaquopy path yet.
class UnsupportedEngine implements TalosEngine {
  const UnsupportedEngine();

  static const _message = 'The download engine is not yet available on iOS';

  @override
  Future<EngineStatus> status() async =>
      EngineStatus(ready: false, version: null, ffmpegPath: null, managed: false);

  @override
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  }) async =>
      throw UnsupportedError(_message);

  @override
  Future<MediaProbe> probe(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
  }) async => throw UnsupportedError(_message);

  @override
  TalosDownloadSession download(DownloadRequest request, {required bool ffmpegAvailable}) =>
      _UnsupportedSession();

  @override
  Stream<String> runCustomCommand(String template, String url, {String? workingDir}) async* {
    yield _message;
  }

  @override
  Future<void> cancelCustomCommand() async {}

  @override
  Future<String?> ffmpegPath(String configured) async => null;

  @override
  Future<List<EmbeddedSubtitleTrack>> embeddedSubtitleTracks(
    String filePath, {
    String ffmpegLocation = '',
  }) async => const [];

  @override
  Future<bool> extractEmbeddedSubtitle({
    required String mediaPath,
    required int streamIndex,
    required String outputPath,
    String ffmpegLocation = '',
  }) async => false;
}

class _UnsupportedSession implements TalosDownloadSession {
  static const _message = 'The download engine is not yet available on iOS';

  @override
  Stream<EngineProgress> get events => const Stream.empty();

  @override
  Future<SessionOutcome> get outcome async => SessionOutcome(error: _message);

  @override
  Stream<String>? get rawLog => null;

  @override
  Future<void> cancel() async {}
}

/// Picks a writable default output directory.
///
/// Android 24-28 can write the public Downloads folder directly (with the
/// WRITE_EXTERNAL_STORAGE permission asked on first launch), so downloads
/// appear there straight away. Android 29+ cannot write that path from an
/// app, so the engine works in the private sandbox and the manager copies
/// the finished file into Downloads/Talos through MediaStore afterwards.
/// Desktop prefers the system downloads folder.
Future<String> defaultDownloadDirectory({int androidSdkInt = -1}) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    if (androidSdkInt > 0 && androidSdkInt <= 28) {
      final direct = Directory('/storage/emulated/0/Download/Talos');
      try {
        if (!direct.existsSync()) direct.createSync(recursive: true);
        return direct.path;
      } catch (_) {
        // Permission not granted or storage missing; fall back to private.
      }
    }
    final documents = await getApplicationDocumentsDirectory();
    return '${documents.path}${Platform.pathSeparator}Talos';
  }
  try {
    final downloads = await getDownloadsDirectory();
    if (downloads != null) return downloads.path;
  } catch (_) {
    // Fall through to the app-scoped fallback.
  }
  final documents = await getApplicationDocumentsDirectory();
  return '${documents.path}${Platform.pathSeparator}Talos';
}
