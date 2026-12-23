import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'command_builder.dart';
import 'engine.dart';
import 'models.dart';
import 'progress_parser.dart';

/// Runs yt-dlp inside the Android app through Chaquopy.
///
/// Raw yt-dlp output lines are forwarded over an EventChannel and parsed
/// here with the same parser used for desktop subprocesses.
class AndroidEngine implements TalosEngine {
  AndroidEngine() {
    _events = const EventChannel('id.nekonaru.talos/engine/events')
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map))
        .asBroadcastStream();
  }

  static const _method = MethodChannel('id.nekonaru.talos/engine');
  late final Stream<Map<String, dynamic>> _events;

  /// Invokes a native engine method with a hard timeout, so a wedged Python
  /// call can never hang the UI or the queue. Long-running commands pass a
  /// longer timeout.
  static Future<T?> _invoke<T>(
    String method, [
    Map<String, dynamic>? arguments,
    Duration timeout = const Duration(seconds: 120),
  ]) {
    return _method.invokeMethod<T>(method, arguments).timeout(timeout);
  }

  @override
  Future<EngineStatus> status() async {
    try {
      final raw = await _invoke<Map>('status');
      final map = raw?.cast<String, dynamic>() ?? {};
      return EngineStatus(
        ready: map['ready'] == true,
        version: map['version'] as String?,
        ffmpegPath: null,
        managed: true,
      );
    } on PlatformException {
      return EngineStatus(
        ready: false,
        version: null,
        ffmpegPath: null,
        managed: true,
      );
    } on MissingPluginException {
      return EngineStatus(
        ready: false,
        version: null,
        ffmpegPath: null,
        managed: true,
      );
    } on TimeoutException {
      return EngineStatus(
        ready: false,
        version: null,
        ffmpegPath: null,
        managed: true,
      );
    }
  }

  @override
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  }) async {
    onPhase?.call('setup', 0);
    var ready = await _invoke<bool>('setup') ?? false;
    if (!ready) {
      // A transient Python start failure can be recovered by a second call.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      ready = await _invoke<bool>('setup') ?? false;
    }
    if (!ready) {
      throw PlatformException(
        code: 'engine_setup_failed',
        message: 'Engine failed to initialize',
      );
    }
  }

  @override
  Future<MediaProbe> probe(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
  }) async {
    final String? raw;
    try {
      raw = await _invoke<String>('probe', {
        'url': url,
        'proxy': transport.proxy,
        'cookiesPath': transport.cookiesPath,
        'userAgent': transport.userAgent,
        'customHeaders': transport.customHeaders,
        'forceIpv4': transport.forceIpv4,
      });
    } on MissingPluginException {
      throw const FormatException('Engine is unavailable');
    }
    if (raw == null || raw.isEmpty) {
      throw const FormatException('Engine returned no data');
    }
    return parseProbeJson(raw);
  }

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    // The embedded Android runtime merges separate streams with the bundled
    // FFmpegKit instead of a spawnable ffmpeg binary.
    final args = CommandBuilder.downloadArgs(request, ffmpegAvailable: false);
    // Always merge with the bundled FFmpegKit on Android. A user-entered
    // ffmpeg path is not a spawnable binary here, so it must not disable the
    // merge and leave two orphan stream files.
    final session = _AndroidDownloadSession(
      this,
      args,
      merge: request.videoMode,
    );
    session.start();
    return session;
  }

  /// Parses the Python-side track list. Shared with tests through
  /// [parseEmbeddedSubtitleTracks] so the wire format stays in one place.
  static List<EmbeddedSubtitleTrack> parseTrackList(String raw) {
    return parseEmbeddedSubtitleTracks(raw);
  }

  @override
  Future<List<EmbeddedSubtitleTrack>> embeddedSubtitleTracks(
    String filePath, {
    String ffmpegLocation = '',
  }) async {
    if (filePath.startsWith('content://')) return const [];
    try {
      final raw = await _invoke<String>('list_subtitle_tracks', {
        'filePath': filePath,
      }, const Duration(seconds: 30));
      if (raw == null || raw.isEmpty) return const [];
      return parseTrackList(raw);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> extractEmbeddedSubtitle({
    required String mediaPath,
    required int streamIndex,
    required String outputPath,
    String ffmpegLocation = '',
  }) async {
    if (mediaPath.startsWith('content://')) return false;
    try {
      final ok = await _invoke<bool>('extract_subtitle', {
        'filePath': mediaPath,
        'streamIndex': streamIndex,
        'outputPath': outputPath,
      }, const Duration(seconds: 60));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Android merges with FFmpegKit inside the app; there is no spawnable
  /// FFmpeg binary to point yt-dlp at.
  @override
  Future<String?> ffmpegPath(String configured) async => null;

  @override
  Stream<String> runCustomCommand(
    String template,
    String url, {
    String? workingDir,
  }) async* {
    // Tokenize here, not in Python: the two tokenizers disagreed (a
    // backslash made Dart see a harmless token while shlex saw --exec), and
    // the risky-command filter inspects the Dart tokens.
    final args = CommandBuilder.customCommandArgs(template, url);
    // A command can legitimately run for many minutes (playlist, archive), so
    // it gets a much longer bound than a metadata call.
    final output = await _invoke<String>('custom', {
      'args': jsonEncode(args),
      'workingDir': workingDir,
    }, const Duration(minutes: 30));
    // Split the buffered output into real lines: the dialog caps and renders
    // per line, and one huge string would defeat that.
    for (final line in (output ?? '').split('\n')) {
      yield line;
    }
  }

  @override
  Future<void> cancelCustomCommand() async {
    try {
      await _invoke<void>('cancel_custom').timeout(const Duration(seconds: 5));
    } catch (_) {
      // The command may already be gone.
    }
  }
}

class _AndroidDownloadSession implements TalosDownloadSession {
  _AndroidDownloadSession(this._engine, this._args, {this._merge = false}) {
    _taskId = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  }

  final AndroidEngine _engine;
  final List<String> _args;
  final bool _merge;
  late final String _taskId;

  final _controller = StreamController<EngineProgress>.broadcast();
  final _rawController = StreamController<String>.broadcast();
  final _outcomeCompleter = Completer<SessionOutcome>();
  StreamSubscription<Map<String, dynamic>>? _subscription;
  String? _lastOutputPath;
  String? _lastError;

  @override
  Stream<EngineProgress> get events => _controller.stream;

  @override
  Future<SessionOutcome> get outcome => _outcomeCompleter.future;

  @override
  Stream<String>? get rawLog => _rawController.stream;

  Future<void> start() async {
    try {
      // The subscription itself can fail (for example when the EventChannel
      // is not registered). Keep it inside the try so the outcome always
      // completes and the sequential queue can never hang on this task.
      _subscription = _engine._events.listen(
        _handleEvent,
        onError: (Object error) {
          _finish(
            SessionOutcome(
              error: 'Engine event stream failed: $error',
              outputPath: _lastOutputPath,
            ),
          );
        },
      );
      await AndroidEngine._invoke<void>('start', {
        'taskId': _taskId,
        'args': _args,
        'merge': _merge,
      });
    } catch (e) {
      // A missing plugin or any other channel failure must complete the
      // outcome too. Otherwise the sequential queue awaits forever.
      final message = e is PlatformException && e.message != null
          ? e.message!
          : 'Engine failed to start: $e';
      _finish(SessionOutcome(error: message));
    }
  }

  void _handleEvent(Map<String, dynamic> event) {
    // A buffered or duplicate event after the terminal one must not touch
    // the closed controllers.
    if (_outcomeCompleter.isCompleted) return;
    if (event['taskId'] != _taskId) return;
    final kind = event['event'];
    switch (kind is String ? kind : null) {
      case 'line':
        final rawLine = event['line'] as String?;
        if (rawLine == null) break;
        if (_rawController.hasListener) _rawController.add(rawLine);
        final parsed = parseYtdlpLine(rawLine);
        if (parsed == null) break;
        if (parsed.outputPath != null) _lastOutputPath = parsed.outputPath;
        if (parsed.error != null) _lastError = parsed.error;
        _controller.add(parsed);
      case 'done':
        // The native status is authoritative. Transient ERROR lines from a
        // recovered item must not turn a successful download into a failure.
        final outputs = event['outputs'];
        if (outputs is List) {
          for (final value in outputs) {
            if (value is String && value.isNotEmpty) {
              _lastOutputPath = value;
              _controller.add(EngineProgress(outputPath: value));
            }
          }
        }
        final message = event['message'] as String?;
        if (message != null && message.isNotEmpty) {
          _finish(SessionOutcome(error: message, outputPath: _lastOutputPath));
        } else {
          _finish(SessionOutcome(outputPath: _lastOutputPath));
        }
      case 'error':
        final message =
            (event['message'] as String?) ?? _lastError ?? 'Download failed';
        _finish(SessionOutcome(error: message, outputPath: _lastOutputPath));
      case 'cancelled':
        _finish(
          SessionOutcome(error: 'cancelled', outputPath: _lastOutputPath),
        );
    }
  }

  void _finish(SessionOutcome outcome) {
    _subscription?.cancel();
    if (!_controller.isClosed) _controller.close();
    if (!_rawController.isClosed) _rawController.close();
    if (!_outcomeCompleter.isCompleted) _outcomeCompleter.complete(outcome);
  }

  @override
  Future<void> cancel() async {
    try {
      await AndroidEngine._invoke<void>('cancel', {
        'taskId': _taskId,
      }).timeout(const Duration(seconds: 15));
    } catch (_) {
      // The native side may be gone; finalizing locally below is enough.
    }
    _finish(SessionOutcome(error: 'cancelled', outputPath: _lastOutputPath));
  }
}
