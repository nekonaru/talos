import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'background_service.dart';
import 'history_store.dart';
import 'ids.dart';
import 'insights.dart';
import 'preset_store.dart';
import 'quiet_hours.dart';
import 'partial_manifest.dart';
import 'output_naming.dart';
import 'queue_store.dart';
import 'saved_link_store.dart';
import 'settings_store.dart';
import 'engine/engine.dart';
import 'engine/engine_factory.dart';
import 'engine/models.dart';
import 'folder_rules.dart';
import 'storage_bridge.dart';
import 'storage_cleanup.dart';

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.title,
    required this.url,
    required this.kind,
    required this.request,
    this.thumbnailUrl,
  });

  final String id;
  final String title;
  final String url;
  final HistoryKind kind;
  final DownloadRequest request;
  final String? thumbnailUrl;

  TaskStatus status = TaskStatus.queued;
  double progress = 0;
  String stage = 'queued';
  int? downloadedBytes;
  int? totalBytes;
  double? speedBytesPerSecond;
  final List<double> speedSamples = [];
  double? etaSeconds;
  int? playlistIndex;
  int? playlistCount;
  String? outputPath;

  /// All files reported by the engine. A playlist merge produces one output
  /// per entry, so saving only [outputPath] would orphan the other items.
  final List<String> outputPaths = [];
  String? error;

  /// While retrying, the task is queued but must not start before this time:
  /// the backoff delay is part of the retry policy, not just UI state.
  DateTime? retryNotBefore;

  /// Set when the watchdog stopped a stalled task. A cancel outcome is then
  /// reported as a retryable failure instead of a user cancellation.
  bool stallDetected = false;
  final List<String> log = [];

  /// Set when the user cancels while the task is running but before an engine
  /// session exists yet. [_run] checks this before starting the download so a
  /// tap on Cancel during the setup window is never silently ignored.
  bool cancelRequested = false;

  /// Set when the user pauses while the task is running but before the
  /// engine outcome arrives. [_run] turns the resulting cancelled outcome
  /// into a paused task instead of a cancelled one, keeping partial files
  /// so a later resume can continue. Unlike cancel, pause never deletes.
  bool pauseRequested = false;

  /// Number of automatic retries already used by the queue. A manual Retry
  /// creates a fresh task, so this always starts at zero.
  int attempts = 0;
}

/// Error codes resolved to localized text by the UI. Kept as constants so a
/// failed task stores a stable code rather than a hardcoded English message.
const String kErrSafNotWritable = 'talos.err.safNotWritable';
const String kErrSaveToDownloads = 'talos.err.saveToDownloads';
const String kErrNoOutput = 'talos.err.noOutput';

/// How a failed download should be treated by automatic retry. Stable
/// failures (storage, permissions, unsupported URLs) will fail the same way
/// on every retry, so they get no automatic attempts. Transient failures
/// (network, timeouts, rate limits) use the configured budget. Unknown
/// failures also use the budget, matching the historical behavior.
enum RetryCategory { transient, stable, unknown }

RetryCategory retryCategoryForError(String? error) {
  if (error == null || error.isEmpty) return RetryCategory.unknown;
  final text = error.toLowerCase();
  const stableMarks = [
    'permission denied',
    'no space left',
    'read-only',
    'read only file system',
    'unsupported url',
    'invalid url',
    'not a valid url',
    'is a directory',
  ];
  for (final mark in stableMarks) {
    if (text.contains(mark)) return RetryCategory.stable;
  }
  const transientMarks = [
    'timeout',
    'timed out',
    'connection',
    'network',
    'temporar',
    '429',
    '503',
    'reset by peer',
    'broken pipe',
    'stalled',
    'eof occurred',
    'name or service not known',
    'temporary failure',
  ];
  for (final mark in transientMarks) {
    if (text.contains(mark)) return RetryCategory.transient;
  }
  return RetryCategory.unknown;
}

/// Automatic retry budget for [error]: zero for stable failures and for
/// cancellations, otherwise the user configured [configuredAttempts].
int retryBudgetForError(String? error, int configuredAttempts) {
  if (error == null || error == 'cancelled') return 0;
  if (error == kErrSafNotWritable || error == kErrSaveToDownloads) return 0;
  if (retryCategoryForError(error) == RetryCategory.stable) return 0;
  return configuredAttempts < 0 ? 0 : configuredAttempts;
}

/// Parses a pasted list of URLs: one per line, blank lines and `#` comment
/// lines are skipped, only the first whitespace-separated token of each
/// line is considered, and duplicates are removed keeping the first
/// occurrence. Only http(s) URLs with a host survive.
List<String> parseUrlList(String text) {
  final seen = <String>{};
  final urls = <String>[];
  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final token = line.split(RegExp(r'\s+')).first.trim();
    final uri = Uri.tryParse(token);
    if (uri == null) continue;
    if (uri.scheme != 'http' && uri.scheme != 'https') continue;
    if (uri.host.isEmpty) continue;
    if (!seen.add(token)) continue;
    urls.add(token);
  }
  return urls;
}

/// Total remaining time estimate for the active queue, from the engine ETA
/// of the running task. Queued tasks have no live ETA, and a stale ETA
/// kept from a previous run (pause, retry) would mislead, so only the
/// running task counts. Null when it has not reported an ETA yet.
Duration? queueRemainingSeconds(Iterable<DownloadTask> tasks) {
  var total = 0.0;
  var known = false;
  for (final task in tasks) {
    if (task.status != TaskStatus.running) {
      continue;
    }
    final eta = task.etaSeconds;
    if (eta == null || eta < 0) continue;
    total += eta;
    known = true;
  }
  if (!known) return null;
  return Duration(seconds: total.round());
}

/// Snapshot used by the Android home-screen widget: the running task (if
/// any) drives the title and progress bar, waiting tasks (queued or
/// paused) drive the count line.
({String title, int percent, int queued, bool hasRunning, bool hasPaused})
queueWidgetState(Iterable<DownloadTask> tasks) {
  String title = '';
  var percent = 0;
  var queued = 0;
  var hasRunning = false;
  var hasPaused = false;
  for (final task in tasks) {
    switch (task.status) {
      case TaskStatus.running:
        if (!hasRunning) {
          hasRunning = true;
          title = task.title;
          percent = (task.progress * 100).round().clamp(0, 100);
        }
      case TaskStatus.queued:
        queued++;
      case TaskStatus.paused:
        queued++;
        hasPaused = true;
      case TaskStatus.completed:
      case TaskStatus.failed:
      case TaskStatus.cancelled:
    }
  }
  return (
    title: title,
    percent: percent,
    queued: queued,
    hasRunning: hasRunning,
    hasPaused: hasPaused,
  );
}

/// Builds a download request from global settings for paths that queue
/// without opening Configure (batch fetch, bulk import). Every transport
/// setting is carried over, including custom headers: silently dropping
/// one would make queued items fail where a single download succeeds.
DownloadRequest requestFromSettings(
  TalosSettings settings, {
  required String url,
  required bool audio,
  required String outputDir,
  String archivePath = '',
  bool includePlaylist = true,
}) {
  return DownloadRequest(
    url: url,
    videoMode: !audio,
    outputDir: outputDir,
    maxHeight: audio
        ? null
        : (settings.defaultMaxHeight == 0 ? null : settings.defaultMaxHeight),
    audioFormat: audio ? settings.defaultAudioFormat : 'mp3',
    audioBitrate: audio ? settings.defaultAudioBitrate : '192',
    embedSubtitles: settings.embedSubtitles,
    embedMetadata: settings.embedMetadata,
    includePlaylist: includePlaylist,
    filenameTemplate: settings.filenameTemplate,
    proxy: settings.proxy,
    rateLimit: settings.rateLimit,
    useAria2: settings.useAria2,
    concurrentFragments: settings.concurrentFragments,
    ffmpegPath: settings.ffmpegPath,
    sponsorBlockCategories: settings.sponsorBlockEnabled
        ? settings.sponsorBlockCategories
        : '',
    cookiesPath: settings.cookiesPath,
    subtitleLanguage: settings.subtitleLanguage,
    restrictFilenames: settings.restrictFilenames,
    cropArtwork: settings.cropArtwork,
    subtitleFormat: settings.subtitleFormat,
    forceIpv4: settings.forceIpv4,
    remuxContainer: settings.remuxContainer,
    maxFilesize: settings.maxFilesize,
    userAgent: settings.userAgent,
    formatSort: settings.formatSort,
    downloadSubtitles: settings.downloadSubtitles,
    autoSubtitle: settings.autoSubtitle,
    keepSubtitles: settings.keepSubtitles,
    downloadArchive: archivePath,
    clipStartSeconds: settings.clipStartSeconds,
    clipEndSeconds: settings.clipEndSeconds,
    customHeaders: settings.customHeaders,
  );
}

/// Transport subset for probes, mirroring what [requestFromSettings] gives
/// a download. Without it, a site that needs cookies fails at the probe
/// stage even though the download would work.
ProbeTransport probeTransportFromSettings(TalosSettings settings) {
  return ProbeTransport(
    proxy: settings.proxy,
    cookiesPath: settings.cookiesPath,
    userAgent: settings.userAgent,
    customHeaders: settings.customHeaders,
    forceIpv4: settings.forceIpv4,
  );
}

/// Sequential download queue. One task runs at a time so engine output is
/// unambiguous and sites are not hammered with parallel requests.
class DownloadManager extends ChangeNotifier {
  DownloadManager._(
    this._engine,
    this._history,
    this._settings,
    this._outputDir,
    this.savedLinks,
    this.presets,
    this._partials,
  );

  final TalosEngine _engine;
  final HistoryStore _history;
  final SettingsStore _settings;
  String _outputDir;

  /// Temp files this app created in user folders, so cleanup never deletes
  /// someone else's partial download.
  final PartialManifest _partials;

  /// Shared so Home, Configure and Reset all see one source of truth.
  final SavedLinkStore savedLinks;
  final PresetStore presets;

  static Future<DownloadManager> create({
    TalosEngine? engine,
    bool restoreQueue = false,
  }) async {
    // Start all independent loads at once. Each store reads a JSON file and
    // resolves the support directory; awaiting them sequentially delayed the
    // first frame by the sum of those round trips.
    final settingsFuture = SettingsStore.load();
    final historyFuture = HistoryStore.load();
    final savedFuture = SavedLinkStore.load();
    final presetFuture = PresetStore.load();
    final partialsFuture = PartialManifest.load();
    final sdkFuture = TalosStorageBridge.androidSdkInt();
    final treeFuture = Platform.isAndroid
        ? TalosStorageBridge.treeUri()
        : Future<String?>.value(null);

    final settings = await settingsFuture;
    final androidSdkInt = await sdkFuture;
    // The public Downloads folder is the default on Android: API 28 and
    // older writes it directly; API 29+ copies through MediaStore after
    // the download. SAF or a custom path overrides either.
    final outputDir = settings.value.downloadFolder?.trim().isNotEmpty == true
        ? settings.value.downloadFolder!.trim()
        : await defaultDownloadDirectory(androidSdkInt: androidSdkInt);
    // Reconcile the persisted SAF tree URI against the native side: if the
    // bridge no longer finds it (folder deleted, grant revoked), clear it so
    // downloads fall back to app-private storage instead of silently failing.
    if (Platform.isAndroid) {
      try {
        final bridgeUri = await treeFuture;
        if ((bridgeUri ?? '').isEmpty &&
            settings.value.downloadFolderSAF.isNotEmpty) {
          await settings.mutate((s) => s.copyWith(downloadFolderSAF: ''));
        }
      } catch (_) {
        // A transient channel error must not discard the user's folder choice.
      }
    }
    final history = await historyFuture;
    final manager = DownloadManager._(
      engine ?? createEngine(),
      history,
      settings,
      outputDir,
      await savedFuture,
      await presetFuture,
      await partialsFuture,
    );
    if (restoreQueue) {
      for (final saved in await QueueStore.load()) {
        manager._tasks.add(
          DownloadTask(
              id: saved.id,
              title: saved.title,
              url: saved.url,
              kind: saved.kind,
              request: saved.request,
              thumbnailUrl: saved.thumbnailUrl,
            )
            ..attempts = saved.attempts
            ..status = saved.paused ? TaskStatus.paused : TaskStatus.queued
            ..stage = saved.paused ? 'paused' : 'queued',
        );
      }
      if (manager._tasks.isNotEmpty) unawaited(manager._pump());
    }
    await manager.applyHistoryRetention();
    // File deletion can touch storage repeatedly; never delay first frame.
    unawaited(manager.applyAutoDelete());
    // After the restore: a queued task may still own an old .part file, and
    // deleting it would restart that download from zero.
    if (settings.value.autoCleanTemp && manager._tasks.isEmpty) {
      try {
        final support = await getApplicationSupportDirectory();
        // Free cleanup inside the app's own folder; in the user's download
        // folder only files this app recorded, never a browser's .part.
        await cleanTemporaryFiles(support);
        await cleanTemporaryFiles(
          Directory(outputDir),
          ownedPaths: manager._partials.paths,
        );
      } catch (_) {
        // Cleanup is best effort and must never delay app startup.
      }
    }
    return manager;
  }

  /// Deletes finished files (and their history rows) older than the
  /// configured auto-delete age. Opt-in and off by default. A file that
  /// cannot be deleted keeps its history row so nothing is orphaned
  /// silently; a file that is already gone just drops the row.
  Future<void> applyAutoDelete({DateTime? now}) async {
    final days = _settings.value.autoDeleteFilesAfterDays;
    if (days <= 0) return;
    final reference = now ?? DateTime.now();
    final cutoff = reference
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final stale = staleEntries(_history.entries, cutoff);
    if (stale.isEmpty) return;
    final removable = <String>[];
    for (final entry in stale) {
      if (entry.filePath.isEmpty) {
        removable.add(entry.id);
        continue;
      }
      final exists = entry.filePath.startsWith('content://')
          ? true
          : File(entry.filePath).existsSync();
      if (!exists) {
        removable.add(entry.id);
        continue;
      }
      try {
        if (await TalosStorageBridge.deleteDownloadedFile(entry.filePath)) {
          removable.add(entry.id);
        }
      } catch (_) {
        // Keep the row: the user can still see and retry the file.
      }
    }
    if (removable.isNotEmpty) await _history.removeMany(removable);
  }

  /// Drops history rows older than the configured retention. Safe to call
  /// whenever the retention setting changes.
  Future<void> applyHistoryRetention() async {
    final days = _settings.value.historyRetentionDays;
    if (days <= 0) return;
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    await _history.pruneBefore(cutoff);
  }

  SettingsStore get settings => _settings;
  HistoryStore get history => _history;
  TalosEngine get engine => _engine;

  /// Temp files this app created in user folders (see [PartialManifest]).
  Set<String> get partialPaths => _partials.paths;
  String get outputDirectory =>
      _settings.value.downloadFolder?.trim().isNotEmpty == true
      ? _settings.value.downloadFolder!.trim()
      : _outputDir;

  final List<DownloadTask> _tasks = [];

  /// Running engine sessions keyed by their task, so several downloads
  /// can run at once (see [queueConcurrency]). With the default of 1
  /// this holds at most one entry, matching the historical behavior.
  final Map<DownloadTask, TalosDownloadSession> _sessionsByTask = {};
  bool _pumping = false;
  int _resetGeneration = 0;
  DateTime? _lastProgressNotify;
  Timer? _progressNotifyTimer;
  Timer? _wifiRetryTimer;
  Timer? _quietRetryTimer;
  Timer? _batteryRetryTimer;
  Timer? _chargingRetryTimer;
  Timer? _storageRetryTimer;
  Timer? _scheduleTimer;
  bool _queuePersistScheduled = false;
  final Set<Completer<void>> _resetSignals = {};

  List<DownloadTask> get tasks => List.unmodifiable(_tasks);
  List<DownloadTask> get activeTasks => _tasks
      .where(
        (t) =>
            t.status == TaskStatus.running ||
            t.status == TaskStatus.queued ||
            t.status == TaskStatus.paused,
      )
      .toList();
  List<DownloadTask> get finishedTasks => _tasks
      .where(
        (t) =>
            t.status != TaskStatus.running &&
            t.status != TaskStatus.queued &&
            t.status != TaskStatus.paused,
      )
      .toList();

  Future<void> enqueue(
    DownloadRequest request, {
    required String title,
    required HistoryKind kind,
    String? thumbnailUrl,
  }) async {
    final task = DownloadTask(
      id: newLocalId(),
      title: title,
      url: request.url,
      kind: kind,
      request: request,
      thumbnailUrl: thumbnailUrl,
    );
    _tasks.add(task);
    notifyListeners();
    unawaited(_persistQueue());
    unawaited(_pump());
  }

  /// Probes [urls] one by one and enqueues each discovered item with the
  /// global settings. Used by bulk import so the queue screen does not need
  /// its own copy of the request-building logic. Failures are counted, not
  /// thrown: one bad link must not block the rest of the list.
  Future<({int queued, int failed})> enqueueDiscoveredUrls(
    List<String> urls, {
    required bool audio,
  }) async {
    final settings = _settings.value;
    try {
      await _engine.ensureReady();
    } catch (_) {
      // Probing below reports the real failure per URL.
    }
    final outputDir = audio
        ? (settings.audioFolder?.isNotEmpty == true
              ? settings.audioFolder!
              : outputDirectory)
        : (settings.videoFolder?.isNotEmpty == true
              ? settings.videoFolder!
              : outputDirectory);
    var archivePath = '';
    if (settings.downloadArchive) {
      try {
        final support = await getApplicationSupportDirectory();
        archivePath =
            '${support.path}${Platform.pathSeparator}download_archive.txt';
      } catch (_) {
        archivePath = '';
      }
    }
    var queued = 0;
    var failed = 0;
    for (final url in urls) {
      try {
        final probe = await _engine.probe(
          url,
          transport: probeTransportFromSettings(settings),
        );
        await enqueue(
          requestFromSettings(
            settings,
            url: probe.webpageUrl,
            audio: audio,
            outputDir: outputDir,
            archivePath: archivePath,
            includePlaylist: probe.isPlaylist,
          ),
          title: probe.title,
          kind: audio ? HistoryKind.audio : HistoryKind.video,
          thumbnailUrl: probe.thumbnail,
        );
        queued++;
      } catch (_) {
        failed++;
      }
    }
    return (queued: queued, failed: failed);
  }

  /// Stops one engine session without ever blocking the queue on a broken
  /// engine or plugin.
  Future<void> _cancelSession(TalosDownloadSession session) async {
    try {
      await session.cancel().timeout(const Duration(seconds: 15));
    } catch (_) {
      // The session may already be gone.
    }
  }

  Future<void> cancel(DownloadTask task) async {
    if (task.status == TaskStatus.paused) {
      // The UI shows a Cancel button for paused tasks, so cancelling must
      // work there too instead of silently doing nothing.
      task.pauseRequested = false;
      task.status = TaskStatus.cancelled;
      task.stage = 'cancelled';
      notifyListeners();
      await _persistQueue();
      await _maybeStopForeground();
      return;
    }
    if (task.status == TaskStatus.queued) {
      task.status = TaskStatus.cancelled;
      notifyListeners();
      await _persistQueue();
      // Cancelling the last queued task can leave no work for the pump, so
      // stop the foreground service here as well.
      await _maybeStopForeground();
      return;
    }
    // Only a running task maps to the active session. Cancelling a failed,
    // cancelled or completed task must not kill an unrelated download.
    if (task.status != TaskStatus.running) return;
    // Record the intent immediately. The session may be null during setup or
    // already cleared during post-processing, so the flag is the reliable
    // signal in both windows.
    task.cancelRequested = true;
    final active = _sessionsByTask[task];
    if (active == null) {
      // No live process to stop; finalize synchronously so the UI reflects it
      // and no history row is written later.
      task.status = TaskStatus.cancelled;
      notifyListeners();
    } else {
      await _cancelSession(active);
    }
  }

  /// Pauses one task without cancelling it. A queued task simply stops
  /// being eligible to start. A running task gets its session stopped, but
  /// the partial file stays on disk so resume can continue from it (yt-dlp
  /// resumes `.part` files by default). Pausing is per task: the rest of
  /// the queue keeps moving.
  Future<void> pauseTask(DownloadTask task) async {
    if (task.status == TaskStatus.queued) {
      task.status = TaskStatus.paused;
      task.stage = 'paused';
      notifyListeners();
      await _persistQueue();
      await _maybeStopForeground();
      return;
    }
    if (task.status != TaskStatus.running) return;
    task.pauseRequested = true;
    final active = _sessionsByTask[task];
    if (active == null) {
      // No live process to stop (setup window): settle as paused now and
      // let [_run] checkpoints see the flag instead of starting anything.
      task.status = TaskStatus.paused;
      task.stage = 'paused';
      notifyListeners();
      await _persistQueue();
      return;
    }
    await _cancelSession(active);
    // The engine outcome drives the final status in [_run]: a cancelled
    // outcome with pauseRequested becomes paused, never cancelled.
  }

  /// Resumes a paused task by re-queueing it in place. The pump restarts it
  /// with its original request, so the engine can continue the partial file.
  Future<void> resumeTask(DownloadTask task) async {
    if (task.status != TaskStatus.paused) return;
    task.pauseRequested = false;
    task.etaSeconds = null;
    task.status = TaskStatus.queued;
    task.stage = 'queued';
    notifyListeners();
    await _persistQueue();
    if (!_settings.value.queuePaused) kickQueue();
  }

  /// Moves a waiting task [delta] positions in the queue order. The running
  /// task and finished rows never move, and a move never swaps across them,
  /// so priority only reshuffles work that has not started yet.
  void moveTask(DownloadTask task, int delta) {
    if (delta == 0) return;
    if (task.status != TaskStatus.queued && task.status != TaskStatus.paused) {
      return;
    }
    final from = _tasks.indexOf(task);
    if (from < 0) return;
    var to = from + delta;
    if (to < 0) to = 0;
    if (to >= _tasks.length) to = _tasks.length - 1;
    for (var i = from; i != to; i += delta > 0 ? 1 : -1) {
      final neighbor = _tasks[i + (delta > 0 ? 1 : -1)];
      if (neighbor.status != TaskStatus.queued &&
          neighbor.status != TaskStatus.paused) {
        return;
      }
    }
    _tasks.removeAt(from);
    _tasks.insert(to, task);
    notifyListeners();
    unawaited(_persistQueue());
  }

  /// Moves a waiting task to the front of the waiting segment, so it is the
  /// next download to start once the running one finishes.
  void promoteTask(DownloadTask task) {
    if (task.status != TaskStatus.queued && task.status != TaskStatus.paused) {
      return;
    }
    final from = _tasks.indexOf(task);
    if (from < 0) return;
    var to = 0;
    while (to < _tasks.length &&
        _tasks[to].status != TaskStatus.queued &&
        _tasks[to].status != TaskStatus.paused) {
      to++;
    }
    if (to >= from) return;
    _tasks.removeAt(from);
    _tasks.insert(to, task);
    notifyListeners();
    unawaited(_persistQueue());
  }

  Future<void> retry(DownloadTask task) async {
    // A stale menu can retry a task that already runs again: that would drop
    // the running task from the list and download the same media twice.
    if (task.status == TaskStatus.running || task.status == TaskStatus.queued) {
      return;
    }
    final configured = task.request.videoMode
        ? _settings.value.videoFolder
        : _settings.value.audioFolder;
    final outputDir = configured?.trim().isNotEmpty == true
        ? configured!.trim()
        : outputDirectory;
    // Copying from the stored request keeps every field, so future options
    // are never accidentally dropped when a task is retried.
    final rebuilt = task.request.copyWith(outputDir: outputDir);
    _tasks.remove(task);
    await enqueue(
      rebuilt,
      title: task.title,
      kind: task.kind,
      thumbnailUrl: task.thumbnailUrl,
    );
  }

  void removeTask(DownloadTask task) {
    if (task.status == TaskStatus.running || task.status == TaskStatus.queued) {
      return;
    }
    _tasks.remove(task);
    notifyListeners();
    unawaited(_persistQueue());
  }

  void clearFinished() {
    // Paused tasks are still active work the user intends to resume, so
    // clearing finished rows must never sweep them away.
    _tasks.removeWhere(
      (t) =>
          t.status != TaskStatus.running &&
          t.status != TaskStatus.queued &&
          t.status != TaskStatus.paused,
    );
    notifyListeners();
    unawaited(_persistQueue());
  }

  /// Cancels active work and removes every task. Used by "Reset all data";
  /// the generation bump makes any in-flight [_run] skip writing history
  /// after the reset, so a cancelled download cannot repopulate the list.
  /// Restores the default download directory after settings are reset.
  Future<void> refreshOutputDirectory() async {
    final sdk = await TalosStorageBridge.androidSdkInt();
    _outputDir = await defaultDownloadDirectory(androidSdkInt: sdk);
    notifyListeners();
  }

  Future<void> resetAll() async {
    _resetGeneration++;
    // Release every run that is stuck waiting on an engine outcome.
    for (final signal in _resetSignals) {
      if (!signal.isCompleted) signal.complete();
    }
    _resetSignals.clear();
    for (final task in _tasks) {
      task.cancelRequested = true;
    }
    final actives = _sessionsByTask.values.toList();
    _sessionsByTask.clear();
    for (final session in actives) {
      await _cancelSession(session);
    }
    _wifiRetryTimer?.cancel();
    _wifiRetryTimer = null;
    _quietRetryTimer?.cancel();
    _quietRetryTimer = null;
    _batteryRetryTimer?.cancel();
    _batteryRetryTimer = null;
    _chargingRetryTimer?.cancel();
    _chargingRetryTimer = null;
    _storageRetryTimer?.cancel();
    _storageRetryTimer = null;
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    _tasks.clear();
    notifyListeners();
    await _persistQueue();
    await stopForegroundService();
  }

  /// Marks a task paused when a pause was requested before the engine
  /// session ever started. Unlike cancel, nothing is deleted and the task
  /// stays in the queue for resume.
  Future<void> _finishPausedBeforeStart(DownloadTask task) async {
    task.status = TaskStatus.paused;
    task.stage = 'paused';
    notifyListeners();
    await _persistQueue();
    await _maybeStopForeground();
  }

  /// Marks a task cancelled when a stop was requested before the engine
  /// session ever started. No file or history row exists at this point.
  Future<void> _finishCancelledBeforeStart(DownloadTask task) async {
    task.status = TaskStatus.cancelled;
    task.stage = 'cancelled';
    notifyListeners();
    await _persistQueue();
    await _maybeStopForeground();
  }

  /// Finalize a task cancelled after the engine reported success but before
  /// post-processing finished. No history row is written in this case.
  Future<void> _cancelAfterOutcome(DownloadTask task) async {
    task.status = TaskStatus.cancelled;
    task.stage = 'cancelled';
    notifyListeners();
    await _persistQueue();
    await _maybeStopForeground();
  }

  /// Move a task to a new position in the queue. Indices refer to the
  /// queued/running order shown by the Active tab, i.e. only tasks whose
  /// status is not completed. [newIndex] is the final insertion index
  /// (the same semantics Flutter's onReorderItem uses), so it already
  /// accounts for the removed item.
  void reorder(int oldIndex, int newIndex) {
    final visible = _tasks
        .where((t) => t.status != TaskStatus.completed)
        .toList();
    if (oldIndex < 0 || oldIndex >= visible.length) return;
    final moved = visible.removeAt(oldIndex);
    if (newIndex < 0) newIndex = 0;
    if (newIndex > visible.length) newIndex = visible.length;
    visible.insert(newIndex, moved);
    // Rebuild internal order: keep visibility-ordered tasks ahead of
    // completed ones (finished tasks are not shown in Active anyway).
    final completed = _tasks
        .where((t) => t.status == TaskStatus.completed)
        .toList();
    _tasks
      ..clear()
      ..addAll(visible)
      ..addAll(completed);
    notifyListeners();
    unawaited(_persistQueue());
  }

  /// Progress events can arrive many times per second. Coalesce them so the
  /// whole widget tree is not rebuilt on every line of yt-dlp output.
  void _notifyProgress({String? notificationText}) {
    if (notificationText != null) {
      unawaited(updateForegroundServiceText(notificationText));
    }
    final now = DateTime.now();
    final elapsed = _lastProgressNotify == null
        ? 1000
        : now.difference(_lastProgressNotify!).inMilliseconds;
    if (elapsed >= 100) {
      _lastProgressNotify = now;
      notifyListeners();
      return;
    }
    _progressNotifyTimer ??= Timer(Duration(milliseconds: 100 - elapsed), () {
      _progressNotifyTimer = null;
      _lastProgressNotify = DateTime.now();
      notifyListeners();
    });
  }

  /// Pauses starting new downloads. The task already running is allowed to
  /// finish; only the head of the queue is held back.
  Future<void> setQueuePaused(bool paused) async {
    await _settings.mutate((s) => s.copyWith(queuePaused: paused));
    await refreshForegroundQueueState(paused);
    if (!paused) kickQueue();
  }

  /// Cancels every task that has not started yet. Running tasks are untouched.
  Future<void> clearQueued() async {
    final pending = _tasks.where((t) => t.status == TaskStatus.queued).toSet();
    if (pending.isEmpty) return;
    // No queued work remains, so pending gate timers have nothing to recheck.
    _wifiRetryTimer?.cancel();
    _wifiRetryTimer = null;
    _quietRetryTimer?.cancel();
    _quietRetryTimer = null;
    _batteryRetryTimer?.cancel();
    _batteryRetryTimer = null;
    // Stall watchdogs belong to individual runs and keep their own
    // timers; clearing queued work does not touch them.
    _chargingRetryTimer?.cancel();
    _chargingRetryTimer = null;
    _storageRetryTimer?.cancel();
    _storageRetryTimer = null;
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    for (final task in pending) {
      task.status = TaskStatus.cancelled;
      task.stage = 'cancelled';
    }
    _tasks.removeWhere(pending.contains);
    notifyListeners();
    await _persistQueue();
    await _maybeStopForeground();
  }

  /// Called when a setting that affects the queue changes, for example when
  /// WiFi-only is turned off while downloads are waiting for a network.
  void kickQueue() {
    _wifiRetryTimer?.cancel();
    _wifiRetryTimer = null;
    _quietRetryTimer?.cancel();
    _quietRetryTimer = null;
    _batteryRetryTimer?.cancel();
    _batteryRetryTimer = null;
    // Stall watchdogs belong to individual runs: re-evaluating gates
    // must not disarm them.
    _chargingRetryTimer?.cancel();
    _chargingRetryTimer = null;
    _storageRetryTimer?.cancel();
    _storageRetryTimer = null;
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    // A running pump may be waiting with free slots; wake it so a newly
    // eligible task starts now instead of after the next completion.
    _wakePump();
    if (!_pumping) unawaited(_pump());
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    // A late engine event must never notify a disposed listener.
    final sessions = _sessionsByTask.values.toList();
    _sessionsByTask.clear();
    for (final session in sessions) {
      unawaited(session.cancel().catchError((Object _) {}));
    }
    unawaited(stopForegroundService());
    _progressNotifyTimer?.cancel();
    _wifiRetryTimer?.cancel();
    _quietRetryTimer?.cancel();
    _batteryRetryTimer?.cancel();
    _chargingRetryTimer?.cancel();
    _storageRetryTimer?.cancel();
    _scheduleTimer?.cancel();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Completes when something new can fill a free slot (a task was added,
  /// resumed, or a retry delay ended). Without it the pump only wakes when
  /// a running download finishes.
  Completer<void>? _pumpWake;

  void _wakePump() {
    final wake = _pumpWake;
    _pumpWake = null;
    if (wake != null && !wake.isCompleted) wake.complete();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    try {
      final running = <Future<void>>{};
      while (true) {
        // A disposed manager must not start new engine work.
        if (_disposed) break;
        // Android stays sequential: the embedded engine serializes
        // downloads internally, so parallel slots there would only add
        // contention. Desktop honors the configured concurrency.
        final concurrency = Platform.isAndroid
            ? 1
            : _settings.value.queueConcurrency.clamp(1, 3);
        while (running.length < concurrency) {
          final next = await _pickNextTask();
          if (next == null) break;
          late final Future<void> run;
          run = _runWithRetry(next).whenComplete(() => running.remove(run));
          running.add(run);
        }
        if (running.isEmpty) break;
        final wake = Completer<void>();
        _pumpWake = wake;
        await Future.any([...running, wake.future]);
        if (identical(_pumpWake, wake)) _pumpWake = null;
      }
    } finally {
      _pumping = false;
    }
  }

  /// Picks the next task to start, applying every gate (pause, schedule,
  /// quiet hours, battery, charging, storage, WiFi) exactly as the
  /// sequential pump did. Returns null when nothing may start right now;
  /// gate retry timers re-arm the pump later.
  Future<DownloadTask?> _pickNextTask() async {
    while (true) {
      if (_disposed) return null;
      final loopGeneration = _resetGeneration;
      final now = nowOverride != null ? nowOverride!() : DateTime.now();
      DownloadTask? next;
      DateTime? earliest;
      // Tasks are stored in display order, and the first READY queued one
      // wins so drag-to-reorder still controls priority. A task that is
      // backing off or scheduled for later is skipped, not treated as a
      // reason to hold the whole queue.
      for (final task in _tasks) {
        if (task.status != TaskStatus.queued) continue;
        final retryAt = task.retryNotBefore;
        if (retryAt != null && now.isBefore(retryAt)) {
          if (earliest == null || retryAt.isBefore(earliest)) {
            earliest = retryAt;
          }
          continue;
        }
        final scheduled = task.request.scheduledAtMs;
        if (scheduled != null && now.millisecondsSinceEpoch < scheduled) {
          task.stage = 'scheduled';
          final at = DateTime.fromMillisecondsSinceEpoch(scheduled);
          if (earliest == null || at.isBefore(earliest)) earliest = at;
          continue;
        }
        next = task;
        break;
      }
      if (next == null) {
        if (earliest != null) {
          notifyListeners();
          _scheduleTimer?.cancel();
          final delay = earliest.difference(now);
          _scheduleTimer = Timer(
            delay < const Duration(seconds: 1)
                ? const Duration(seconds: 1)
                : delay,
            () {
              _scheduleTimer = null;
              if (!_pumping) unawaited(_pump());
            },
          );
        }
        return null;
      }
      if (_settings.value.queuePaused) {
        next.stage = 'queuePaused';
        notifyListeners();
        return null;
      }
      if (_settings.value.quietHoursEnabled) {
        final now = nowOverride != null ? nowOverride!() : DateTime.now();
        final active = isWithinQuietHours(
          now,
          _settings.value.quietStartHour,
          _settings.value.quietEndHour,
        );
        if (!active) {
          next.stage = 'quietHours';
          notifyListeners();
          _quietRetryTimer?.cancel();
          _quietRetryTimer = Timer(quietRetryDelay, () {
            _quietRetryTimer = null;
            if (!_pumping) unawaited(_pump());
          });
          return null;
        }
      }
      if (_settings.value.batterySaverEnabled) {
        final threshold = _settings.value.batteryThreshold;
        final low = batteryProbeOverride != null
            ? await batteryProbeOverride!(threshold)
            : await TalosStorageBridge.isBatteryLow(threshold);
        // A null result means the native bridge is unavailable. Allow the
        // download instead of stranding the queue on an unknown state.
        if (low == true) {
          next.stage = 'batteryLow';
          notifyListeners();
          _batteryRetryTimer?.cancel();
          _batteryRetryTimer = Timer(batteryRetryDelay, () {
            _batteryRetryTimer = null;
            if (!_pumping) unawaited(_pump());
          });
          return null;
        }
      }
      if (_settings.value.chargingOnly) {
        final charging = chargingProbeOverride != null
            ? await chargingProbeOverride!()
            : await TalosStorageBridge.isCharging();
        // A null result means the bridge is unavailable. Allow the queue
        // instead of blocking on an unknown charging state.
        if (charging == false) {
          next.stage = 'waitingCharging';
          notifyListeners();
          _chargingRetryTimer?.cancel();
          _chargingRetryTimer = Timer(chargingRetryDelay, () {
            _chargingRetryTimer = null;
            if (!_pumping) unawaited(_pump());
          });
          return null;
        }
      }
      final minFree = _settings.value.minFreeSpaceMb;
      if (minFree > 0) {
        // Measure the volume the file will really land on: a folder rule
        // can redirect it to another disk.
        final targetDir =
            folderForUrl(_settings.value.folderRules, next.request.url) ??
            next.request.outputDir;
        final freeMb = freeSpaceOverride != null
            ? await freeSpaceOverride!()
            : await TalosStorageBridge.freeSpaceMb(targetDir);
        if (freeMb != null && freeMb < minFree) {
          next.stage = 'lowStorage';
          notifyListeners();
          _storageRetryTimer?.cancel();
          _storageRetryTimer = Timer(storageRetryDelay, () {
            _storageRetryTimer = null;
            if (!_pumping) unawaited(_pump());
          });
          return null;
        }
      }
      if (_settings.value.wifiOnly) {
        final onWifi = wifiProbeOverride != null
            ? await wifiProbeOverride!()
            : await TalosStorageBridge.isOnWifi();
        // A null result means the bridge is unavailable or the platform has
        // no WiFi concept. Allow the download rather than blocking forever.
        if (onWifi == false) {
          // Pause the queue instead of failing the task. Downloads resume
          // automatically when WiFi returns, without losing progress state.
          next.stage = 'waitingForWifi';
          notifyListeners();
          _wifiRetryTimer?.cancel();
          _wifiRetryTimer = Timer(wifiRetryDelay, () {
            _wifiRetryTimer = null;
            if (!_pumping) unawaited(_pump());
          });
          return null;
        }
      }
      if (loopGeneration != _resetGeneration) continue;
      if (next.status != TaskStatus.queued) continue;
      if (_settings.value.queuePaused) {
        next.stage = 'queuePaused';
        notifyListeners();
        return null;
      }
      return next;
    }
  }

  /// Runs one task and applies the automatic-retry policy afterwards.
  /// Runs concurrently with sibling tasks when the queue concurrency
  /// setting allows it; each run owns its session, stall timer, and
  /// progress clock inside [_run].
  Future<void> _runWithRetry(DownloadTask task) async {
    try {
      await _run(task);
    } catch (error) {
      // One task must never wedge the pump.
      final session = _sessionsByTask.remove(task);
      if (session != null) await _cancelSession(session);
      task.status = TaskStatus.failed;
      task.error = 'internal: $error';
      notifyListeners();
      await _persistQueue();
    }
    if (task.status == TaskStatus.completed) {
      // The temp files were renamed or removed by now; forget them.
      unawaited(_partials.remove(task.outputPaths.expand(partialSiblingsOf)));
    }
    // Transient failures can be retried automatically. Stable storage
    // errors and explicit cancellation are never retried.
    if (task.status == TaskStatus.failed &&
        !task.cancelRequested &&
        !task.pauseRequested &&
        task.attempts <
            retryBudgetForError(
              task.error,
              _settings.value.autoRetryAttempts,
            ) &&
        _retryable(task.error)) {
      final generation = _resetGeneration;
      task.attempts++;
      task.stage = 'retrying';
      task.error = null;
      task.etaSeconds = null;
      task.status = TaskStatus.queued;
      _tasks.remove(task);
      _tasks.insert(0, task);
      notifyListeners();
      await _persistQueue();
      // Linear keeps 2s, 4s, 6s. Exponential caps at 8x to avoid a
      // runaway wait when the network is down for a long time.
      final multiplier = _settings.value.retryBackoff == 'exponential'
          ? (1 << (task.attempts - 1)).clamp(1, 8)
          : task.attempts;
      // Small jitter avoids several tasks retrying at the same instant.
      final jitter = Duration(milliseconds: Random().nextInt(400));
      final delay = retryDelayBase * multiplier + jitter;
      // Mark the wait: the task stays visible as queued, but the picker
      // skips it until the delay ends, so another slot cannot grab it
      // immediately and defeat the backoff.
      task.retryNotBefore = DateTime.now().add(delay);
      await Future.delayed(delay);
      task.retryNotBefore = null;
      // A reset during the backoff cleared the old tasks. Re-scan instead
      // of leaving the pump with nothing armed.
      if (generation != _resetGeneration) return;
      _wakePump();
    }
  }

  Future<void> _run(DownloadTask task) async {
    final generation = _resetGeneration;
    // Progress coalescing state belongs to one task only. A timer left over
    // from the previous download must not fire after this task starts.
    _progressNotifyTimer?.cancel();
    _progressNotifyTimer = null;
    _lastProgressNotify = null;
    task.status = TaskStatus.running;
    task.stage = 'starting';
    notifyListeners();
    unawaited(_persistQueue());

    if (_settings.value.downloadNotification) {
      try {
        await requestTalosNotificationPermission();
        await ensureForegroundService(text: task.title);
      } catch (_) {
        // The notification is optional; the download must still run.
      }
    }
    if (task.pauseRequested && !task.cancelRequested) {
      await _finishPausedBeforeStart(task);
      return;
    }
    if (task.cancelRequested || generation != _resetGeneration) {
      await _finishCancelledBeforeStart(task);
      return;
    }

    // Resolve a unique output filename before download. Every non-playlist
    // download must always run: when the target name already exists, Talos
    // writes "name(1).ext", "name(2).ext" and so on. The user asked for
    // unlimited repeats of the same video without any hidden deduplication.
    DownloadRequest effectiveRequest = task.request;
    final ruleFolder = folderForUrl(
      _settings.value.folderRules,
      task.request.url,
    );
    if (ruleFolder != null) {
      effectiveRequest = effectiveRequest.copyWith(outputDir: ruleFolder);
    }
    final typed = task.request.outputFilename?.trim();
    try {
      // Use the effective directory so a folder rule is not defeated by the
      // uniqueness check looking somewhere else.
      final dir = Directory(effectiveRequest.outputDir);
      if (typed != null && typed.isNotEmpty) {
        final unique = await _uniqueFilename(dir, typed);
        if (unique != typed) {
          effectiveRequest = effectiveRequest.copyWith(outputFilename: unique);
        }
      } else if (!task.request.includePlaylist) {
        // Listing runs asynchronously so a large Downloads folder does not
        // freeze the UI while a download is being enqueued.
        final base = await _uniqueOutputTemplate(
          dir,
          _sanitizeFilenameComponent(task.title),
        );
        effectiveRequest = effectiveRequest.copyWith(
          // The base is a literal title: escape % so yt-dlp does not read
          // it as a template field.
          outputFilename: '${escapeOutputTemplate(base)}.%(ext)s',
        );
      }
    } catch (_) {
      // Directory access can fail on unusual paths (for example SAF content
      // URIs); fall back to the requested name unchanged.
    }

    try {
      final dir = Directory(effectiveRequest.outputDir);
      if (!dir.existsSync()) dir.createSync(recursive: true);
    } catch (_) {
      // Output directory may not be creatable (e.g. user picked a read-only path).
    }

    final configuredFfmpeg = _settings.value.ffmpegPath.trim();
    final ffmpeg = await _resolveFfmpeg(configuredFfmpeg);
    // Hand the exact binary to the session so --ffmpeg-location matches
    // what availability was decided on. The stored request is untouched.
    final sessionRequest = ffmpeg.location.isEmpty
        ? effectiveRequest
        : effectiveRequest.copyWith(ffmpegPath: ffmpeg.location);
    if (task.pauseRequested && !task.cancelRequested) {
      await _finishPausedBeforeStart(task);
      return;
    }
    if (task.cancelRequested || generation != _resetGeneration) {
      await _finishCancelledBeforeStart(task);
      return;
    }

    final session = _engine.download(
      sessionRequest,
      ffmpegAvailable: ffmpeg.available,
    );
    // A cancel may have arrived while download() was starting the process.
    if (task.pauseRequested && !task.cancelRequested) {
      await _cancelSession(session);
      await _finishPausedBeforeStart(task);
      return;
    }
    if (task.cancelRequested || generation != _resetGeneration) {
      await _cancelSession(session);
      await _finishCancelledBeforeStart(task);
      return;
    }
    _sessionsByTask[task] = session;
    task.stallDetected = false;
    var lastProgressAt = DateTime.now();
    Timer? stallTimer;
    final stallMinutes = _settings.value.stallTimeoutMinutes;
    if (stallMinutes > 0) {
      stallTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!identical(_sessionsByTask[task], session) ||
            task.cancelRequested) {
          return;
        }
        if (task.status != TaskStatus.running) return;
        if (DateTime.now().difference(lastProgressAt).inMinutes <
            stallMinutes) {
          return;
        }
        task.stallDetected = true;
        unawaited(session.cancel().catchError((Object _) {}));
      });
    }
    final rawSubscription = session.rawLog?.listen((line) {
      if (task.log.length < 500) task.log.add(line);
    }, onError: (Object _) {});
    // A dead event stream must not leave the queue waiting forever.
    final streamFailure = Completer<SessionOutcome>();
    final subscription = session.events.listen(
      (event) {
        lastProgressAt = DateTime.now();
        if (event.error != null) {
          task.error = event.error;
          notifyListeners();
          return;
        }
        if (event.fraction != null) task.progress = event.fraction!.clamp(0, 1);
        if (event.stage != null) task.stage = event.stage!;
        if (event.downloadedBytes != null) {
          task.downloadedBytes = event.downloadedBytes;
        }
        if (event.totalBytes != null) task.totalBytes = event.totalBytes;
        if (event.speedBytesPerSecond != null) {
          task.speedBytesPerSecond = event.speedBytesPerSecond;
          task.speedSamples.add(event.speedBytesPerSecond!);
          if (task.speedSamples.length > 40) {
            task.speedSamples.removeAt(0);
          }
        }
        if (event.etaSeconds != null) task.etaSeconds = event.etaSeconds;
        if (event.playlistIndex != null) {
          task.playlistIndex = event.playlistIndex;
        }
        if (event.playlistCount != null) {
          task.playlistCount = event.playlistCount;
        }
        if (event.outputPath != null) {
          task.outputPath = event.outputPath;
          if (!task.outputPaths.contains(event.outputPath)) {
            task.outputPaths.add(event.outputPath!);
            // Record the temp siblings now, while the file is being
            // written, so cleanup can recognize them later.
            unawaited(
              _partials.add(partialSiblingsOf(event.outputPath!)),
            );
          }
        }
        final percent = (task.progress * 100).round();
        final speed = task.speedBytesPerSecond == null
            ? ''
            : ' · ${task.speedBytesPerSecond!.round()} B/s';
        _notifyProgress(notificationText: '${task.title} · $percent%$speed');
      },
      onError: (Object error) {
        if (!streamFailure.isCompleted) {
          streamFailure.complete(
            SessionOutcome(error: 'Engine event stream failed: $error'),
          );
        }
      },
    );

    // Never wait forever on an engine that lost its outcome: a reset or a
    // broken event stream releases the pump as well.
    var engineFinished = false;
    final outcomeFuture = session.outcome
        .then((value) {
          engineFinished = true;
          return value;
        })
        .catchError(
          (Object error) => SessionOutcome(error: 'Engine failed: $error'),
        );
    final resetSignal = Completer<void>();
    _resetSignals.add(resetSignal);
    final outcome = await Future.any<SessionOutcome>([
      outcomeFuture,
      streamFailure.future,
      resetSignal.future.then((_) => SessionOutcome(error: 'cancelled')),
    ]);
    _resetSignals.remove(resetSignal);
    if (!engineFinished) await _cancelSession(session);
    stallTimer?.cancel();
    await subscription.cancel();
    await rawSubscription?.cancel();
    // A stale run resuming after a reset+re-enqueue must not clear the newer
    // session's reference.
    if (identical(_sessionsByTask[task], session)) {
      _sessionsByTask.remove(task);
    }

    // A pause that arrived only now, after the engine already finished,
    // must not stop post-processing: the download is done, and pausing
    // here would make resume re-download it under a colliding name
    // (Title(1)) even though the finished file already exists. Ignore
    // the late pause and let the outcome stand.
    if (task.pauseRequested && !task.cancelRequested) {
      task.pauseRequested = false;
    }
    // A reset or a cancel that arrived while the engine was finishing (there
    // are several awaits below) invalidates all post-processing.
    if (generation != _resetGeneration || task.cancelRequested) {
      task.status = TaskStatus.cancelled;
      task.stage = 'cancelled';
      notifyListeners();
      await _persistQueue();
      await _maybeStopForeground();
      return;
    }

    if (outcome.error == null) {
      // A transient ERROR line from a recovered playlist item must not leave
      // a stale error on a successful task.
      task.error = null;
      if (outcome.outputPath != null &&
          !task.outputPaths.contains(outcome.outputPath)) {
        task.outputPaths.add(outcome.outputPath!);
      }
      if (task.outputPaths.isEmpty && task.outputPath != null) {
        task.outputPaths.add(task.outputPath!);
      }

      final saf = _settings.value.downloadFolderSAF.trim();
      // A plain per-type folder the user chose is authoritative: the file is
      // already there and must not be relocated into Downloads/Talos.
      final requestedDir = effectiveRequest.outputDir.trim();
      final plainSet =
          requestedDir.isNotEmpty &&
          !requestedDir.startsWith('content://') &&
          requestedDir != _outputDir;
      final directWrite = _outputDir == '/storage/emulated/0/Download/Talos';
      final savedPaths = <String>[];
      final copiedPaths = <String>[];
      final sizes = <int?>[];
      // Local originals are deleted only after every output was saved. Deleting
      // each one right after its copy would make the public copy the only
      // remaining one, so a later failure could destroy the file entirely.
      final localPathsToDelete = <String>[];
      Future<void> deleteLocalOriginals() async {
        for (final path in localPathsToDelete) {
          try {
            await File(path).delete();
          } catch (_) {
            // Best effort; the file stays behind in the app sandbox.
          }
        }
        localPathsToDelete.clear();
      }

      // Intermediate streams (the raw video/audio parts) are deleted once the
      // engine merges them, but their Destination lines were already recorded.
      // Saving a missing path would fail the whole task, or add ghost history
      // rows on desktop. Only drop a missing path when a later output really
      // survived (the merged file), never when nothing exists at all.
      bool survives(String path) =>
          path.startsWith('content://') || File(path).existsSync();
      // Subtitle sidecars belong to their video, not to their own row.
      final surviving = withoutSubtitleSidecars(
        task.outputPaths.where(survives).toList(),
      );
      // Only narrow the list when something really survived; if nothing
      // exists yet (a fake engine in tests, an unusual platform) keep the
      // reported paths untouched.
      if (surviving.isNotEmpty) {
        task.outputPaths
          ..clear()
          ..addAll(surviving);
      }

      for (final localPath in task.outputPaths) {
        // A cancel can arrive while the engine is finishing or while a file
        // is being copied. Never write history for a cancelled task.
        if (task.cancelRequested || generation != _resetGeneration) {
          for (final copied in copiedPaths) {
            await TalosStorageBridge.deleteDownloadedFile(copied);
          }
          await _cancelAfterOutcome(task);
          return;
        }
        var workingPath = localPath;
        if (Platform.isAndroid &&
            localPath.isNotEmpty &&
            !localPath.startsWith('content://') &&
            !plainSet) {
          final displayName = localPath.split(Platform.pathSeparator).last;
          final localSize = await _fileSize(localPath);
          if (task.cancelRequested || generation != _resetGeneration) {
            for (final copied in copiedPaths) {
              await TalosStorageBridge.deleteDownloadedFile(copied);
            }
            await deleteLocalOriginals();
            await _cancelAfterOutcome(task);
            return;
          }
          String? saved;
          if (saf.isNotEmpty) {
            saved = await TalosStorageBridge.copyToTree(localPath, displayName);
          } else if (!directWrite) {
            saved = await TalosStorageBridge.saveToDownloads(
              localPath,
              displayName,
            );
          } else {
            saved = localPath; // API 24-28 direct write.
          }
          if (task.cancelRequested || generation != _resetGeneration) {
            if (saved != null && saved != localPath) {
              await TalosStorageBridge.deleteDownloadedFile(saved);
            }
            for (final copied in copiedPaths) {
              await TalosStorageBridge.deleteDownloadedFile(copied);
            }
            await _cancelAfterOutcome(task);
            return;
          }
          if (saved == null) {
            // Remove the public copies so nothing is orphaned, but keep the
            // local originals: they are the only remaining copies and a retry
            // can use them.
            for (final copied in copiedPaths) {
              await TalosStorageBridge.deleteDownloadedFile(copied);
            }
            task.status = TaskStatus.failed;
            task.error = saf.isNotEmpty
                ? kErrSafNotWritable
                : kErrSaveToDownloads;
            notifyListeners();
            await _persistQueue();
            await _maybeStopForeground();
            return;
          }
          if (saved != localPath) {
            localPathsToDelete.add(localPath);
            workingPath = saved;
            copiedPaths.add(saved);
            sizes.add(localSize);
          } else {
            sizes.add(localSize);
          }
        } else {
          sizes.add(await _fileSize(workingPath));
        }
        savedPaths.add(workingPath);
      }

      if (generation != _resetGeneration || task.cancelRequested) {
        for (final copied in copiedPaths) {
          await TalosStorageBridge.deleteDownloadedFile(copied);
        }
        // A cancelled task writes no history row: its local files go too.
        await deleteLocalOriginals();
        await _cancelAfterOutcome(task);
        return;
      }
      if (savedPaths.isEmpty) {
        // The engine reported success but named no file: keep the task
        // visible as a failure instead of silently dropping it.
        task.status = TaskStatus.failed;
        task.error = kErrNoOutput;
        notifyListeners();
        await _persistQueue();
        await _maybeStopForeground();
        return;
      }
      // Every output is safely saved: the local originals can go now.
      await deleteLocalOriginals();
      if (!_settings.value.privateMode) {
        for (var i = 0; i < savedPaths.length; i++) {
          // A reset or a cancel can run between two awaited writes: stop
          // adding rows so "Reset all data" cannot be repopulated and a
          // cancelled task writes nothing more.
          if (generation != _resetGeneration || task.cancelRequested) return;
          await _history.add(
            HistoryEntry(
              id: savedPaths.length == 1 ? task.id : '${task.id}-$i',
              title: task.title,
              url: task.url,
              filePath: savedPaths[i],
              kind: task.kind,
              dateMs: DateTime.now().millisecondsSinceEpoch,
              sizeBytes: i < sizes.length ? sizes[i] : null,
              thumbnailUrl: task.thumbnailUrl,
            ),
          );
        }
      }
      if (generation != _resetGeneration || task.cancelRequested) return;
      if (!_settings.value.privateMode && savedPaths.length == 1) {
        final path = savedPaths.first;
        try {
          if (_settings.value.autoFavorite) {
            await _history.toggleFavorite(task.id);
          }
          if (_settings.value.autoOpen) {
            await TalosStorageBridge.openUri(path);
          }
          if (_settings.value.autoShare) {
            await TalosStorageBridge.shareUri(path);
          }
        } catch (_) {
          // Optional actions must never fail an already completed download.
        }
      }
      task.outputPath = savedPaths.isNotEmpty ? savedPaths.last : null;
      task.outputPaths
        ..clear()
        ..addAll(savedPaths);
      // Completed work moves to the Finished tab via history.
      task.status = TaskStatus.completed;
      task.stage = 'completed';
      _tasks.remove(task);
    } else if (outcome.error == 'cancelled') {
      if (task.pauseRequested && !task.cancelRequested && !task.stallDetected) {
        // User pause: keep the partial file and the queue slot. Resume
        // restarts the engine, which continues the `.part` file.
        task.status = TaskStatus.paused;
        task.stage = 'paused';
      } else if (task.stallDetected) {
        // A watchdog stop is a retryable failure, not a user cancellation.
        task.status = TaskStatus.failed;
        task.error = 'stalled';
      } else {
        task.status = TaskStatus.cancelled;
      }
    } else {
      task.status = TaskStatus.failed;
      task.error = outcome.error;
    }
    // A pause flag must not leak into a later failed/completed state: only
    // a task that actually paused keeps it, so resume can clear it.
    if (task.status != TaskStatus.paused) task.pauseRequested = false;
    notifyListeners();
    await _persistQueue();
    await _maybeStopForeground();
  }

  QueuedDownload _toQueued(DownloadTask task) => QueuedDownload(
    id: task.id,
    title: task.title,
    url: task.url,
    kind: task.kind,
    request: task.request,
    thumbnailUrl: task.thumbnailUrl,
    attempts: task.attempts,
    paused: task.status == TaskStatus.paused,
  );

  /// Snapshot of the work that survives a restart, for export.
  List<QueuedDownload> exportQueue() => [
    for (final task in _tasks)
      if (task.status == TaskStatus.queued ||
          task.status == TaskStatus.running ||
          task.status == TaskStatus.paused)
        _toQueued(task),
  ];

  /// Adds persisted queue items to the live queue and starts them. Without
  /// this, an imported queue would only exist on disk and be overwritten by
  /// the next persist of the running manager.
  Future<int> importQueue(
    Iterable<QueuedDownload> items, {
    bool replace = false,
  }) async {
    var changed = false;
    if (replace) {
      // The import dialog promises to replace the pending queue. A running
      // task is never touched; paused tasks are pending work too and are
      // replaced along with queued ones.
      final before = _tasks.length;
      _tasks.removeWhere(
        (task) =>
            task.status == TaskStatus.queued ||
            task.status == TaskStatus.paused,
      );
      changed = _tasks.length != before;
    }
    var added = 0;
    for (final item in items) {
      if (_tasks.any((task) => task.id == item.id)) continue;
      _tasks.add(
        DownloadTask(
            id: item.id,
            title: item.title,
            url: item.url,
            kind: item.kind,
            request: item.request,
            thumbnailUrl: item.thumbnailUrl,
          )
          ..attempts = item.attempts
          ..status = item.paused ? TaskStatus.paused : TaskStatus.queued
          ..stage = item.paused ? 'paused' : 'queued',
      );
      added++;
    }
    // A replace that removed items must still be persisted even when the
    // imported list was empty.
    if (added == 0 && !changed) return 0;
    notifyListeners();
    await _persistQueue();
    if (added > 0) kickQueue();
    return added;
  }

  /// Saves pending and running work. Running tasks are restored as queued,
  /// which resumes them after a process kill with their request intact.
  Future<void> _persistQueue() async {
    // Several status changes can land in one tick. Coalesce them into a single
    // atomic write so a fast queue does not thrash the filesystem.
    if (_queuePersistScheduled) return;
    _queuePersistScheduled = true;
    await Future<void>.microtask(() {});
    _queuePersistScheduled = false;
    await QueueStore.save(exportQueue());
  }

  static bool _retryable(String? error) {
    if (error == null || error == 'cancelled') return false;
    if (error == kErrSafNotWritable || error == kErrSaveToDownloads) {
      return false;
    }
    return retryCategoryForError(error) != RetryCategory.stable;
  }

  Future<void> _maybeStopForeground() async {
    final busy = _tasks.any(
      (t) => t.status == TaskStatus.running || t.status == TaskStatus.queued,
    );
    if (!busy) await stopForegroundService();
  }

  @visibleForTesting
  static Future<bool> Function(String configured)? ffmpegProbeOverride;

  @visibleForTesting
  static Duration retryDelayBase = const Duration(seconds: 2);

  @visibleForTesting
  static Future<bool?> Function()? wifiProbeOverride;

  @visibleForTesting
  static Duration wifiRetryDelay = const Duration(seconds: 30);

  @visibleForTesting
  static DateTime Function()? nowOverride;

  @visibleForTesting
  static Duration quietRetryDelay = const Duration(minutes: 1);

  @visibleForTesting
  static Future<bool?> Function(int threshold)? batteryProbeOverride;

  @visibleForTesting
  static Duration batteryRetryDelay = const Duration(minutes: 1);

  @visibleForTesting
  static Future<bool?> Function()? chargingProbeOverride;

  @visibleForTesting
  static Duration chargingRetryDelay = const Duration(minutes: 1);

  @visibleForTesting
  static Future<int?> Function()? freeSpaceOverride;

  @visibleForTesting
  static Duration storageRetryDelay = const Duration(minutes: 1);

  static Future<String> _uniqueFilename(Directory dir, String name) async {
    final sep = dir.path.endsWith(Platform.pathSeparator)
        ? ''
        : Platform.pathSeparator;
    if (!await File('${dir.path}$sep$name').exists()) return name;
    final dot = name.lastIndexOf('.');
    final base = dot >= 0 ? name.substring(0, dot) : name;
    final ext = dot >= 0 ? name.substring(dot) : '';
    for (var i = 1; i < 1000; i++) {
      final candidate = '$base($i)$ext';
      if (!await File('${dir.path}$sep$candidate').exists()) return candidate;
    }
    // Never fall back to an occupied name. A time-based suffix keeps repeated
    // saves working even after hundreds of collisions.
    return '$base(${DateTime.now().microsecondsSinceEpoch})$ext';
  }

  /// Make a raw title safe for a file name, loosely matching yt-dlp's rules:
  /// path-unsafe characters become underscores, control characters go, the
  /// result is trimmed and length-capped.
  static String _sanitizeFilenameComponent(String title) {
    var s = title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'[\x00-\x1f]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // yt-dlp avoids trailing dots and spaces on Windows.
    while (s.endsWith('.') || s.endsWith(' ')) {
      s = s.substring(0, s.length - 1);
    }
    // Byte-aware: a non-Latin title can exceed the filesystem's byte limit
    // long before 120 characters.
    s = capFilenameComponent(s);
    if (s.isEmpty) s = 'video';
    return s;
  }

  /// Base names claimed by tasks that have not finished writing yet. Kept
  /// for the session: a stale reservation only adds a "(1)" suffix, while a
  /// missing one could make two downloads write the same file.
  final Set<String> _reservedNames = {};

  /// Find a base name that no file uses: "Title", "Title(1)", "Title(2)",
  /// "Title(3)" and so on. Any file with a matching prefix counts, whatever
  /// the extension, except partial files: a leftover `.part` belongs to the
  /// download we are resuming, and renaming it would restart from zero.
  /// Names claimed by parallel tasks are reserved in memory as well.
  Future<String> _uniqueOutputTemplate(Directory dir, String base) async {
    final taken = <String>{};
    if (await dir.exists()) {
      const partialSuffixes = ['.part', '.ytdl', '.download', '.temp'];
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : entity.path.split(Platform.pathSeparator).last;
        if (partialSuffixes.any(name.endsWith)) continue;
        taken.add(name);
      }
    }
    return pickUniqueBase(base, taken: taken, reserved: _reservedNames);
  }

  /// Resolves the FFmpeg a download will actually use: the configured path
  /// first, then the app-managed copy, then PATH (the engine owns that order).
  /// [location] is the binary to pass as --ffmpeg-location, empty when there
  /// is none. Tests keep controlling availability through
  /// [ffmpegProbeOverride].
  Future<({bool available, String location})> _resolveFfmpeg(
    String configured,
  ) async {
    final override = ffmpegProbeOverride;
    if (override != null) {
      return (available: await override(configured), location: configured);
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return (available: false, location: '');
    }
    final path = await _engine.ffmpegPath(configured) ?? '';
    return (available: path.isNotEmpty, location: path);
  }

  Future<int?> _fileSize(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      final file = File(path);
      if (await file.exists()) return await file.length();
    } catch (_) {
      // Size is nice to have, not critical.
    }
    return null;
  }
}
