part of 'player_screen.dart';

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
    final borderRadius = BorderRadius.circular(TalosRadius.button);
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
    // Scroll when the content is taller than the screen (landscape phones,
    // 2.0 text scale); the min-height constraint keeps it centered when it
    // still fits.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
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
    feedbackTapAt(context);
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
    feedbackTapAt(context);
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
          // Keep the controls clear of the gesture bar / system inset in
          // landscape instead of drawing the last buttons under it.
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            20 + MediaQuery.viewPaddingOf(context).bottom,
          ),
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
              // Wrap instead of a fixed Row: on narrow phones or large text
              // the A-B group and the action group move to a second line
              // instead of overflowing, without shrinking the 48dp targets.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: TalosSpacing.xs,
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
                        Flexible(
                          child: Text(
                            '${_label(widget.repeatStart!)} - ${_label(widget.repeatEnd!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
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
