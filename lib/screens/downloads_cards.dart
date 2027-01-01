part of 'downloads_screen.dart';

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.compact,
    required this.dragIndex,
    required this.onCancel,
    required this.onRetry,
    required this.onRemove,
    required this.onShowLog,
    required this.onCopyUrl,
    required this.onPause,
    required this.onResume,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRunNext,
    required this.onTap,
  });

  final DownloadTask task;
  final bool compact;
  final int? dragIndex;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  final VoidCallback onShowLog;
  final VoidCallback onCopyUrl;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRunNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final running = task.status == TaskStatus.running;
    final queued = task.status == TaskStatus.queued;
    final paused = task.status == TaskStatus.paused;
    final failed = task.status == TaskStatus.failed;
    final cancelled = task.status == TaskStatus.cancelled;
    final waiting = queued || paused;

    final statusLabel = running
        ? l.running
        : queued
        ? l.queued
        : paused
        ? l.paused
        : failed
        ? l.failed
        : cancelled
        ? l.cancelled
        : l.completed;
    final statusColor = running
        ? theme.colorScheme.primary
        : waiting
        ? TalosStatusColors.waitingFor(theme.brightness)
        : failed
        ? TalosStatusColors.errorFor(theme.brightness)
        : cancelled
        ? TalosStatusColors.waitingFor(theme.brightness)
        : TalosStatusColors.successFor(theme.brightness);
    final statusIcon = running
        ? Icons.downloading_rounded
        : queued
        ? Icons.schedule_outlined
        : paused
        ? Icons.pause_circle_outline
        : failed
        ? Icons.error_outline
        : cancelled
        ? Icons.block_outlined
        : Icons.check_circle_outline;

    final pct = (task.progress * 100).clamp(0, 100);
    final details = <String>[
      if (task.playlistCount != null && task.playlistIndex != null)
        '${task.playlistIndex}/${task.playlistCount}',
      if (task.speedBytesPerSecond != null && running)
        formatSpeed(task.speedBytesPerSecond),
      if (task.etaSeconds != null && running)
        '${l.eta} ${formatEta(task.etaSeconds)}',
      if (task.totalBytes != null) formatBytes(task.totalBytes),
    ].where((s) => s.isNotEmpty).join('  ·  ');

    return Card(
      // Separate stacked task cards like the Finished list and grids do;
      // the global card margin is zero, so the rhythm is set per list.
      margin: const EdgeInsets.only(bottom: TalosSpacing.md),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 10 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    task.kind == HistoryKind.audio
                        ? Icons.music_note
                        : Icons.movie_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Flexible(
                    flex: 2,
                    child: StatusPill(
                      label: statusLabel,
                      color: statusColor,
                      icon: statusIcon,
                    ),
                  ),
                  if (running || queued)
                    IconButton(
                      tooltip: l.pauseTask,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.pause_rounded),
                      onPressed: onPause,
                    ),
                  if (paused)
                    IconButton(
                      tooltip: l.resumeTask,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.play_arrow_rounded),
                      onPressed: onResume,
                    ),
                  if (running || queued || paused)
                    IconButton(
                      tooltip: l.cancel,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onCancel,
                    ),
                  if (queued && dragIndex != null)
                    ReorderableDragStartListener(
                      index: dragIndex!,
                      enabled: true,
                      child: Tooltip(
                        message: l.dragToReorder,
                        child: Semantics(
                          label: l.dragToReorder,
                          child: const SizedBox(
                            width: TalosSpacing.touchTarget,
                            height: TalosSpacing.touchTarget,
                            child: Center(
                              child: Icon(Icons.drag_handle, size: 24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Secondary actions live in one menu so the header cannot
                  // overflow on narrow phones or at large text scales.
                  PopupMenuButton<String>(
                    tooltip: l.moreActions,
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      switch (value) {
                        case 'log':
                          onShowLog();
                        case 'copy':
                          onCopyUrl();
                        case 'retry':
                          onRetry();
                        case 'remove':
                          onRemove();
                        case 'pause':
                          onPause();
                        case 'resume':
                          onResume();
                        case 'up':
                          onMoveUp();
                        case 'down':
                          onMoveDown();
                        case 'next':
                          onRunNext();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'log',
                        child: Row(
                          children: [
                            const Icon(Icons.description_outlined),
                            const SizedBox(width: 12),
                            Text(l.taskLog),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'copy',
                        child: Row(
                          children: [
                            const Icon(Icons.link_outlined),
                            const SizedBox(width: 12),
                            Text(l.copyUrl),
                          ],
                        ),
                      ),
                      if (running || queued)
                        PopupMenuItem(
                          value: 'pause',
                          child: Row(
                            children: [
                              const Icon(Icons.pause_rounded),
                              const SizedBox(width: 12),
                              Text(l.pauseTask),
                            ],
                          ),
                        ),
                      if (paused)
                        PopupMenuItem(
                          value: 'resume',
                          child: Row(
                            children: [
                              const Icon(Icons.play_arrow_rounded),
                              const SizedBox(width: 12),
                              Text(l.resumeTask),
                            ],
                          ),
                        ),
                      if (waiting) ...[
                        PopupMenuItem(
                          value: 'up',
                          child: Row(
                            children: [
                              const Icon(Icons.arrow_upward),
                              const SizedBox(width: 12),
                              Text(l.moveUp),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'down',
                          child: Row(
                            children: [
                              const Icon(Icons.arrow_downward),
                              const SizedBox(width: 12),
                              Text(l.moveDown),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'next',
                          child: Row(
                            children: [
                              const Icon(Icons.skip_next_rounded),
                              const SizedBox(width: 12),
                              Text(l.runNext),
                            ],
                          ),
                        ),
                      ],
                      // Paused tasks get Remove only: Retry would silently
                      // discard the pause and restart from scratch, while
                      // Resume (above) is the way to continue a paused task.
                      if (failed || cancelled) ...[
                        PopupMenuItem(
                          value: 'retry',
                          child: Row(
                            children: [
                              const Icon(Icons.refresh_rounded),
                              const SizedBox(width: 12),
                              Text(l.retry),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Row(
                            children: [
                              const Icon(Icons.delete_outline),
                              const SizedBox(width: 12),
                              Text(l.remove),
                            ],
                          ),
                        ),
                      ],
                      if (paused)
                        PopupMenuItem(
                          value: 'remove',
                          child: Row(
                            children: [
                              const Icon(Icons.delete_outline),
                              const SizedBox(width: 12),
                              Text(l.remove),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(TalosRadius.progress),
                child: Semantics(
                  // Semantics reads the target value, not the tween, so a
                  // screen reader never announces an in-between number.
                  label: statusLabel,
                  value: '${pct.round()}%',
                  child: ExcludeSemantics(
                    // Progress arrives in ~10 Hz ticks; easing each tick
                    // (linear, because this is a continuous value) makes
                    // the bar glide instead of stepping.
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: task.progress.clamp(0.0, 1.0)),
                      duration: motionDuration(
                        context,
                        const Duration(milliseconds: 200),
                      ),
                      curve: Curves.linear,
                      builder: (context, value, _) =>
                          LinearProgressIndicator(value: value, minHeight: 6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    failed
                        ? l.failed
                        : cancelled
                        ? l.cancelled
                        : queued
                        ? l.queued
                        : '${pct.toStringAsFixed(pct < 10 && pct > 0 ? 1 : 0)}%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: failed ? theme.colorScheme.error : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (running) SpeedSparkline(samples: task.speedSamples),
                  if (details.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        details,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
              if (failed && task.error != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: _resolveTaskError(l, task.error!)),
                    );
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l.copied)));
                  },
                  child: Text(
                    _resolveTaskError(l, task.error!),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.compact,
    required this.selectionMode,
    required this.selected,
    required this.onToggleSelection,
    required this.onLongPress,
    required this.onOpen,
    required this.onOpenExternal,
    required this.onToggleFavorite,
    required this.onFolder,
    required this.onCopyPath,
    required this.onShare,
    required this.onDownloadAgain,
    required this.onRename,
    required this.onMove,
    required this.onSubtitles,
    required this.onDelete,
    required this.onRemove,
    required this.onCollection,
  });

  final HistoryEntry entry;
  final bool compact;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggleSelection;
  final VoidCallback onLongPress;
  final VoidCallback onOpen;
  final VoidCallback onOpenExternal;
  final VoidCallback onToggleFavorite;
  final VoidCallback onFolder;
  final VoidCallback onCopyPath;
  final VoidCallback? onShare;
  final VoidCallback onDownloadAgain;
  final VoidCallback onRename;
  final VoidCallback onMove;
  final VoidCallback onSubtitles;
  final VoidCallback onDelete;
  final VoidCallback onRemove;
  final VoidCallback onCollection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final isDesktop = !Platform.isAndroid && !Platform.isIOS;
    final path = entry.filePath;
    return Card(
      child: InkWell(
        onTap: selectionMode ? onToggleSelection : onOpen,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(TalosRadius.card),
        child: ListTile(
          dense: compact,
          leading: selectionMode
              ? _SelectionLeading(selected: selected)
              : _ThumbnailLeading(entry: entry),
          title: Text(
            entry.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                [
                  formatDate(entry.dateMs),
                  formatBytes(entry.sizeBytes),
                  entry.collection,
                ].where((s) => s.isNotEmpty).join('  ·  '),
                style: theme.textTheme.bodySmall,
              ),
              if (path.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  path.startsWith('content://')
                      ? '${l.safFolder} ${Uri.tryParse(path)?.host ?? path.split('/').last}'
                      : List<String>.from(path.split(Platform.pathSeparator))
                            .reversed
                            .take(3)
                            .toList()
                            .reversed
                            .join(Platform.pathSeparator),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
          trailing: selectionMode
              ? const SizedBox.shrink()
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: entry.favorite
                          ? l.favoriteRemove
                          : l.favoriteAdd,
                      icon: Icon(
                        entry.favorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: entry.favorite
                            ? theme.colorScheme.primary
                            : null,
                      ),
                      onPressed: onToggleFavorite,
                    ),
                    PopupMenuButton<String>(
                      tooltip: l.moreActions,
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        switch (value) {
                          case 'open':
                            onOpen();
                          case 'openExternal':
                            onOpenExternal();
                          case 'folder':
                            onFolder();
                          case 'copyPath':
                            onCopyPath();
                          case 'share':
                            onShare?.call();
                          case 'again':
                            onDownloadAgain();
                          case 'rename':
                            onRename();
                          case 'move':
                            onMove();
                          case 'subtitles':
                            onSubtitles();
                          case 'delete':
                            onDelete();
                          case 'remove':
                            onRemove();
                          case 'collection':
                            onCollection();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(value: 'open', child: Text(l.open)),
                        PopupMenuItem(
                          value: 'openExternal',
                          child: Text(l.openWithSystemPlayer),
                        ),
                        if (isDesktop)
                          PopupMenuItem(
                            value: 'folder',
                            child: Text(l.openFolder),
                          )
                        else
                          PopupMenuItem(
                            value: 'copyPath',
                            child: Text(l.copyPath),
                          ),
                        if (onShare != null)
                          PopupMenuItem(value: 'share', child: Text(l.share)),
                        PopupMenuItem(
                          value: 'again',
                          child: Text(l.downloadAgain),
                        ),
                        PopupMenuItem(
                          value: 'rename',
                          child: Text(l.renameFile),
                        ),
                        PopupMenuItem(value: 'move', child: Text(l.moveFile)),
                        PopupMenuItem(
                          value: 'subtitles',
                          child: Text(l.subtitleFiles),
                        ),
                        PopupMenuItem(
                          value: 'collection',
                          child: Text(
                            entry.collection.isEmpty
                                ? l.setCollection
                                : l.editCollection,
                          ),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem(value: 'remove', child: Text(l.remove)),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(l.deleteFile),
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

class _SelectionLeading extends StatelessWidget {
  const _SelectionLeading({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    // The whole 48dp box is the selection indicator: announce it as a
    // toggle button so screen readers name its state, not just a circle.
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? l.itemSelected : l.itemNotSelected,
      child: SizedBox(
        width: TalosSpacing.touchTarget,
        height: TalosSpacing.touchTarget,
        child: Center(
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? theme.colorScheme.primary : null,
              border: selected
                  ? null
                  : Border.all(color: theme.colorScheme.outline),
            ),
            child: selected
                ? Icon(
                    Icons.check,
                    size: 18,
                    color: theme.colorScheme.onPrimary,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Grid card for the Finished tab: large thumbnail on top (also the hero
/// source for the player), then title, meta, and collection.
class _HistoryGridCard extends StatelessWidget {
  const _HistoryGridCard({
    required this.entry,
    required this.selectionMode,
    required this.selected,
    required this.onToggleSelection,
    required this.onLongPress,
    required this.onOpen,
    required this.onToggleFavorite,
    required this.onCollection,
    required this.onRemove,
  });

  final HistoryEntry entry;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggleSelection;
  final VoidCallback onLongPress;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;
  final VoidCallback onCollection;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final fallbackIcon = Icon(
      entry.kind == HistoryKind.audio ? Icons.music_note : Icons.movie_outlined,
      size: 40,
      color: theme.colorScheme.primary,
    );
    final url = entry.thumbnailUrl;
    Widget thumb;
    if (url == null || url.isEmpty) {
      thumb = Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(child: fallbackIcon),
      );
    } else {
      thumb = Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: 400,
        filterQuality: FilterQuality.low,
        // Decode grid thumbnails at display size, not source resolution.
        errorBuilder: (_, _, _) => Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Center(child: fallbackIcon),
        ),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selectionMode ? onToggleSelection : onOpen,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: historyHeroTag(entry.id, source: 'downloads'),
                    child: thumb,
                  ),
                  if (selectionMode)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _SelectionLeading(selected: selected),
                    )
                  else
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton(
                        tooltip: entry.favorite
                            ? l.favoriteRemove
                            : l.favoriteAdd,
                        // Dark disc behind the icon: thumbnails vary from
                        // near-white to near-black, so a bare icon cannot
                        // guarantee contrast everywhere it sits.
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                        ),
                        icon: Icon(
                          entry.favorite
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: entry.favorite
                              ? theme.colorScheme.primary
                              : Colors.white,
                        ),
                        onPressed: onToggleFavorite,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      formatDate(entry.dateMs),
                      formatBytes(entry.sizeBytes),
                    ].where((s) => s.isNotEmpty).join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.collection.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.folder_open_outlined, size: 16),
                      label: Text(entry.collection),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      PopupMenuButton<String>(
                        tooltip: l.moreActions,
                        icon: const Icon(Icons.more_vert),
                        onSelected: (value) {
                          switch (value) {
                            case 'favorite':
                              onToggleFavorite();
                            case 'collection':
                              onCollection();
                            case 'remove':
                              onRemove();
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'favorite',
                            child: Text(
                              entry.favorite ? l.favoriteRemove : l.favoriteAdd,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'collection',
                            child: Text(
                              entry.collection.isEmpty
                                  ? l.setCollection
                                  : l.editCollection,
                            ),
                          ),
                          PopupMenuItem(value: 'remove', child: Text(l.remove)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailLeading extends StatelessWidget {
  const _ThumbnailLeading({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = Icon(
      entry.kind == HistoryKind.audio ? Icons.music_note : Icons.movie_outlined,
      color: theme.colorScheme.primary,
    );
    final url = entry.thumbnailUrl;
    // Hero source for the flight into the player. The tag is shared with
    // PlayerScreen through historyHeroTag.
    if (url == null || url.isEmpty) {
      return Hero(
        tag: historyHeroTag(entry.id, source: 'downloads'),
        child: icon,
      );
    }
    return Hero(
      tag: historyHeroTag(entry.id, source: 'downloads'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TalosRadius.thumbnail),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            // Decode a 48dp thumbnail at 2x instead of the source resolution.
            cacheWidth: 96,
            cacheHeight: 96,
            gaplessPlayback: true,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) => icon,
          ),
        ),
      ),
    );
  }
}
