import 'dart:async';

import 'models.dart';

/// Outcome of a finished download session.
class SessionOutcome {
  SessionOutcome({this.outputPath, this.error});
  final String? outputPath;
  final String? error;
  bool get success => error == null;
}

/// One subtitle stream embedded inside a finished media file.
class EmbeddedSubtitleTrack {
  const EmbeddedSubtitleTrack({
    required this.index,
    required this.language,
    required this.codec,
    required this.codecName,
  });

  /// Stream index inside the container (ffmpeg/ffprobe numbering).
  final int index;

  /// Language tag from the container, '' when the stream has none.
  final String language;

  /// Codec name such as 'subrip', 'mov_text', 'ass', or '' when unknown.
  final String codec;

  /// Human title from the container, '' when the stream has none.
  final String codecName;
}

/// A running download, streaming progress events.
abstract class TalosDownloadSession {
  Stream<EngineProgress> get events;

  /// Completes when the underlying process or task exits.
  Future<SessionOutcome> get outcome;

  /// Raw log lines from the engine, if available. Not all engines provide this.
  Stream<String>? get rawLog;

  Future<void> cancel();
}

/// Abstract download engine. Desktop uses a local yt-dlp process, Android
/// runs yt-dlp inside the app through Chaquopy.
abstract class TalosEngine {
  Future<EngineStatus> status();

  /// Resolves the FFmpeg binary to use: [configured] first, then whatever
  /// the platform provides (an app-managed copy, then PATH). Null when there
  /// is none. Android merges in-process with FFmpegKit and has no spawnable
  /// binary, so it returns null there.
  Future<String?> ffmpegPath(String configured) async => null;

  /// Downloads or repairs the managed engine if needed. [force] re-downloads
  /// even when a working engine is already present (desktop only). The
  /// version is pinned by the app, so this never follows a rolling release.
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  });

  /// Reads media metadata. [transport] carries the same cookies, headers,
  /// proxy and IPv4 preference a download would use.
  Future<MediaProbe> probe(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
  });

  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  });

  /// Runs a user template and yields raw log lines.
  Stream<String> runCustomCommand(
    String template,
    String url, {
    String? workingDir,
  });

  /// Stops a running custom command when the platform can reach it. Desktop
  /// stops it by cancelling the stream; Android needs this explicit call.
  Future<void> cancelCustomCommand() async {}

  /// Lists subtitle streams embedded in a finished local media file, so
  /// the player can offer them next to sidecar tracks. Empty when the
  /// file has none, the platform cannot inspect it (content URIs), or
  /// probing fails. Implementations must never throw.
  /// [ffmpegLocation] is the FFmpeg the user configured, so probing uses
  /// the same tool as playback instead of always PATH.
  Future<List<EmbeddedSubtitleTrack>> embeddedSubtitleTracks(
    String filePath, {
    String ffmpegLocation = '',
  }) async => const [];

  /// Extracts one embedded subtitle stream to a caller-chosen output
  /// path (an .srt sidecar the player can decode). Returns false when
  /// extraction is unsupported or fails. Implementations must never
  /// throw.
  Future<bool> extractEmbeddedSubtitle({
    required String mediaPath,
    required int streamIndex,
    required String outputPath,
    String ffmpegLocation = '',
  }) async => false;
}
