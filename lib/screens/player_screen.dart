import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../app_scope.dart';
import '../core/engine/engine.dart' show EmbeddedSubtitleTrack;
import '../core/history_store.dart';
import '../core/motion.dart';
import '../core/resume_store.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';

/// Target of a relative skip. The duration is only used when known: some
/// containers report it late or as zero, and clamping against zero would
/// always seek back to the start.
Duration skipTarget(Duration position, Duration delta, Duration duration) {
  final target = position + delta;
  var clamped = target < Duration.zero ? Duration.zero : target;
  if (duration > Duration.zero && clamped > duration) clamped = duration;
  return clamped;
}

/// Fraction of [duration] covered by the furthest buffered range, for
/// the seek bar's secondary (buffered) track. Zero when nothing is
/// buffered yet or the duration is unknown; clamped to 1 when a file
/// reports buffered ranges past its own duration.
double bufferedFraction(List<DurationRange> buffered, Duration duration) {
  if (duration <= Duration.zero || buffered.isEmpty) return 0;
  var end = Duration.zero;
  for (final range in buffered) {
    if (range.end > end) end = range.end;
  }
  return (end.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
}

/// Next queue position, or null at the end of the queue. No wrap-around:
/// finishing the last item stops instead of looping the library.
int? nextQueueIndex(int index, int length) =>
    index >= 0 && index + 1 < length ? index + 1 : null;

/// Previous queue position, or null at the start of the queue.
int? previousQueueIndex(int index, int length) =>
    index > 0 && length > 0 ? index - 1 : null;

/// Volume after a vertical drag on the right half of the video. Dragging up
/// (negative dy) raises the volume; a 200px drag covers the full range and
/// the result is clamped to the player range.
double volumeForVerticalDrag(double startVolume, double dy) {
  return (startVolume - dy / 200).clamp(0.0, 1.0);
}

/// Whether playback should advance to the next queue item. Kept separate
/// from the A-B repeat check so the repeat loop always wins: a position
/// inside a repeat range jumps back before completion is considered.
bool shouldAutoAdvance({required bool isCompleted, required bool hasNext}) =>
    isCompleted && hasNext;

/// Whether the up-next countdown should be offered for a finished track.
/// Replaces the instant auto-advance: completion first offers a card the
/// user can accept (now), cancel, or let expire into the switch.
bool shouldOfferUpNext({
  required bool isCompleted,
  required bool hasNext,
  required bool alreadyShowing,
  required bool switching,
}) => isCompleted && hasNext && !alreadyShowing && !switching;

/// Whether the current position has passed the end of an A-B repeat range.
bool shouldLoopRepeat({
  required Duration? repeatStart,
  required Duration? repeatEnd,
  required Duration position,
}) =>
    repeatStart != null &&
    repeatEnd != null &&
    repeatEnd > repeatStart &&
    position >= repeatEnd;

/// Whether the closed-caption overlay should be on screen: the user
/// enabled it, the platform reported a caption track, and there is text
/// to show right now.
bool captionVisible({
  required bool enabled,
  required bool available,
  required String text,
}) => enabled && available && text.isNotEmpty;

/// Horizontal-drag scrub target: [dxPixels] of travel across a video of
/// [widthPx] maps linearly onto the whole duration from [start], clamped
/// to the media bounds through [skipTarget].
Duration scrubTarget(
  Duration start,
  double dxPixels,
  double widthPx,
  Duration duration,
) {
  if (widthPx <= 0 || duration <= Duration.zero) return start;
  final delta = Duration(
    milliseconds: ((dxPixels / widthPx) * duration.inMilliseconds).round(),
  );
  return skipTarget(start, delta, duration);
}

/// Whether [fileName] is the sidecar subtitle for [mediaFileName]:
/// same stem, .srt or .vtt extension (case-insensitive).
bool isSubtitleSidecarFor(String fileName, String mediaFileName) {
  final base = mediaFileName.toLowerCase();
  final dot = base.lastIndexOf('.');
  if (dot <= 0) return false;
  final stem = base.substring(0, dot);
  final lower = fileName.toLowerCase();
  return lower == '$stem.srt' || lower == '$stem.vtt';
}

/// One subtitle track the player can show: either a sidecar file next
/// to the media, or a stream embedded inside the media itself. Embedded
/// tracks carry a synthetic [path] in the cache directory once extracted.
class CaptionTrack {
  const CaptionTrack({
    required this.path,
    required this.fileName,
    required this.language,
    required this.isVtt,
    this.embeddedIndex,
  });

  final String path;
  final String fileName;

  /// Language code parsed from a `stem.lang.ext` name (or from the
  /// container for embedded tracks), or '' when unknown.
  final String language;
  final bool isVtt;

  /// Stream index when this track is embedded in the media file.
  final int? embeddedIndex;

  bool get isEmbedded => embeddedIndex != null;

  String get label {
    if (language.isNotEmpty) return language;
    return fileName;
  }
}

/// Parses the sidecars for [mediaFileName] out of a directory listing.
/// [filePaths] may be full paths or bare names; matching uses the base
/// name. Accepts `stem.ext` and `stem.lang.ext` for .srt/.vtt,
/// case-insensitively. Results are sorted with unlabeled tracks first,
/// then by language, then file name, so the common single-file case
/// keeps its historical choice.
List<CaptionTrack> captionTracksFor(
  String mediaFileName,
  Iterable<String> filePaths,
) {
  final base = mediaFileName.toLowerCase();
  final dot = base.lastIndexOf('.');
  if (dot <= 0) return const [];
  final stem = base.substring(0, dot);
  final tracks = <CaptionTrack>[];
  for (final entryPath in filePaths) {
    final name = entryPath.split(RegExp(r'[/\\]')).last;
    final lower = name.toLowerCase();
    final isVtt = lower.endsWith('.vtt');
    final isSrt = lower.endsWith('.srt');
    if (!isVtt && !isSrt) continue;
    final withoutExt = lower.substring(0, lower.length - 4);
    String? language;
    if (withoutExt == stem) {
      language = '';
    } else if (withoutExt.startsWith('$stem.')) {
      final rest = withoutExt.substring(stem.length + 1);
      // One segment only: "Movie.en.srt" qualifies, "Movie.a.b.srt" is
      // some other file that merely shares a prefix.
      if (rest.isNotEmpty && !rest.contains('.')) language = rest;
    }
    if (language == null) continue;
    tracks.add(
      CaptionTrack(
        path: entryPath,
        fileName: name,
        language: language,
        isVtt: isVtt,
      ),
    );
  }
  tracks.sort((a, b) {
    if (a.language.isEmpty != b.language.isEmpty) {
      return a.language.isEmpty ? -1 : 1;
    }
    final byLanguage = a.language.compareTo(b.language);
    if (byLanguage != 0) return byLanguage;
    return a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase());
  });
  return tracks;
}

/// Picks the caption track to load: an exact language match with
/// [preferredLanguage] (case-insensitive) wins, then the first sorted
/// track. Null when there are no tracks.
CaptionTrack? pickCaptionTrack(
  List<CaptionTrack> tracks, {
  required String preferredLanguage,
}) {
  if (tracks.isEmpty) return null;
  final wanted = preferredLanguage.trim().toLowerCase();
  if (wanted.isNotEmpty) {
    for (final track in tracks) {
      if (track.language.toLowerCase() == wanted) return track;
    }
  }
  return tracks.first;
}

/// Sleep timer choices in minutes, offered by the player menu.
const List<int> sleepTimerMinutes = [5, 10, 15, 30, 45, 60];

/// Android media-session channel (lock-screen transport controls).
const MethodChannel _mediaChannel = MethodChannel('id.nekonaru.talos/media');

/// In-app player for finished downloads. Works for both video and audio.
///
/// File paths are played directly. Android content URIs are passed to the
/// platform player as well. When the built-in player cannot open the file,
/// the user can still hand off to the system player with one tap.
///
/// Passing a [queue] enables next/previous transport and automatic advance
/// when a track finishes. The queue is the finished list the user picked
/// the entry from, in display order.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.entry,
    this.queue = const [],
    this.heroTag,
  });

  final HistoryEntry entry;

  /// Hero tag to fly from the calling screen. Must match the source
  /// widget's `historyHeroTag(entry.id, source: ...)` so a same-tag hero
  /// on another visible tab cannot collide. Null derives the default tag.
  final String? heroTag;

  /// Entries forming the playback queue, including [entry]. Empty means
  /// play only [entry].
  final List<HistoryEntry> queue;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final List<HistoryEntry> _queue;
  late int _index;
  VideoPlayerController? _controller;
  Object? _error;
  bool _ready = false;
  bool _switching = false;

  bool _controlsVisible = true;
  bool _fullscreen = false;
  Timer? _hideTimer;
  String? _gestureLabel;
  int? _seekBadgeSeconds;
  Timer? _seekBadgeTimer;
  double _dragStartVolume = 1;
  bool _draggingVolume = false;

  Duration? _repeatStart;
  Duration? _repeatEnd;

  bool _ccEnabled = false;
  bool _ccAvailable = false;
  List<CaptionTrack> _ccTracks = const [];
  CaptionTrack? _ccSelected;
  List<EmbeddedSubtitleTrack> _embeddedTracks = const [];
  final Map<String, String> _ccChoiceByEntry = {};
  DateTime? _lastMediaPush;
  bool? _lastMediaPlaying;
  String _captionText = '';
  bool _scrubbing = false;
  Duration _scrubStart = Duration.zero;
  double _scrubDx = 0;

  HistoryEntry? _upNext;
  Timer? _upNextTimer;
  int _upNextLeft = 5;

  HistoryEntry get _entry => _queue[_index];

  String get _heroTag => widget.heroTag ?? historyHeroTag(_entry.id);

  @override
  void initState() {
    super.initState();
    _queue = widget.queue.isEmpty
        ? [widget.entry]
        : List<HistoryEntry>.of(widget.queue);
    _index = _queue.indexWhere((e) => e.id == widget.entry.id);
    if (_index < 0) {
      _queue.insert(0, widget.entry);
      _index = 0;
    }
    // Android media session: lock-screen transport controls while this
    // screen is open. Other platforms have no such channel and the
    // handler registration is simply never answered.
    if (Platform.isAndroid) {
      _mediaChannel.setMethodCallHandler(_handleMediaAction);
    }
    // Android PiP: while this screen is open, pressing Home shrinks the
    // player instead of backgrounding it. No-op on other platforms.
    unawaited(TalosStorageBridge.setPlayerPip(enabled: true));
    unawaited(_load(_entry));
  }

  Future<void> _load(HistoryEntry entry) async {
    final path = entry.filePath;
    if (path.isEmpty) {
      if (mounted) setState(() => _error = Exception('empty'));
      return;
    }
    VideoPlayerController? controller;
    try {
      if (path.startsWith('content://')) {
        controller = VideoPlayerController.contentUri(Uri.parse(path));
      } else {
        // Closed captions come from same-stem .srt/.vtt sidecars sitting
        // next to the media file (the subtitle sidecars Talos manages).
        // video_player only decodes captions from an explicit caption
        // file, never from the media stream itself, and that file is
        // fixed at controller creation, so switching tracks means
        // recreating the controller (handled in _selectCaptionTrack).
        ClosedCaptionFile? captionFile;
        try {
          final media = File(path);
          final baseName = media.uri.pathSegments.last;
          final entities = media.parent.listSync(followLinks: false);
          final tracks = captionTracksFor(baseName, [
            for (final entity in entities)
              if (entity is File) entity.path,
          ]);
          final remembered = _ccChoiceByEntry[entry.id];
          final settings = TalosScope.read(context).settings.value;
          // Embedded streams are offered next to sidecars. Probing is
          // best-effort and cached in state for the menu; nothing is
          // extracted until the user picks one.
          List<EmbeddedSubtitleTrack> embedded = const [];
          try {
            embedded = await TalosScope.read(context).engine
                .embeddedSubtitleTracks(path);
          } catch (_) {
            embedded = const [];
          }
          final chosen = remembered != null
              ? (tracks.where((t) => t.path == remembered).firstOrNull ??
                    pickCaptionTrack(
                      tracks,
                      preferredLanguage: settings.subtitleLanguage,
                    ))
              : pickCaptionTrack(
                  tracks,
                  preferredLanguage: settings.subtitleLanguage,
                );
          if (mounted) {
            setState(() {
              _ccTracks = tracks;
              _embeddedTracks = embedded;
              _ccSelected = chosen;
            });
          }
          if (chosen != null) {
            final content = await File(chosen.path).readAsString();
            captionFile = chosen.isVtt
                ? WebVTTCaptionFile(content)
                : SubRipCaptionFile(content);
          }
        } catch (_) {
          captionFile = null;
        }
        controller = VideoPlayerController.file(
          File(path),
          closedCaptionFile: captionFile == null
              ? null
              : Future<ClosedCaptionFile>.value(captionFile),
        );
      }
      await controller.initialize();
      // Continue where the last session stopped, unless it was almost over.
      final saved = await ResumeStore.positionFor(entry.id);
      final duration = controller.value.duration;
      if (saved > Duration.zero &&
          (duration <= Duration.zero ||
              saved < duration - const Duration(seconds: 3))) {
        await controller.seekTo(saved);
      }
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onTick);
      setState(() {
        _controller = controller;
        _ready = true;
        _error = null;
      });
      _pushMediaState(force: true);
      final aspect = controller.value.aspectRatio;
      if (aspect > 0) {
        unawaited(
          TalosStorageBridge.setPlayerPip(enabled: true, aspectRatio: aspect),
        );
      }
      _scheduleHide();
    } catch (error) {
      // A controller created before an initialize/play failure must be
      // disposed, otherwise its texture and event listeners leak.
      await controller?.dispose();
      if (mounted) setState(() => _error = error);
    }
  }

  void _persistPosition(HistoryEntry entry, VideoPlayerController controller) {
    if (!controller.value.isInitialized) return;
    final value = controller.value;
    final nearEnd =
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(seconds: 3);
    if (value.position > Duration.zero && !nearEnd) {
      unawaited(ResumeStore.save(entry.id, value.position));
    } else {
      unawaited(ResumeStore.clear(entry.id));
    }
  }

  /// Single owner of completion handling: A-B looping first, then queue
  /// advance, so the two never race for the same tick.
  void _onTick() {
    final controller = _controller;
    if (!mounted || controller == null) return;
    final value = controller.value;
    if (!value.isInitialized) return;
    _pushMediaState();
    // Track captions: remember the current line and whether a caption
    // track exists at all, without rebuilding on every identical tick.
    final captionText = value.caption.text;
    if (captionText != _captionText) {
      setState(() {
        _captionText = captionText;
        if (captionText.isNotEmpty) _ccAvailable = true;
      });
    }
    if (shouldLoopRepeat(
      repeatStart: _repeatStart,
      repeatEnd: _repeatEnd,
      position: value.position,
    )) {
      unawaited(controller.seekTo(_repeatStart!));
      return;
    }
    final next = nextQueueIndex(_index, _queue.length);
    if (shouldOfferUpNext(
      isCompleted: value.isCompleted,
      hasNext: next != null,
      alreadyShowing: _upNext != null,
      switching: _switching,
    )) {
      _offerUpNext(next!);
      return;
    }
    if (value.isPlaying) {
      _scheduleHide();
    } else {
      _hideTimer?.cancel();
      if (!_controlsVisible) setState(() => _controlsVisible = true);
    }
  }

  void _offerUpNext(int index) {
    _upNextTimer?.cancel();
    setState(() {
      _upNext = _queue[index];
      _upNextLeft = 5;
    });
    _upNextTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_upNextLeft <= 1) {
        final target = index;
        _dismissUpNext();
        unawaited(_switchTo(target));
      } else {
        setState(() => _upNextLeft--);
      }
    });
  }

  void _dismissUpNext() {
    _upNextTimer?.cancel();
    _upNextTimer = null;
    if (mounted && _upNext != null) setState(() => _upNext = null);
  }

  Future<void> _switchTo(int index) async {
    if (_switching || index < 0 || index >= _queue.length) return;
    _switching = true;
    final old = _controller;
    final oldEntry = _entry;
    if (old != null) {
      old.removeListener(_onTick);
      _persistPosition(oldEntry, old);
      await old.dispose();
    }
    if (!mounted) return;
    _hideTimer?.cancel();
    _upNextTimer?.cancel();
    _upNextTimer = null;
    _seekBadgeTimer?.cancel();
    _seekBadgeTimer = null;
    setState(() {
      _index = index;
      _seekBadgeSeconds = null;
      _controller = null;
      _ready = false;
      _error = null;
      _repeatStart = null;
      _repeatEnd = null;
      _captionText = '';
      _ccAvailable = false;
      _ccTracks = const [];
      _embeddedTracks = const [];
      _ccSelected = null;
      _upNext = null;
      _controlsVisible = true;
      _gestureLabel = null;
    });
    await _load(_entry);
    _switching = false;
  }

  void _next() {
    feedbackTapAt(context);
    final next = nextQueueIndex(_index, _queue.length);
    if (next != null) unawaited(_switchTo(next));
  }

  void _previous() {
    feedbackTapAt(context);
    final controller = _controller;
    // Well into a track, Previous restarts it (common player behavior).
    // Without a controller (a failed item on the error screen) there is
    // no position to restart from, so Previous just moves in the queue.
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.position > const Duration(seconds: 3)) {
      unawaited(controller.seekTo(Duration.zero));
      return;
    }
    final prev = previousQueueIndex(_index, _queue.length);
    if (prev != null) {
      unawaited(_switchTo(prev));
    } else if (controller != null) {
      unawaited(controller.seekTo(Duration.zero));
    }
  }

  /// Fullscreen: landscape lock plus immersive bars on mobile. Desktop
  /// ignores orientation locks, so this degrades to immersive-only there
  /// and can never break playback.
  Future<void> _toggleFullscreen() async {
    final entering = !_fullscreen;
    setState(() => _fullscreen = entering);
    try {
      if (entering) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.leanBack);
        await SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: SystemUiOverlay.values,
        );
      }
    } catch (_) {
      // Best effort: a platform without these calls keeps playing.
    }
  }

  /// Pushes playback state to the Android media session, throttled to
  /// play/pause transitions plus one update every 5 seconds (position
  /// ticks arrive far more often than a notification redraw is worth).
  void _pushMediaState({bool force = false}) {
    if (!Platform.isAndroid) return;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final playing = controller.value.isPlaying;
    final now = DateTime.now();
    final last = _lastMediaPush;
    if (!force &&
        _lastMediaPlaying == playing &&
        last != null &&
        now.difference(last).inSeconds < 5) {
      return;
    }
    _lastMediaPush = now;
    _lastMediaPlaying = playing;
    unawaited(
      TalosStorageBridge.setMediaState(
        title: _entry.title,
        playing: playing,
        positionMs: controller.value.position.inMilliseconds,
        durationMs: controller.value.duration.inMilliseconds,
      ),
    );
  }

  /// Transport actions arriving from the lock screen / media
  /// notification / headset buttons.
  Future<dynamic> _handleMediaAction(MethodCall call) async {
    if (call.method != 'mediaAction' || !mounted) return null;
    final args = call.arguments is Map
        ? Map<String, dynamic>.from(call.arguments as Map)
        : <String, dynamic>{};
    final controller = _controller;
    switch (args['action']) {
      case 'play':
        if (controller != null && !controller.value.isPlaying) {
          _togglePlay();
        }
      case 'pause':
        if (controller != null && controller.value.isPlaying) {
          _togglePlay();
        }
      case 'next':
        _next();
      case 'previous':
        _previous();
      case 'seekTo':
        final pos = args['positionMs'];
        if (controller != null && pos is int) {
          unawaited(controller.seekTo(Duration(milliseconds: pos)));
        }
    }
    return null;
  }

  void _togglePlay() {
    feedbackTapAt(context);
    final controller = _controller;
    if (controller == null) return;
    final value = controller.value;
    if (value.isPlaying) {
      controller.pause();
      return;
    }
    final atEnd =
        value.duration > Duration.zero && value.position >= value.duration;
    if (atEnd) controller.seekTo(Duration.zero);
    controller.play();
  }

  void _seekBy(Duration delta) {
    feedbackTapAt(context);
    final controller = _controller;
    if (controller == null) return;
    final value = controller.value;
    controller.seekTo(skipTarget(value.position, delta, value.duration));
  }

  /// Starts (or keeps) the countdown that hides the controls while playing.
  void _scheduleHide() {
    if (_hideTimer?.isActive ?? false) return;
    _hideTimer = Timer(const Duration(seconds: 3), () {
      final controller = _controller;
      if (!mounted || controller == null) return;
      if (!controller.value.isPlaying) return;
      setState(() => _controlsVisible = false);
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.leanBack)
            .catchError((Object _) {}),
      );
    });
  }

  void _showControls() {
    _hideTimer?.cancel();
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
      unawaited(
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: SystemUiOverlay.values,
        ).catchError((Object _) {}),
      );
    }
    _scheduleHide();
  }

  void _onStageTap() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      _scheduleHide();
    } else {
      _showControls();
    }
  }

  /// Shows the short skip badge for a double-tap seek. Restarted on every
  /// tap so rapid taps keep it visible instead of cutting it short.
  void _flashSeekBadge(int seconds) {
    _seekBadgeTimer?.cancel();
    setState(() => _seekBadgeSeconds = seconds);
    _seekBadgeTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _seekBadgeSeconds = null);
    });
  }

  void _onDoubleTap(Offset position, double width) {
    _showControls();
    if (width <= 0) {
      _togglePlay();
      return;
    }
    final third = width / 3;
    if (position.dx < third) {
      _flashSeekBadge(-10);
      _seekBy(const Duration(seconds: -10));
    } else if (position.dx > width - third) {
      _flashSeekBadge(10);
      _seekBy(const Duration(seconds: 10));
    } else {
      _togglePlay();
    }
  }

  void _onVolumeDragStart(Offset position, double width) {
    final controller = _controller;
    if (controller == null || width <= 0) return;
    // Only the right half drives volume; the left half is left alone so a
    // stray vertical swipe cannot silently mute playback.
    if (position.dx < width / 2) return;
    _draggingVolume = true;
    _dragStartVolume = controller.value.volume;
  }

  void _onVolumeDragUpdate(DragUpdateDetails details) {
    final controller = _controller;
    if (controller == null || !_draggingVolume) return;
    final volume = volumeForVerticalDrag(_dragStartVolume, details.delta.dy);
    controller.setVolume(volume);
    final l = AppLocalizations.of(context);
    final percent = (volume * 100).round();
    setState(() {
      _gestureLabel = l == null ? '$percent%' : '${l.volume} $percent%';
    });
  }

  static String _scrubLabel(Duration position) {
    final total = position.inSeconds;
    final mm = (total ~/ 60).toString().padLeft(2, '0');
    final ss = (total % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  void _onScrubStart() {
    final controller = _controller;
    if (controller == null) return;
    _scrubbing = true;
    _scrubStart = controller.value.position;
    _scrubDx = 0;
  }

  void _onScrubUpdate(DragUpdateDetails details, double widthPx) {
    final controller = _controller;
    if (controller == null || !_scrubbing) return;
    _scrubDx += details.delta.dx;
    final target = scrubTarget(
      _scrubStart,
      _scrubDx,
      widthPx,
      controller.value.duration,
    );
    setState(() => _gestureLabel = _scrubLabel(target));
  }

  void _onScrubEnd(double widthPx) {
    final controller = _controller;
    _scrubbing = false;
    if (controller == null) return;
    final target = scrubTarget(
      _scrubStart,
      _scrubDx,
      widthPx,
      controller.value.duration,
    );
    unawaited(controller.seekTo(target));
    if (mounted) setState(() => _gestureLabel = null);
  }

  void _onScrubCancel() {
    _scrubbing = false;
    if (mounted) setState(() => _gestureLabel = null);
  }

  void _onVolumeDragEnd() {
    _draggingVolume = false;
    if (mounted) setState(() => _gestureLabel = null);
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      _mediaChannel.setMethodCallHandler(null);
      unawaited(TalosStorageBridge.hideMediaSession());
    }
    if (_fullscreen) {
      unawaited(
        SystemChrome.setPreferredOrientations(DeviceOrientation.values),
      );
    }
    unawaited(TalosStorageBridge.setPlayerPip(enabled: false));
    _upNextTimer?.cancel();
    _hideTimer?.cancel();
    _seekBadgeTimer?.cancel();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onTick);
      _persistPosition(_entry, controller);
      controller.dispose();
    }
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      ).catchError((Object _) {}),
    );
    super.dispose();
  }

  Future<void> _openExternally() async {
    final path = _entry.filePath;
    if (Platform.isAndroid && path.startsWith('content://')) {
      await TalosStorageBridge.openUri(path);
      return;
    }
    // open_file handles both mobile and desktop local paths.
    try {
      final result = await OpenFile.open(path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
      );
    }
  }

  void _showQueueSheet() {
    final l = AppLocalizations.of(context)!;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: Text(
                  l.playQueue,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < _queue.length; i++)
                      ListTile(
                        leading: Icon(
                          i == _index
                              ? Icons.play_arrow_rounded
                              : (_queue[i].kind == HistoryKind.audio
                                    ? Icons.music_note_outlined
                                    : Icons.movie_outlined),
                        ),
                        title: Text(
                          _queue[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: i == _index ? Text(l.nowPlaying) : null,
                        selected: i == _index,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          if (i != _index) unawaited(_switchTo(i));
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Switches the active caption track for this entry. Because the
  /// caption file is bound at controller creation, the controller is
  /// disposed and the entry reloaded at the same position.
  Future<void> _selectCaptionTrack(CaptionTrack track) async {
    if (identical(_ccSelected, track) || _switching) return;
    _ccChoiceByEntry[_entry.id] = track.path;
    var effective = track;
    if (track.isEmbedded) {
      final extracted = await _extractEmbeddedTrack(track);
      if (extracted == null) return;
      effective = extracted;
    }
    setState(() => _ccSelected = effective);
    final controller = _controller;
    if (controller == null) return;
    controller.removeListener(_onTick);
    _persistPosition(_entry, controller);
    await controller.dispose();
    if (!mounted) return;
    setState(() {
      _controller = null;
      _ready = false;
      _error = null;
      _captionText = '';
      _ccAvailable = false;
    });
    // _load seeds the changed position through the resume store, which
    // _persistPosition just wrote, so playback continues in place.
    unawaited(_load(_entry));
  }

  /// Extracts an embedded subtitle stream to a cache sidecar named
  /// after its entry and stream index, then returns it as a track.
  /// Returns null (and leaves the current track untouched) on failure.
  Future<CaptionTrack?> _extractEmbeddedTrack(CaptionTrack track) async {
    final index = track.embeddedIndex;
    final entry = _entry;
    if (index == null || entry.filePath.startsWith('content://')) {
      return null;
    }
    try {
      final engine = TalosScope.read(context).engine;
      final cache = await getTemporaryDirectory();
      final dir = Directory(
        '${cache.path}${Platform.pathSeparator}talos-captions',
      );
      await dir.create(recursive: true);
      final stem = entry.filePath
          .split(RegExp(r'[/\\]'))
          .last
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final outputPath = '${dir.path}${Platform.pathSeparator}$stem.$index.srt';
      final ok = await engine.extractEmbeddedSubtitle(
        mediaPath: entry.filePath,
        streamIndex: index,
        outputPath: outputPath,
      );
      if (!ok) return null;
      return CaptionTrack(
        path: outputPath,
        fileName: outputPath.split(RegExp(r'[/\\]')).last,
        language: track.language,
        isVtt: false,
        embeddedIndex: index,
      );
    } catch (_) {
      return null;
    }
  }

  void _setRepeatStart() {
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _repeatStart = controller.value.position;
      // A start at or after the old end would make the range invalid.
      if (_repeatEnd != null && _repeatEnd! <= _repeatStart!) {
        _repeatEnd = null;
      }
    });
  }

  void _setRepeatEnd() {
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _repeatEnd = controller.value.position;
      if (_repeatStart != null && _repeatEnd! <= _repeatStart!) {
        _repeatStart = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = _entry;

    Widget body;
    if (_error != null) {
      // A broken item must not wedge the whole queue: offer queue moves
      // right on the error screen.
      final next = nextQueueIndex(_index, _queue.length);
      final prev = previousQueueIndex(_index, _queue.length);
      body = _PlayerError(
        onOpenExternally: _openExternally,
        onPrevious: prev != null ? _previous : null,
        onNext: next != null ? _next : null,
      );
    } else if (!_ready) {
      // Hero destination while the file opens: the incoming thumbnail
      // lands here, then the same tag moves to the video or artwork.
      body = Hero(
        tag: _heroTag,
        child: Container(
          color: Colors.black,
          constraints: const BoxConstraints.expand(),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    } else {
      final controller = _controller!;
      final isAudio = entry.kind == HistoryKind.audio;
      final next = nextQueueIndex(_index, _queue.length);
      final prev = previousQueueIndex(_index, _queue.length);
      body = Container(
        color: Colors.black,
        constraints: const BoxConstraints.expand(),
        child: Column(
          children: [
            Expanded(
              child: isAudio
                  ? _AudioView(
                      entry: entry,
                      controller: controller,
                      heroTag: _heroTag,
                      onTap: _onStageTap,
                      onDoubleTap: _togglePlay,
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _onStageTap,
                        onDoubleTapDown: (details) => _onDoubleTap(
                          details.localPosition,
                          constraints.maxWidth,
                        ),
                        onVerticalDragStart: (details) => _onVolumeDragStart(
                          details.localPosition,
                          constraints.maxWidth,
                        ),
                        onVerticalDragUpdate: _onVolumeDragUpdate,
                        onVerticalDragEnd: (_) => _onVolumeDragEnd(),
                        onVerticalDragCancel: _onVolumeDragEnd,
                        onHorizontalDragStart: (_) => _onScrubStart(),
                        onHorizontalDragUpdate: (details) =>
                            _onScrubUpdate(details, constraints.maxWidth),
                        onHorizontalDragEnd: (_) =>
                            _onScrubEnd(constraints.maxWidth),
                        onHorizontalDragCancel: _onScrubCancel,
                        child: Stack(
                          children: [
                            Center(
                              child: Hero(
                                tag: _heroTag,
                                child: AspectRatio(
                                  aspectRatio: controller.value.aspectRatio == 0
                                      ? 16 / 9
                                      : controller.value.aspectRatio,
                                  child: VideoPlayer(controller),
                                ),
                              ),
                            ),
                            if (captionVisible(
                              enabled: _ccEnabled,
                              available: _ccAvailable,
                              text: _captionText,
                            ))
                              Positioned(
                                bottom: 16,
                                left: 16,
                                right: 16,
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.6,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _captionText,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (_gestureLabel != null)
                              Positioned(
                                top: 16,
                                right: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _gestureLabel!,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                            // Double-tap seek feedback: the skip is visible,
                            // not just felt. Keyed by direction so a tap the
                            // other way swaps instead of restarting.
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Center(
                                  child: AnimatedSwitcher(
                                    duration: motionDuration(
                                      context,
                                      const Duration(milliseconds: 150),
                                    ),
                                    switchInCurve: TalosMotion.emphasizedCurve,
                                    switchOutCurve: TalosMotion.exitCurve,
                                    transitionBuilder: (child, animation) =>
                                        FadeTransition(
                                          opacity: animation,
                                          child: ScaleTransition(
                                            scale: Tween<double>(
                                              begin: 0.8,
                                              end: 1,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        ),
                                    child: _seekBadgeSeconds == null
                                        ? const SizedBox.shrink()
                                        : Container(
                                            key: ValueKey(_seekBadgeSeconds),
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.6,
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              _seekBadgeSeconds! > 0
                                                  ? Icons.forward_10_rounded
                                                  : Icons.replay_10_rounded,
                                              color: Colors.white,
                                              size: 32,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            AnimatedSwitcher(
              // The countdown card slides up with the controls instead of
              // popping in; keyed by entry so a new up-next replaces it.
              duration: motionDuration(
                context,
                const Duration(milliseconds: 200),
              ),
              switchInCurve: TalosMotion.emphasizedCurve,
              switchOutCurve: TalosMotion.exitCurve,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: _upNext == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(_upNext!.id),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Material(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                          leading: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                          ),
                          title: Text(
                            AppLocalizations.of(context)!.upNext,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          subtitle: Text(
                            '${_upNext!.title} · ${_upNextLeft}s',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: AppLocalizations.of(context)!.close,
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white70,
                                ),
                                onPressed: _dismissUpNext,
                              ),
                              IconButton(
                                tooltip:
                                    AppLocalizations.of(context)!.nextTrack,
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: _next,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            AnimatedSlide(
              // A short rise accompanies the fade, so the controls feel
              // attached to the bottom edge instead of appearing in place.
              offset: _controlsVisible ? Offset.zero : const Offset(0, 0.05),
              // Honors reduced motion like every other transition in the app.
              duration: motionDuration(
                context,
                const Duration(milliseconds: 150),
              ),
              curve: TalosMotion.emphasizedCurve,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1 : 0,
                duration: motionDuration(
                  context,
                  const Duration(milliseconds: 150),
                ),
                curve: TalosMotion.emphasizedCurve,
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: _PlayerControls(
                    controller: controller,
                    title: entry.title,
                    hasNext: next != null,
                    hasPrevious: prev != null || _queue.length > 1,
                    onNext: next != null ? _next : null,
                    onPrevious: _previous,
                    repeatStart: _repeatStart,
                    repeatEnd: _repeatEnd,
                    onSetRepeatStart: _setRepeatStart,
                    onSetRepeatEnd: _setRepeatEnd,
                    onClearRepeat: () => setState(() {
                      _repeatStart = null;
                      _repeatEnd = null;
                    }),
                    isFullscreen: _fullscreen,
                    onToggleFullscreen: () => unawaited(_toggleFullscreen()),
                    ccAvailable: _ccAvailable,
                    ccEnabled: _ccEnabled,
                    onToggleCc: () => setState(() => _ccEnabled = !_ccEnabled),
                    ccTracks: _ccTracks,
                    ccSelected: _ccSelected,
                    onSelectCcTrack: (track) =>
                        unawaited(_selectCaptionTrack(track)),
                    embeddedTracks: _embeddedTracks,
                    entryId: entry.id,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _error == null
          ? Colors.black
          : theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: _error == null ? Colors.black : null,
        foregroundColor: _error == null ? Colors.white : null,
        title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_ready && Platform.isAndroid)
            IconButton(
              tooltip: AppLocalizations.of(context)!.enterPip,
              icon: const Icon(Icons.picture_in_picture_alt),
              onPressed: () => unawaited(TalosStorageBridge.enterPlayerPip()),
            ),
          if (_queue.length > 1)
            IconButton(
              tooltip: AppLocalizations.of(context)!.playQueue,
              icon: const Icon(Icons.queue_music),
              onPressed: _showQueueSheet,
            ),
          // Escape hatch for files the built-in player cannot seek in.
          if (_ready)
            IconButton(
              tooltip: AppLocalizations.of(context)!.openWithSystemPlayer,
              icon: const Icon(Icons.open_in_new),
              onPressed: _openExternally,
            ),
        ],
      ),
      body: body,
    );
  }
}

class _AudioView extends StatelessWidget {
  const _AudioView({
    required this.entry,
    required this.controller,
    required this.heroTag,
    required this.onTap,
    required this.onDoubleTap,
  });

  final HistoryEntry entry;
  final VideoPlayerController controller;
  final String heroTag;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Scroll instead of overflowing when the controls leave little height,
    // for example a phone in landscape.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Hero(
                tag: heroTag,
                child: _Artwork(
                  url: entry.thumbnailUrl,
                  icon: Icons.music_note,
                  size: 180,
                  iconColor: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                entry.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (entry.uploader != null && entry.uploader!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  entry.uploader!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded square artwork with network image or a music note fallback.
class _Artwork extends StatelessWidget {
  const _Artwork({
    required this.url,
    required this.icon,
    required this.size,
    this.iconColor,
  });

  final String? url;
  final IconData icon;
  final double size;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(18);
    final fallback = Container(
      padding: EdgeInsets.all(size * 0.2),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: borderRadius,
      ),
      child: Icon(icon, size: size * 0.55, color: iconColor ?? Colors.white70),
    );
    if (url == null || url!.isEmpty) return fallback;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.network(
        url!,
        width: size,
        height: size,
        cacheWidth: (size * dpr).round(),
        cacheHeight: (size * dpr).round(),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _PlayerError extends StatelessWidget {
  const _PlayerError({
    required this.onOpenExternally,
    this.onPrevious,
    this.onNext,
  });

  final VoidCallback onOpenExternally;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l.playerNotSupported,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onOpenExternally,
              icon: const Icon(Icons.open_in_new),
              label: Text(l.openWithSystemPlayer),
            ),
            if (onPrevious != null || onNext != null) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l.previousTrack,
                    icon: const Icon(Icons.skip_previous_rounded, size: 28),
                    onPressed: onPrevious,
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    tooltip: l.nextTrack,
                    icon: const Icon(Icons.skip_next_rounded, size: 28),
                    onPressed: onNext,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlayerControls extends StatefulWidget {
  const _PlayerControls({
    required this.controller,
    required this.title,
    required this.hasNext,
    required this.hasPrevious,
    required this.onNext,
    required this.onPrevious,
    required this.repeatStart,
    required this.repeatEnd,
    required this.onSetRepeatStart,
    required this.onSetRepeatEnd,
    required this.onClearRepeat,
    required this.isFullscreen,
    required this.onToggleFullscreen,
    required this.ccAvailable,
    required this.ccEnabled,
    required this.onToggleCc,
    required this.ccTracks,
    required this.ccSelected,
    required this.onSelectCcTrack,
    required this.embeddedTracks,
    required this.entryId,
  });

  final VideoPlayerController controller;
  final String title;
  final bool hasNext;
  final bool hasPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPrevious;
  final Duration? repeatStart;
  final Duration? repeatEnd;
  final VoidCallback onSetRepeatStart;
  final VoidCallback onSetRepeatEnd;
  final VoidCallback onClearRepeat;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;
  final bool ccAvailable;
  final bool ccEnabled;
  final VoidCallback onToggleCc;
  final List<CaptionTrack> ccTracks;
  final CaptionTrack? ccSelected;
  final void Function(CaptionTrack track) onSelectCcTrack;
  final List<EmbeddedSubtitleTrack> embeddedTracks;
  final String entryId;

  @override
  State<_PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<_PlayerControls> {
  late VideoPlayerController _controller = widget.controller;
  bool _wasPlaying = false;
  bool _dragging = false;
  double _dragValue = 0;
  Timer? _sleepTimer;
  int? _sleepMinutes;
  double _speed = 1;

  @override
  void initState() {
    super.initState();
    // The controller emits position changes while playing, which is the only
    // time the labels need to move. A periodic timer would double rebuilds.
    _controller.addListener(_tick);
  }

  @override
  void didUpdateWidget(covariant _PlayerControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_tick);
      _controller = widget.controller;
      _controller.addListener(_tick);
      // A track change cancels the sleep timer: the user picked the next
      // track deliberately, so pausing mid-way through it would surprise.
      _sleepTimer?.cancel();
      _sleepMinutes = null;
      // Playback speed is a viewing preference, not a per-track setting:
      // reapply it to the new controller.
      if (_speed != 1) {
        unawaited(_controller.setPlaybackSpeed(_speed));
      }
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _controller.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _toggle() {
    final value = _controller.value;
    if (value.isPlaying) {
      _controller.pause();
      return;
    }
    // Play at the end would do nothing: rewind to the start first.
    final atEnd =
        value.duration > Duration.zero && value.position >= value.duration;
    if (atEnd) _controller.seekTo(Duration.zero);
    _controller.play();
  }

  void _skip(Duration delta) {
    final value = _controller.value;
    _controller.seekTo(skipTarget(value.position, delta, value.duration));
  }

  void _setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    setState(() => _sleepMinutes = minutes);
    if (minutes == null) return;
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      if (!mounted) return;
      _controller.pause();
      setState(() => _sleepMinutes = null);
    });
  }

  static String _label(Duration d) {
    final total = d.inSeconds;
    final hh = total ~/ 3600;
    final mm = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
    final ss = (total % 60).toString().padLeft(2, '0');
    return hh > 0 ? '$hh:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final value = _controller.value;
    final total = value.duration.inMilliseconds;
    final position = value.position.inMilliseconds;
    final fraction = total > 0 ? (position / total).clamp(0.0, 1.0) : 0.0;
    final seeking = _dragging ? _dragValue : fraction;
    // Without a duration the slider cannot map a position, so it is disabled
    // instead of snapping back and looking broken.
    final seekable = total > 0;
    final repeatActive = widget.repeatStart != null && widget.repeatEnd != null;

    // Keyboard control for desktop: space plays or pauses, arrows seek,
    // N and P move through the playback queue.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): _toggle,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _skip(const Duration(seconds: -10)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _skip(const Duration(seconds: 10)),
        const SingleActivator(LogicalKeyboardKey.keyN): () =>
            widget.onNext?.call(),
        const SingleActivator(LogicalKeyboardKey.keyP): widget.onPrevious,
      },
      child: Focus(
        autofocus: true,
        child: Container(
          color: Colors.black,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                  overlayShape: SliderComponentShape.noOverlay,
                  activeTrackColor: Colors.white,
                  inactiveTrackColor: Colors.white24,
                  secondaryActiveTrackColor: Colors.white.withValues(
                    alpha: 0.38,
                  ),
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  value: seeking,
                  // Buffered portion ahead of the playhead, lighter than
                  // the played track. Local files usually report the
                  // whole file buffered, which renders as a full lighter
                  // track behind the play indicator - that is correct.
                  secondaryTrackValue: bufferedFraction(
                    value.buffered,
                    value.duration,
                  ),
                  // Announce a real time instead of a percentage.
                  semanticFormatterCallback: (v) => total > 0
                      ? '${_label(Duration(milliseconds: (v * total).round()))} / ${_label(value.duration)}'
                      : _label(value.position),
                  onChangeStart: !seekable
                      ? null
                      : (v) {
                          _wasPlaying = value.isPlaying;
                          if (value.isPlaying) _controller.pause();
                          _dragging = true;
                        },
                  onChanged: !seekable
                      ? null
                      : (v) {
                          _dragValue = v;
                          setState(() {});
                        },
                  onChangeEnd: !seekable
                      ? null
                      : (v) {
                          _controller.seekTo(
                            Duration(milliseconds: (v * total).round()),
                          );
                          if (_wasPlaying) _controller.play();
                          _dragging = false;
                        },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _label(
                      _dragging
                          ? Duration(milliseconds: (_dragValue * total).round())
                          : value.position,
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _label(value.duration),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: l.previousTrack,
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    // Previous always works: mid-track it restarts the
                    // current item, at the start it seeks to zero.
                    onPressed: widget.hasPrevious ? widget.onPrevious : null,
                  ),
                  IconButton(
                    tooltip: l.skipBack,
                    icon: const Icon(
                      Icons.replay_10_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    onPressed: () => _skip(const Duration(seconds: -10)),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    tooltip: value.isPlaying ? l.pause : l.play,
                    onPressed: _toggle,
                    child: Icon(
                      value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: l.skipForward,
                    icon: const Icon(
                      Icons.forward_30_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    onPressed: () => _skip(const Duration(seconds: 30)),
                  ),
                  IconButton(
                    tooltip: l.nextTrack,
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: widget.onNext,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // A-B repeat: set the range, see it, clear it. The screen
                  // owns the range so looping beats auto-advance.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: l.setRepeatA,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: widget.repeatStart != null
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white,
                            minimumSize: const Size(40, 36),
                          ),
                          onPressed: widget.onSetRepeatStart,
                          child: const Text('A'),
                        ),
                      ),
                      Tooltip(
                        message: l.setRepeatB,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: widget.repeatEnd != null
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white,
                            minimumSize: const Size(40, 36),
                          ),
                          onPressed: widget.onSetRepeatEnd,
                          child: const Text('B'),
                        ),
                      ),
                      if (repeatActive) ...[
                        Text(
                          '${_label(widget.repeatStart!)} - ${_label(widget.repeatEnd!)}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                        IconButton(
                          tooltip: l.clearRepeat,
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white70,
                            size: 18,
                          ),
                          onPressed: widget.onClearRepeat,
                        ),
                      ],
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.ccTracks.length > 1 ||
                          widget.embeddedTracks.isNotEmpty)
                        PopupMenuButton<String>(
                          tooltip: l.ccTrack,
                          icon: Icon(
                            widget.ccEnabled
                                ? Icons.closed_caption
                                : Icons.closed_caption_outlined,
                            color: widget.ccEnabled
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white,
                          ),
                          onSelected: (value) {
                            if (value.startsWith('embedded:')) {
                              final index = int.tryParse(
                                value.substring('embedded:'.length),
                              );
                              final embedded = widget.embeddedTracks
                                  .cast<EmbeddedSubtitleTrack?>()
                                  .firstWhere(
                                    (t) => t?.index == index,
                                    orElse: () => null,
                                  );
                              if (embedded != null) {
                                widget.onSelectCcTrack(
                                  CaptionTrack(
                                    path: 'embedded:$index',
                                    fileName: embedded.codecName.isNotEmpty
                                        ? embedded.codecName
                                        : (embedded.language.isNotEmpty
                                              ? embedded.language
                                              : '#${embedded.index}'),
                                    language: embedded.language,
                                    isVtt: false,
                                    embeddedIndex: embedded.index,
                                  ),
                                );
                              }
                              return;
                            }
                            final track = widget.ccTracks
                                .cast<CaptionTrack?>()
                                .firstWhere(
                                  (t) => t?.path == value,
                                  orElse: () => null,
                                );
                            if (track != null) widget.onSelectCcTrack(track);
                          },
                          itemBuilder: (context) => [
                            for (final track in widget.ccTracks)
                              PopupMenuItem(
                                value: track.path,
                                child: Row(
                                  children: [
                                    if (identical(widget.ccSelected, track))
                                      const Icon(Icons.check, size: 18)
                                    else
                                      const SizedBox(width: 26),
                                    Expanded(
                                      child: Text(
                                        track.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (widget.embeddedTracks.isNotEmpty) ...[
                              const PopupMenuDivider(),
                              for (final embedded in widget.embeddedTracks)
                                PopupMenuItem(
                                  value: 'embedded:${embedded.index}',
                                  child: Row(
                                    children: [
                                      if (widget.ccSelected?.embeddedIndex ==
                                          embedded.index)
                                        const Icon(Icons.check, size: 18)
                                      else
                                        const SizedBox(width: 26),
                                      const Icon(
                                        Icons.movie_outlined,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          embedded.codecName.isNotEmpty
                                              ? embedded.codecName
                                              : (embedded.language.isNotEmpty
                                                    ? embedded.language
                                                    : '#${embedded.index}'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ],
                        )
                      else if (widget.ccAvailable)
                        IconButton(
                          tooltip: l.ccToggle,
                          icon: Icon(
                            widget.ccEnabled
                                ? Icons.closed_caption
                                : Icons.closed_caption_outlined,
                            color: widget.ccEnabled
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white,
                          ),
                          onPressed: widget.onToggleCc,
                        ),
                      IconButton(
                        tooltip: l.fullscreen,
                        icon: Icon(
                          widget.isFullscreen
                              ? Icons.fullscreen_exit
                              : Icons.fullscreen,
                          color: Colors.white,
                        ),
                        onPressed: widget.onToggleFullscreen,
                      ),
                      PopupMenuButton<int?>(
                        tooltip: l.sleepTimer,
                        icon: Icon(
                          Icons.bedtime_outlined,
                          color: _sleepMinutes == null
                              ? Colors.white
                              : Theme.of(context).colorScheme.primary,
                        ),
                        onSelected: _setSleepTimer,
                        itemBuilder: (context) => [
                          PopupMenuItem<int?>(
                            value: null,
                            child: Row(
                              children: [
                                if (_sleepMinutes == null)
                                  const Icon(Icons.check, size: 18),
                                const SizedBox(width: 8),
                                Text(l.sleepOff),
                              ],
                            ),
                          ),
                          for (final minutes in sleepTimerMinutes)
                            PopupMenuItem<int?>(
                              value: minutes,
                              child: Row(
                                children: [
                                  if (_sleepMinutes == minutes)
                                    const Icon(Icons.check, size: 18)
                                  else
                                    const SizedBox(width: 26),
                                  Text(l.sleepMinutes(minutes)),
                                ],
                              ),
                            ),
                        ],
                      ),
                      PopupMenuButton<double>(
                        tooltip: l.playbackSpeed,
                        icon: const Icon(Icons.speed, color: Colors.white),
                        onSelected: (speed) {
                          _speed = speed;
                          _controller.setPlaybackSpeed(speed);
                        },
                        itemBuilder: (context) => [
                          for (final speed in const [
                            0.5,
                            0.75,
                            1.0,
                            1.25,
                            1.5,
                            2.0,
                          ])
                            PopupMenuItem(
                              value: speed,
                              child: Row(
                                children: [
                                  if (_speed == speed)
                                    const Icon(Icons.check, size: 18)
                                  else
                                    const SizedBox(width: 26),
                                  Text('${speed}x'),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
