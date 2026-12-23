// Shared fakes, helper builders, and per-test setup for the Talos test
// suite. Imported by app_test.dart (widget flows) and unit_test.dart
// (pure logic).

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:talos/core/download_manager.dart';
import 'package:talos/core/engine/engine.dart';
import 'package:talos/core/engine/models.dart';
import 'package:talos/core/history_store.dart';

class FakeSession implements TalosDownloadSession {
  FakeSession();

  final StreamController<EngineProgress> _controller =
      StreamController<EngineProgress>();
  final Completer<SessionOutcome> _outcome = Completer<SessionOutcome>();

  @override
  Stream<EngineProgress> get events => _controller.stream;

  @override
  Future<SessionOutcome> get outcome => _outcome.future;

  @override
  Stream<String>? get rawLog => const Stream<String>.empty();

  @override
  Future<void> cancel() async {
    if (!_controller.isClosed) await _controller.close();
    if (!_outcome.isCompleted) {
      _outcome.complete(SessionOutcome(error: 'cancelled'));
    }
  }

  void complete(String outputPath) {
    _controller.add(
      EngineProgress(fraction: 1, stage: 'download', outputPath: outputPath),
    );
    _controller.close();
    _outcome.complete(SessionOutcome(outputPath: outputPath));
  }

  void fail(String error) {
    _controller.close();
    _outcome.complete(SessionOutcome(error: error));
  }
}

class FlakyEngine extends FakeEngine {
  final List<SessionOutcome> outcomes;

  FlakyEngine(this.outcomes);

  final List<FakeSession> sessions = [];
  int _index = 0;

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    final session = FakeSession();
    sessions.add(session);
    final outcome = outcomes[_index++];
    // Schedule completion so the manager can subscribe first.
    Future<void>.microtask(() {
      if (outcome.error != null) {
        session.fail(outcome.error!);
      } else {
        session.complete(outcome.outputPath ?? '/tmp/retry.mp4');
      }
    });
    return session;
  }
}

class BrokenStreamSession extends FakeSession {
  @override
  Stream<EngineProgress> get events =>
      Stream<EngineProgress>.error(StateError('boom'));

  // The base helper awaits a controller close that never completes when the
  // stream was never listened to.
  @override
  Future<void> cancel() async {}
}

class BrokenStreamEngine extends FakeEngine {
  final List<FakeSession> sessions = [];

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    final session = BrokenStreamSession();
    sessions.add(session);
    return session;
  }
}

class FakeEngine implements TalosEngine {
  @override
  Future<EngineStatus> status() async => EngineStatus(
    ready: true,
    version: '2026.10.26',
    ffmpegPath: null,
    managed: true,
  );

  @override
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  }) async {}

  @override
  Future<MediaProbe> probe(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
  }) async => MediaProbe(
    title: 'Example video',
    webpageUrl: url,
    isPlaylist: false,
    uploader: 'Example channel',
    duration: const Duration(minutes: 3, seconds: 20),
  );

  DownloadRequest? lastRequest;
  FakeSession? lastSession;

  @override
  Future<String?> ffmpegPath(String configured) async =>
      configured.isNotEmpty ? configured : null;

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

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    lastRequest = request;
    lastSession = FakeSession();
    return lastSession!;
  }

  @override
  Stream<String> runCustomCommand(
    String template,
    String url, {
    String? workingDir,
  }) async* {
    yield 'ok';
  }

  @override
  Future<void> cancelCustomCommand() async {}
}

class FakePathProvider extends PathProviderPlatform {
  FakePathProvider() {
    root = Directory.systemTemp.createTempSync('talos_test').path;
  }

  late final String root;

  String _app(String name) => '$root${Platform.pathSeparator}$name';

  @override
  Future<String?> getApplicationSupportPath() async => _app('support');

  @override
  Future<String?> getApplicationDocumentsPath() async => _app('documents');

  @override
  Future<String?> getApplicationCachePath() async => _app('cache');

  @override
  Future<String?> getDownloadsPath() async => _app('downloads');

  @override
  Future<String?> getTemporaryPath() async => _app('temp');

  @override
  Future<String?> getLibraryPath() async => _app('library');

  @override
  Future<String?> getExternalStoragePath() async => _app('external');

  @override
  Future<List<String>?> getExternalCachePaths() async => [
    _app('externalCache'),
  ];

  @override
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async => [_app('external')];
}

double luminanceOf(Color color) {
  double channel(int value) {
    final s = value / 255;
    return s <= 0.03928
        ? s / 12.92
        : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel((color.r * 255).round()) +
      0.7152 * channel((color.g * 255).round()) +
      0.0722 * channel((color.b * 255).round());
}


double contrastOf(Color a, Color b) {
  final la = luminanceOf(a);
  final lb = luminanceOf(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}


HistoryEntry entry(
  String id, {
  required int dateMs,
  int? sizeBytes,
  String title = 'Item',
  HistoryKind kind = HistoryKind.video,
  bool favorite = false,
}) {
  return HistoryEntry(
    id: id,
    title: title,
    url: 'https://example.invalid/$id',
    filePath: '/tmp/$id.mp4',
    kind: kind,
    dateMs: dateMs,
    sizeBytes: sizeBytes,
    favorite: favorite,
  );
}

/// Installs the per-test fake path provider and the FFmpeg probe stub.
/// Call once at the top of a test file's main().
void installTalosTestDefaults() {
  setUp(() {
    // Each test gets its own empty support directory.
    PathProviderPlatform.instance = FakePathProvider();
  });

  setUpAll(() {
    DownloadManager.ffmpegProbeOverride = (_) async => true;
  });
}
