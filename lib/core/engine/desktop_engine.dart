import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../app_info.dart';
import 'command_builder.dart';
import 'engine.dart';
import 'models.dart';
import 'progress_parser.dart';

/// Stops a child process together with its own children. yt-dlp spawns
/// ffmpeg for merging and extraction, and killing only the parent leaves
/// ffmpeg holding the output files open. On Windows taskkill walks the tree;
/// elsewhere the direct kill is all Dart can signal.
Future<void> killProcessTree(Process process) async {
  if (Platform.isWindows) {
    try {
      final result = await Process.run('taskkill', [
        '/T',
        '/F',
        '/PID',
        '${process.pid}',
      ]);
      if (result.exitCode == 0) return;
    } catch (_) {
      // Fall back to the direct kill below.
    }
  } else if (!Platform.isAndroid && !Platform.isIOS) {
    // Best effort on POSIX: ffmpeg runs as a direct child of yt-dlp, and a
    // surviving child keeps the pipes open so the session never finishes.
    try {
      await Process.run('pkill', ['-TERM', '-P', '${process.pid}']);
    } catch (_) {
      // pkill may not exist; the direct kill is still done.
    }
  }
  process.kill();
}

/// Runs yt-dlp as an external process on desktop platforms.
///
/// The engine binary is either detected on PATH or managed by the app:
/// downloaded once into the support directory and reused afterwards.
class DesktopEngine implements TalosEngine {
  static const _managedName = 'yt-dlp';

  /// The yt-dlp release Talos ships against. Android bundles the same
  /// version (android/app/build.gradle.kts), so both platforms behave
  /// identically. Engine updates arrive with Talos releases instead of
  /// tracking a rolling "latest", so a compromised upstream release
  /// cannot silently become the binary this app installs.
  static const String pinnedEngineVersion = '2026.11.23';

  /// SHA-256 of each pinned asset, taken from the release's
  /// SHA2-256SUMS (also mirrored in GitHub's asset metadata). The hashes
  /// live in the app, not next to the download, so tampering at download
  /// time fails closed.
  static const Map<String, String> pinnedEngineSha256 = {
    'yt-dlp.exe':
        '622ed48023cac1daa52a3bf3a6ac38f03514de214b5f0fa069389fd0f6d17e5c',
    'yt-dlp_macos':
        '57654854886d0398a798895aadf5173e2749fbb5e249b9f3728022ab376e11fb',
    'yt-dlp_linux':
        '249ddb058234276bc449b9cd9492aad9f133bda5923c61a9e39983ae114ef17d',
    'yt-dlp_linux_aarch64':
        'fb847a2e4a9ddc8cf5fcfb4bb7f42ba8969ecf72068def0278074f9d300bd13c',
    'yt-dlp_linux_armv7l.zip':
        'c1d68a42061c42fe7e1563593e9cf450849032efde9fc3ef823708b36b829e48',
    'yt-dlp_musllinux':
        '2c8e854c85f713bee8fa654ba40f39952f0885d9581b90fe7c911ffa56ee2366',
    'yt-dlp':
        'e8665ed64d6b9172773e812f891fb707a0cb1ee8d9ef4fc1acb00cabee4c5256',
  };

  /// The managed Windows FFmpeg build Talos downloads on first use. It is a
  /// specific gyan.dev essentials build, not the rolling "latest", and its
  /// SHA-256 is compiled into the app (taken from that build's published
  /// .sha256 and verified against a local download), so a tampered download
  /// fails closed instead of trusting a checksum fetched from the same host
  /// as the binary. FFmpeg updates arrive with Talos releases, like the
  /// yt-dlp pin above. An already working managed copy is left untouched.
  static const String pinnedFfmpegVersion = '9.0.2';
  static const String pinnedFfmpegUrl =
      'https://www.gyan.dev/ffmpeg/builds/packages/'
      'ffmpeg-9.0.2-essentials_build.zip';
  static const String pinnedFfmpegSha256 =
      '60f467265b1e312373dbcd92200c2618a74850f98d3d078e94296bb3fa2047ba';

  /// The custom command currently running, so an explicit cancel can stop it
  /// even before the UI cancels its stream.
  Process? _customProcess;

  /// Pick the right yt-dlp release asset. Standalone builds are preferred so
  /// the app does not depend on a system Python installation. The generic
  /// asset is only a last resort for platforms without a standalone build.
  static String engineAsset() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return 'yt-dlp.exe';
      case TargetPlatform.macOS:
        return 'yt-dlp_macos';
      case TargetPlatform.linux:
        switch (Abi.current()) {
          case Abi.linuxArm64:
            return 'yt-dlp_linux_aarch64';
          case Abi.linuxArm:
            // The armv7 release only ships a zip containing this binary.
            return 'yt-dlp_linux_armv7l.zip';
          default:
            break;
        }
        try {
          if (File('/etc/alpine-release').existsSync()) {
            return 'yt-dlp_musllinux';
          }
          final ldd = Process.runSync('ldd', ['--version']);
          if (ldd.stdout.toString().toLowerCase().contains('musl')) {
            return 'yt-dlp_musllinux';
          }
        } catch (_) {
          // glibc remains the default when detection is unavailable.
        }
        return 'yt-dlp_linux';
      default:
        return 'yt-dlp';
    }
  }

  Future<Directory> get _binDir async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}bin');
    await dir.create(recursive: true);
    return dir;
  }

  /// Writes transport secrets (proxy credentials, custom headers) to a
  /// random-named file in the app-private bin directory for one yt-dlp run,
  /// so they travel via --config-locations instead of the process command
  /// line. Unix permissions are tightened to owner-only on a best-effort
  /// basis; Windows inherits the per-user app-data ACL. Returns null when
  /// there is nothing secret to write. The caller deletes the file when the
  /// run ends.
  Future<File?> _writeSecretsConfig(String? content) async {
    if (content == null) return null;
    final dir = await _binDir;
    final suffix = Random.secure().nextInt(1 << 32).toRadixString(16);
    final file = File(
      '${dir.path}${Platform.pathSeparator}secrets-$suffix.conf',
    );
    await file.writeAsString(content, flush: true);
    if (!Platform.isWindows) {
      try {
        await Process.run('chmod', ['600', file.path]);
      } catch (_) {
        // Tightening is best effort; the directory is already per-user.
      }
    }
    return file;
  }

  Future<void> _deleteSecretsConfig(File? file) async {
    try {
      await file?.delete();
    } catch (_) {
      // A leftover file in the app-private dir is harmless.
    }
  }

  Future<String?> _managedYtdlpPath() async {
    final dir = await _binDir;
    final name = Platform.isWindows ? '$_managedName.exe' : _managedName;
    final candidate = File('${dir.path}${Platform.pathSeparator}$name');
    return candidate.existsSync() ? candidate.path : null;
  }

  Future<String?> _onPath(String binary) async {
    try {
      final probe = Platform.isWindows ? 'where.exe' : 'which';
      final result = await Process.run(probe, [binary]);
      if (result.exitCode == 0) {
        final first = result.stdout
            .toString()
            .split(RegExp(r'\r?\n'))
            .first
            .trim();
        if (first.isNotEmpty && File(first).existsSync()) return first;
      }
    } catch (_) {
      // Binary lookup is best effort.
    }
    return null;
  }

  Future<String?> ytdlpPath() async =>
      (await _managedYtdlpPath()) ?? (await _onPath(_managedName));

  /// aria2 is optional and only useful when its binary is actually on PATH.
  Future<bool> aria2Available() async => (await _onPath('aria2c')) != null;

  @override
  Future<String?> ffmpegPath(String configured) async {
    if (configured.trim().isNotEmpty && File(configured.trim()).existsSync()) {
      return configured.trim();
    }
    // Managed FFmpeg on Windows wins over PATH because it is fetched by the app.
    final managed = await _managedFfmpegPath();
    if (managed != null) return managed;
    return _onPath('ffmpeg');
  }

  Future<String?> _managedFfmpegPath() async {
    if (!Platform.isWindows) return null;
    final dir = await _binDir;
    final candidate = File('${dir.path}${Platform.pathSeparator}ffmpeg.exe');
    return candidate.existsSync() ? candidate.path : null;
  }

  /// Runs a short-lived process and kills it on timeout. Plain Future.timeout
  /// only stops waiting and leaves the child alive, which can hold files open
  /// or consume CPU for the rest of the session.
  Future<ProcessResult> _runWithTimeout(
    String binary,
    List<String> args,
    Duration timeout,
  ) async {
    final process = await Process.start(binary, args);
    // Escalate: a polite terminate first, then a hard kill after a grace
    // period. A child that ignores terminate (or a grandchild holding the
    // pipes open) must not keep this future waiting past the bound.
    Timer? forceTimer;
    final timer = Timer(timeout, () {
      unawaited(killProcessTree(process));
      forceTimer = Timer(const Duration(seconds: 2), () {
        try {
          process.kill(ProcessSignal.sigkill);
        } catch (_) {
          // Windows has no SIGKILL; taskkill above already forced it.
        }
      });
    });
    try {
      // Drain both pipes at once: waiting for stdout first can deadlock when
      // the child fills the stderr buffer meanwhile.
      final output = await Future.wait([
        process.stdout.transform(const Utf8Decoder(allowMalformed: true)).join(),
        process.stderr.transform(const Utf8Decoder(allowMalformed: true)).join(),
      ]);
      final code = await process.exitCode;
      return ProcessResult(process.pid, code, output[0], output[1]);
    } catch (_) {
      // A decode error must not leave the child running.
      process.kill();
      rethrow;
    } finally {
      timer.cancel();
      forceTimer?.cancel();
    }
  }

  /// The flag that prints a binary's version. FFmpeg (and ffprobe) reject
  /// `--version` with exit code 8, so they need the single-dash form.
  static String versionFlagFor(String binary) {
    final name = binary
        .split(RegExp(r'[/\\]'))
        .last
        .toLowerCase();
    return name.startsWith('ffmpeg') || name.startsWith('ffprobe')
        ? '-version'
        : '--version';
  }

  Future<String?> _versionOf(String binary) async {
    try {
      final result = await _runWithTimeout(binary, [
        versionFlagFor(binary),
      ], const Duration(seconds: 20));
      if (result.exitCode == 0) {
        final out = result.stdout.toString().trim();
        if (out.isNotEmpty) return out;
      }
    } catch (_) {
      // Not runnable.
    }
    return null;
  }

  @override
  Future<EngineStatus> status() async {
    final managed = await _managedYtdlpPath();
    final ytdlp = managed ?? await _onPath(_managedName);
    final version = ytdlp == null ? null : await _versionOf(ytdlp);
    final ffmpeg = await ffmpegPath('');
    return EngineStatus(
      ready: version != null,
      version: version,
      ffmpegPath: ffmpeg,
      managed: managed != null,
    );
  }

  /// Upper bound for one managed binary download (yt-dlp or FFmpeg). The
  /// real assets are tens of MB; the cap only stops a hostile, broken, or
  /// misconfigured response from filling the disk.
  static const int maxBinaryDownloadBytes = 512 * 1024 * 1024;

  /// Whether a streamed download must abort: the announced size is over
  /// [limit], or the bytes received so far already exceed it.
  static bool binaryDownloadExceeds(int received, int? total, int limit) {
    return (total != null && total > limit) || received > limit;
  }

  /// Streams [url] to [target] on disk without buffering the whole file in
  /// memory. Returns the number of bytes written. Throws on HTTP errors or
  /// when the response exceeds [maxBinaryDownloadBytes].
  Future<int> _downloadToFile(
    String url,
    File target,
    void Function(double fraction)? onProgress,
  ) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set('user-agent', 'Talos/${TalosInfo.appVersion}');
      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Download failed with status ${response.statusCode}',
          uri: Uri.parse(url),
        );
      }
      final total = response.contentLength > 0 ? response.contentLength : null;
      // Reject an oversized response before writing anything when the
      // server announces its size.
      if (binaryDownloadExceeds(0, total, maxBinaryDownloadBytes)) {
        throw HttpException('Download too large', uri: Uri.parse(url));
      }
      final sink = target.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.timeout(
          const Duration(minutes: 5),
        )) {
          sink.add(chunk);
          received += chunk.length;
          // Also enforced mid-stream: a server can omit or understate
          // the length header.
          if (binaryDownloadExceeds(received, null, maxBinaryDownloadBytes)) {
            throw HttpException('Download too large', uri: Uri.parse(url));
          }
          if (total != null) onProgress?.call(received / total);
        }
      } finally {
        await sink.close();
      }
      return received;
    } finally {
      client.close();
    }
  }

  /// SHA-256 of a file, computed in chunks without buffering it in memory.
  Future<String> _fileDigest(File file) async {
    final digest = await sha256.bind(file.openRead()).single;
    return digest.toString();
  }

  /// Downloads the pinned [asset] and verifies its SHA-256 against the
  /// hash compiled into the app. Fails closed on any mismatch and never
  /// leaves a partially downloaded binary at [target].
  Future<void> _downloadVerified(
    String asset,
    File target,
    void Function(double fraction)? onPhase, {
    String? extractBinaryName,
  }) async {
    final expected = pinnedEngineSha256[asset];
    if (expected == null) {
      throw StateError('No pinned checksum for $asset');
    }
    final baseUrl =
        'https://github.com/yt-dlp/yt-dlp/releases/download/$pinnedEngineVersion';

    final tmp = File('${target.path}.download');
    try {
      await _downloadToFile('$baseUrl/$asset', tmp, onPhase);
      final digest = await _fileDigest(tmp);
      if (digest != expected) {
        throw StateError('Checksum mismatch for $asset');
      }
      if (extractBinaryName != null) {
        // armv7 ships only a zip. Verify the zip itself, then write the
        // single binary it contains. Decoding runs on another isolate so the
        // UI keeps rendering while the archive is decompressed.
        final zipPath = tmp.path;
        final targetPath = target.path;
        final wanted = extractBinaryName;
        await Isolate.run(() async {
          final archive = ZipDecoder().decodeStream(InputFileStream(zipPath));
          final entry = archive.files.firstWhere(
            (file) => file.isFile && file.name.split('/').last == wanted,
            orElse: () => throw StateError('Engine archive missing $wanted'),
          );
          // Stream the entry to disk instead of materializing the binary.
          final output = OutputFileStream(targetPath);
          try {
            entry.writeContent(output);
          } finally {
            await output.close();
          }
        });
      } else {
        // File.rename does not overwrite an existing file on Windows, so an
        // "Update Engine" run would always fail with a FileSystemException.
        // File.copy replaces the destination on every desktop platform.
        await tmp.copy(target.path);
      }
    } finally {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {
        // A locked temp file left behind is harmless.
      }
    }
  }

  Future<void>? _ensuring;

  /// Ensures a managed yt-dlp binary is present. [force] re-downloads even when
  /// a working engine is already present (desktop only).
  ///
  /// Concurrent callers share one run: two parallel setups would write the
  /// same temp files and could publish a partial binary.
  @override
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  }) {
    final inFlight = _ensuring;
    if (inFlight != null) return inFlight;
    final run = _ensureReady(force: force, onPhase: onPhase);
    _ensuring = run;
    run
        .whenComplete(() {
          if (identical(_ensuring, run)) _ensuring = null;
        })
        .catchError((Object _) {});
    return run;
  }

  Future<void> _ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
  }) async {
    if (!force) {
      final path = await ytdlpPath();
      if (path != null && await _versionOf(path) != null) {
        await _ensureManagedFfmpeg(onPhase: onPhase);
        return;
      }
    }
    final dir = await _binDir;
    final asset = engineAsset();
    final target = File(
      '${dir.path}${Platform.pathSeparator}${Platform.isWindows ? 'yt-dlp.exe' : 'yt-dlp'}',
    );

    onPhase?.call('download', 0);
    await _downloadVerified(
      asset,
      target,
      (fraction) => onPhase?.call('download', fraction),
      extractBinaryName: asset.endsWith('.zip') ? 'yt-dlp_linux_armv7l' : null,
    );

    if (!Platform.isWindows) {
      await Process.run('chmod', ['+x', target.path]);
    }
    onPhase?.call('verify', 1);
    final version = await _versionOf(target.path);
    if (version == null) {
      await target.delete().catchError((_) => target);
      throw const FileSystemException('Downloaded engine failed to start');
    }

    await _ensureManagedFfmpeg(onPhase: onPhase);
  }

  /// Downloads FFmpeg for Windows with SHA-256 verification, extracts the
  /// essential binaries into the managed bin directory, and verifies the result.
  /// Non-Windows platforms rely on PATH or a user-configured binary.
  Future<void> _ensureManagedFfmpeg({
    void Function(String phase, double fraction)? onPhase,
  }) async {
    if (!Platform.isWindows) return;
    final dir = await _binDir;
    final candidate = File('${dir.path}${Platform.pathSeparator}ffmpeg.exe');
    if (candidate.existsSync() && await _versionOf(candidate.path) != null) {
      return;
    }

    // Pinned versioned build: verify against the hash in the app, never a
    // checksum fetched from the same host as the binary.
    const url = pinnedFfmpegUrl;
    onPhase?.call('ffmpeg-download', 0);

    final tmp = File(
      '${dir.path}${Platform.pathSeparator}ffmpeg-essentials.zip.download',
    );
    var extracted = 0;
    try {
      await _downloadToFile(
        url,
        tmp,
        (fraction) => onPhase?.call('ffmpeg-download', fraction),
      );
      final digest = await _fileDigest(tmp);
      if (digest != pinnedFfmpegSha256) {
        throw StateError(
          'Managed FFmpeg failed checksum verification. Install FFmpeg manually and set its path in Settings, update Talos, or try again later.',
        );
      }
      // Decode and extract on another isolate: decompressing two ~80 MB
      // executables on the UI isolate would freeze the app for seconds.
      final zipPath = tmp.path;
      final outputDir = dir.path;
      extracted = await Isolate.run(() async {
        final archive = ZipDecoder().decodeStream(InputFileStream(zipPath));
        var count = 0;
        for (final entry in archive.files) {
          if (!entry.isFile) continue;
          final name = entry.name.split('/').last;
          if (name != 'ffmpeg.exe' && name != 'ffprobe.exe') continue;
          final target = '$outputDir${Platform.pathSeparator}$name';
          // Stream the decompressed binary straight to disk. Decoding
          // entry.content would hold the whole executable in memory.
          final output = OutputFileStream(target);
          try {
            entry.writeContent(output);
          } finally {
            await output.close();
          }
          count++;
        }
        return count;
      });
    } finally {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {
        // A locked temp file left behind is harmless.
      }
    }
    if (extracted != 2 ||
        !File('${dir.path}${Platform.pathSeparator}ffmpeg.exe').existsSync() ||
        !File('${dir.path}${Platform.pathSeparator}ffprobe.exe').existsSync()) {
      throw StateError(
        'FFmpeg archive did not contain both ffmpeg.exe and ffprobe.exe',
      );
    }
    onPhase?.call('ffmpeg-verify', 1);
    final ffmpeg = await _versionOf(candidate.path);
    if (ffmpeg == null) {
      throw const FileSystemException('Managed FFmpeg failed to start');
    }
  }

  @override
  Future<MediaProbe> probe(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
  }) async {
    final binary = await ytdlpPath();
    if (binary == null) {
      throw const FileSystemException('yt-dlp is not available');
    }
    final secrets = await _writeSecretsConfig(
      CommandBuilder.secretsConfigContent(
        proxy: transport.proxy,
        customHeaders: transport.customHeaders,
      ),
    );
    try {
      final args = CommandBuilder.probeArgs(
        url,
        transport: transport,
        secretsConfigPath: secrets?.path,
      );
      final result = await _runWithTimeout(
        binary,
        args,
        const Duration(seconds: 120),
      );
      if (result.exitCode != 0) {
        final stderr = result.stderr.toString().trim();
        throw StateError(
          stderr.isNotEmpty
              ? stderr
              : 'yt-dlp exited with code ${result.exitCode}',
        );
      }
      return parseProbeJson(result.stdout.toString());
    } finally {
      await _deleteSecretsConfig(secrets);
    }
  }

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    return _DesktopDownloadSession(
      this,
      request,
      ffmpegAvailable: ffmpegAvailable,
    );
  }

  @override
  Stream<String> runCustomCommand(
    String template,
    String url, {
    String? workingDir,
  }) async* {
    final binary = await ytdlpPath();
    if (binary == null) {
      yield 'yt-dlp is not available. Set it up from Settings first.';
      return;
    }
    final args = CommandBuilder.customCommandArgs(template, url);
    if (args.isEmpty) {
      yield 'The command template is empty.';
      return;
    }
    final process = await Process.start(
      binary,
      args,
      workingDirectory: workingDir,
    );
    _customProcess = process;
    var killed = false;
    void killProcess() {
      if (killed) return;
      killed = true;
      unawaited(killProcessTree(process));
    }

    // StreamController.onCancel fires when the UI cancels its subscription,
    // which is the only signal available through the Stream<String> interface.
    // Use it to kill the OS process so Cancel actually stops the command.
    final controller = StreamController<String>();
    final merged = StreamGroup.merge([
      process.stdout.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()),
      process.stderr.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()),
    ]);
    final subscription = merged.listen(
      controller.add,
      onError: controller.addError,
      onDone: () async {
        final code = await process.exitCode;
        if (identical(_customProcess, process)) _customProcess = null;
        if (code != 0 && !controller.isClosed) {
          controller.add('Command exited with code $code');
        }
        if (!controller.isClosed) await controller.close();
      },
    );
    controller.onCancel = () {
      killProcess();
      // onDone will not run after a cancel, so forget the process here.
      if (identical(_customProcess, process)) _customProcess = null;
      unawaited(subscription.cancel());
    };
    yield* controller.stream;
  }

  @override
  Future<void> cancelCustomCommand() async {
    final process = _customProcess;
    _customProcess = null;
    if (process != null) await killProcessTree(process);
  }

  /// ffprobe sits next to ffmpeg in every bundle Talos manages, and on
  /// PATH it is found the same way. Null when neither exists.
  Future<String?> _ffprobePath(String configuredFfmpeg) async {
    final ffmpeg = await ffmpegPath(configuredFfmpeg);
    if (ffmpeg != null) {
      final sep = Platform.pathSeparator;
      final sibling = Platform.isWindows ? 'ffprobe.exe' : 'ffprobe';
      final candidate = '${File(ffmpeg).parent.path}$sep$sibling';
      if (File(candidate).existsSync()) return candidate;
    }
    return _onPath('ffprobe');
  }

  @override
  Future<List<EmbeddedSubtitleTrack>> embeddedSubtitleTracks(
    String filePath, {
    String ffmpegLocation = '',
  }) async {
    if (filePath.startsWith('content://')) return const [];
    try {
      final ffprobe = await _ffprobePath(ffmpegLocation);
      if (ffprobe == null) return const [];
      final result = await _runWithTimeout(ffprobe, [
        '-v',
        'error',
        '-show_streams',
        '-of',
        'json',
        filePath,
      ], const Duration(seconds: 30));
      if (result.exitCode != 0) return const [];
      return parseFfprobeSubtitleTracks(result.stdout.toString());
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
      final ffmpeg = await ffmpegPath(ffmpegLocation);
      if (ffmpeg == null) return false;
      final output = File(outputPath);
      await output.parent.create(recursive: true);
      final result = await _runWithTimeout(ffmpeg, [
        '-y',
        '-v',
        'error',
        '-i',
        mediaPath,
        '-map',
        '0:$streamIndex',
        '-c:s',
        'srt',
        outputPath,
      ], const Duration(seconds: 60));
      return result.exitCode == 0 &&
          await output.exists() &&
          await output.length() > 0;
    } catch (_) {
      return false;
    }
  }
}

/// Outputs to keep after a non-zero exit: a playlist can finish most entries
/// and still fail on one, and yt-dlp then exits with code 1. Only files that
/// really exist on disk are kept, and only for playlists; a single-item
/// failure stays a failure.
List<String> keptPlaylistOutputs(
  bool isPlaylist,
  Iterable<String> outputPaths,
  bool Function(String path) exists,
) {
  if (!isPlaylist) return const [];
  return [
    for (final path in outputPaths)
      if (path.isNotEmpty && exists(path)) path,
  ];
}

class _DesktopDownloadSession implements TalosDownloadSession {
  _DesktopDownloadSession(
    this._engine,
    this._request, {
    required this.ffmpegAvailable,
  }) {
    _start();
  }

  final DesktopEngine _engine;
  final DownloadRequest _request;
  final bool ffmpegAvailable;

  final _controller = StreamController<EngineProgress>.broadcast();
  final _outcomeCompleter = Completer<SessionOutcome>();
  Process? _process;
  bool _cancelled = false;
  String? _lastOutputPath;
  final List<String> _outputPaths = [];
  final _stderrTail = <String>[];

  @override
  Stream<EngineProgress> get events => _controller.stream;

  /// Completes when the underlying process or task exits.
  @override
  Future<SessionOutcome> get outcome => _outcomeCompleter.future;

  @override
  Stream<String>? get rawLog => _rawController.stream;
  final _rawController = StreamController<String>.broadcast();

  Future<void> _start() async {
    // This runs unawaited from the constructor. Every path, including a
    // decoder error on non-UTF-8 output, must complete the outcome or the
    // sequential queue would wait forever on this task.
    File? secretsFile;
    try {
      final binary = await _engine.ytdlpPath();
      if (binary == null) {
        _finish(SessionOutcome(error: 'yt-dlp is not available'));
        return;
      }
      if (_request.useAria2 && !await _engine.aria2Available()) {
        _finish(SessionOutcome(error: 'aria2c is not installed'));
        return;
      }
      secretsFile = await _engine._writeSecretsConfig(
        CommandBuilder.secretsConfigContent(
          proxy: _request.proxy,
          customHeaders: _request.customHeaders,
        ),
      );
      final args = CommandBuilder.downloadArgs(
        _request,
        ffmpegAvailable: ffmpegAvailable,
        secretsConfigPath: secretsFile?.path,
      );
      _process = await Process.start(binary, args);
      // A cancel can arrive while Process.start was pending. Kill immediately
      // before the process can write a file with no history row.
      if (_cancelled) {
        _process!.kill();
        _finish(SessionOutcome(error: 'cancelled'));
        return;
      }

      final outDone = _process!.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(_handleLine)
          .asFuture();
      final errDone = _process!.stderr
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen((line) {
            if (_rawController.hasListener) _rawController.add(line);
            _stderrTail.add(line);
            if (_stderrTail.length > 30) _stderrTail.removeAt(0);
          })
          .asFuture();

      final code = await _process!.exitCode;
      // Streams may still hold buffered lines when the process exits; drain
      // them before resolving the outcome so nothing is lost.
      await Future.wait([outDone, errDone]);
      if (_cancelled) {
        _finish(
          SessionOutcome(error: 'cancelled', outputPath: _lastOutputPath),
        );
      } else if (code == 0) {
        _finish(SessionOutcome(outputPath: _lastOutputPath));
      } else {
        // A playlist can fail one entry and exit 1 with the rest finished.
        // Report success for what landed so the manager saves it, and leave
        // the failed entry's ERROR lines in the raw log.
        final kept = keptPlaylistOutputs(
          _request.includePlaylist,
          _outputPaths,
          (path) => File(path).existsSync(),
        );
        if (kept.isNotEmpty) {
          _finish(SessionOutcome(outputPath: kept.last));
        } else {
          final detail = _stderrTail.isNotEmpty
              ? _stderrTail.last
              : 'yt-dlp exited with code $code';
          _finish(SessionOutcome(error: detail, outputPath: _lastOutputPath));
        }
      }
    } catch (error) {
      final process = _process;
      if (process != null) await killProcessTree(process);
      _finish(
        SessionOutcome(
          error: 'Download failed: $error',
          outputPath: _lastOutputPath,
        ),
      );
    } finally {
      await _engine._deleteSecretsConfig(secretsFile);
      if (!_outcomeCompleter.isCompleted) {
        _finish(
          SessionOutcome(
            error: 'Download failed unexpectedly',
            outputPath: _lastOutputPath,
          ),
        );
      }
    }
  }

  void _handleLine(String line) {
    if (_rawController.hasListener) _rawController.add(line);
    final parsed = parseYtdlpLine(line);
    if (parsed == null) return;
    if (parsed.outputPath != null) {
      _lastOutputPath = parsed.outputPath;
      _outputPaths.add(parsed.outputPath!);
    }
    if (!_controller.isClosed) _controller.add(parsed);
  }

  void _finish(SessionOutcome outcome) {
    if (!_controller.isClosed) _controller.close();
    if (!_rawController.isClosed) _rawController.close();
    if (!_outcomeCompleter.isCompleted) _outcomeCompleter.complete(outcome);
  }

  @override
  Future<void> cancel() async {
    _cancelled = true;
    final process = _process;
    if (process != null) await killProcessTree(process);
  }
}

/// Minimal stream merge to avoid an extra dependency for log output.
class StreamGroup {
  static Stream<String> merge(List<Stream<String>> streams) async* {
    final controller = StreamController<String>();
    var open = streams.length;
    for (final stream in streams) {
      stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: () {
          open--;
          if (open == 0) controller.close();
        },
      );
    }
    yield* controller.stream;
  }
}
