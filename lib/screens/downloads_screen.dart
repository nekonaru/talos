import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/download_manager.dart';
import '../core/engine/models.dart';
import '../core/file_actions.dart';
import '../core/format.dart';
import '../core/history_store.dart';
import '../core/insights.dart';
import '../core/motion.dart';
import '../core/redact.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';
import 'configure_screen.dart';
import 'error_message.dart';
import 'player_screen.dart';
import '../widgets/empty_state.dart';
import '../widgets/speed_sparkline.dart';
import '../widgets/status_pill.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/undo_snackbar.dart';
import '../widgets/wait_reason_banner.dart';
import '../core/design_tokens.dart';
part 'downloads_cards.dart';

/// Resolves stable error codes from the download engine to localized text.
/// Anything else is run through the shared engine-error patterns (HTTP
/// 429, unsupported URL, network failures, and so on); messages no
/// pattern recognizes are returned unchanged, exactly as the engine
/// reported them, so the task log button can still show the full text.
String _resolveTaskError(AppLocalizations l, String code) {
  switch (code) {
    case kErrSafNotWritable:
      return l.errSafNotWritable;
    case kErrSaveToDownloads:
      return l.errSaveToDownloads;
    case kErrNoOutput:
      return l.errNoOutput;
    default:
      return localizeEngineError(l, code) ?? code;
  }
}

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, this.onGoHome});

  /// Switches back to the Home tab. Only wired up on the narrow layout.
  final VoidCallback? onGoHome;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();
  String _query = '';

  bool _showFavorites = false;
  String _finishedSort = 'newest';
  String? _finishedCacheKey;
  List<HistoryEntry>? _finishedCache;
  String _kindFilter = 'all';
  int _periodDays = 0;
  String _collectionFilter = '';
  final Set<String> _selectedIds = <String>{};
  final Set<String> _animatedTaskIds = <String>{};
  final Set<String> _animatedFinishedIds = <String>{};
  bool _selectionMode = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _searchController.addListener(_onSearchChanged);
  }

  int _lastTabIndex = 0;

  void _onTabChanged() {
    if (!mounted || _tabController.indexIsChanging) return;
    final index = _tabController.index;
    // The body shows tab-specific controls (search, filters, retry all), so
    // every tab switch must rebuild, not only the ones leaving selection.
    if (index == _lastTabIndex) return;
    _lastTabIndex = index;
    setState(() {
      // Selection only belongs to the Finished tab. Leaving it clears the
      // stale selection so returning later starts fresh.
      if (index != 1 && _selectionMode) {
        _selectionMode = false;
        _selectedIds.clear();
      }
    });
  }

  void _onSearchChanged() {
    final value = _searchController.text.trim().toLowerCase();
    if (value != _query && mounted) {
      setState(() {
        _query = value;
        // A filter change can hide selected rows. Clear selection so a later
        // delete can never act on entries the user can no longer see.
        _selectionMode = false;
        _selectedIds.clear();
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openFolder(String path) async {
    final l = AppLocalizations.of(context)!;
    if (Platform.isAndroid || Platform.isIOS) {
      if (path.startsWith('content://')) {
        // The path is a content URI, not a filesystem path; copy the URI
        // itself so the user can paste it into a file manager that
        // understands it. Otherwise copy the parent folder.
        await Clipboard.setData(ClipboardData(text: path));
      } else {
        await Clipboard.setData(
          ClipboardData(text: File(path).parent.absolute.path),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.copied)));
      }
      return;
    }
    final uri = Uri.directory(File(path).parent.absolute.path);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Background it silently: the OSes the user runs this on already have
      // intent handlers for file:// URLs.
    }
  }

  Future<void> _copyPath(String path) async {
    final l = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: path));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.copied)));
    }
  }

  Future<void> _share(String path) async {
    final l = AppLocalizations.of(context)!;
    if (Platform.isAndroid && path.startsWith('content://')) {
      final ok = await TalosStorageBridge.shareUri(path);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.shareFailed)));
      }
      return;
    }
    await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
  }

  Future<void> _renameFile(BuildContext context, HistoryEntry entry) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!DownloadFileActions.isPlainPath(entry.filePath)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.fileActionUnavailable)));
      return;
    }
    final current = entry.filePath.split(Platform.pathSeparator).last;
    // A plain variable instead of a controller: a controller disposed right
    // after the dialog can still be used during its exit animation.
    var newName = current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.renameFile),
        content: TextFormField(
          initialValue: current,
          decoration: InputDecoration(labelText: l.fileName),
          onChanged: (value) => newName = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final path = await DownloadFileActions.rename(entry.filePath, newName);
    if (path == null) {
      if (context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l.fileActionFailed)));
      }
      return;
    }
    await manager.history.updateFilePath(entry.id, path);
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l.fileActionDone)));
    }
  }

  Future<void> _moveFile(BuildContext context, HistoryEntry entry) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!DownloadFileActions.isPlainPath(entry.filePath)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.fileActionUnavailable)));
      return;
    }
    var destination = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.moveFile),
        content: TextFormField(
          decoration: InputDecoration(labelText: l.destinationFolder),
          onChanged: (value) => destination = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.moveFile),
          ),
        ],
      ),
    );
    destination = destination.trim();
    if (confirmed != true || destination.isEmpty) return;
    final path = await DownloadFileActions.move(entry.filePath, destination);
    if (path == null) {
      if (context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l.fileActionFailed)));
      }
      return;
    }
    await manager.history.updateFilePath(entry.id, path);
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l.fileActionDone)));
    }
  }

  Future<void> _showSubtitles(BuildContext context, HistoryEntry entry) async {
    final l = AppLocalizations.of(context)!;
    final files = DownloadFileActions.subtitleSidecars(entry.filePath);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.subtitleFiles),
        content: files.isEmpty
            ? Text(l.noSubtitleFiles)
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: files.length,
                  itemBuilder: (_, index) {
                    final file = files[index];
                    return ListTile(
                      title: Text(
                        file.uri.pathSegments.isNotEmpty
                            ? file.uri.pathSegments.last
                            : file.path.split(Platform.pathSeparator).last,
                      ),
                      trailing: IconButton(
                        tooltip: l.delete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await file.delete();
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
        ],
      ),
    );
  }

  /// Removes a history row (the file stays on disk) and offers Undo.
  /// [context] must stay mounted after the removal, so swipe dismissals
  /// pass the screen context rather than the dismissed item's context.
  Future<void> _removeEntryWithUndo(
    BuildContext context,
    HistoryEntry entry,
  ) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    await manager.history.remove(entry.id);
    if (!mounted) return;
    showUndoSnackBar(
      this.context,
      message: l.entryRemoved,
      onUndo: () => manager.history.restore(entry),
    );
  }

  Future<void> _deleteFile(BuildContext context, HistoryEntry entry) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteFile),
        content: Text(entry.filePath),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await TalosStorageBridge.deleteDownloadedFile(
      entry.filePath,
    );
    if (!deleted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.deleteSelectedFailed)));
      }
      // Keep the history row so the user can retry and the file is not orphaned.
      return;
    }
    await manager.history.remove(entry.id);
  }

  /// Bulk import: paste a list of URLs, probe each one, and queue it with
  /// the global settings. One bad link never blocks the rest of the list.
  Future<void> _importUrls(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    var pasted = '';
    var audio = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l.importUrls),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.importUrlsHint,
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                maxLines: 8,
                autofocus: true,
                onChanged: (value) => pasted = value,
                decoration: InputDecoration(hintText: 'https://...'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(l.modeVideo)),
                  ButtonSegment(value: true, label: Text(l.modeAudio)),
                ],
                selected: {audio},
                onSelectionChanged: (selection) {
                  setDialogState(() => audio = selection.first);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l.importUrls),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final urls = parseUrlList(pasted);
    final messenger = ScaffoldMessenger.of(context);
    if (urls.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidUrl)));
      return;
    }
    final result = await manager.enqueueDiscoveredUrls(urls, audio: audio);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l.batchQueued(result.queued, urls.length))),
    );
    if (result.failed > 0) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.importUrlsFailed(result.failed))),
      );
    }
  }

  Future<void> _confirmClearQueued(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.clearQueued),
        content: Text(l.clearQueuedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.clearQueued),
          ),
        ],
      ),
    );
    if (confirmed == true) await manager.clearQueued();
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.clearFinished),
        content: Text(l.clearFinishedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.clearFinished),
          ),
        ],
      ),
    );
    if (confirmed == true) await manager.history.clear();
  }

  void _enterSelection(String id) {
    setState(() {
      _selectionMode = true;
      _selectedIds
        ..clear()
        ..add(id);
    });
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
      if (_selectedIds.isEmpty) _selectionMode = false;
    });
  }

  void _toggleSelectAll(List<HistoryEntry> entries) {
    setState(() {
      final allSelected =
          entries.isNotEmpty &&
          entries.every((e) => _selectedIds.contains(e.id));
      if (allSelected) {
        _selectedIds.clear();
        _selectionMode = false;
      } else {
        _selectedIds
          ..clear()
          ..addAll(entries.map((e) => e.id));
        if (entries.isNotEmpty) _selectionMode = true;
      }
    });
  }

  Future<void> _shareSelected(List<HistoryEntry> entries) async {
    final selected = entries.where((e) => _selectedIds.contains(e.id)).toList();
    if (selected.isEmpty) return;
    final files = <XFile>[];
    for (final entry in selected) {
      // Android 10+ and SAF rows store content URIs, which File cannot see.
      // The native bridge shares those through the system sheet.
      if (entry.filePath.startsWith('content://')) {
        await TalosStorageBridge.shareUri(entry.filePath);
      } else if (await File(entry.filePath).exists()) {
        files.add(XFile(entry.filePath));
      }
    }
    if (files.isEmpty) return;
    await SharePlus.instance.share(ShareParams(files: files));
  }

  Future<void> _renameSelected(
    BuildContext context,
    List<HistoryEntry> entries,
  ) async {
    final l = AppLocalizations.of(context)!;
    final selected = entries.where((e) => _selectedIds.contains(e.id)).toList();
    if (selected.isEmpty) return;
    var pattern = 'Download {index}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.renameSelected),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.renameSelectedHint,
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: pattern,
              onChanged: (value) => pattern = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.renameSelected),
          ),
        ],
      ),
    );
    pattern = pattern.trim();
    if (confirmed != true || !context.mounted) return;
    final manager = TalosScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (pattern.isEmpty) return;
    var renamed = 0;
    for (var i = 0; i < selected.length; i++) {
      final entry = selected[i];
      // Only the file name matters: a dot in a parent folder is not an
      // extension.
      final base = entry.filePath.split(Platform.pathSeparator).last;
      final dot = base.lastIndexOf('.');
      final ext = dot > 0 ? base.substring(dot) : '';
      final name = pattern.replaceAll('{index}', '${i + 1}') + ext;
      final path = await DownloadFileActions.rename(entry.filePath, name);
      if (path != null) {
        await manager.history.updateFilePath(entry.id, path);
        renamed++;
      }
    }
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l.renamedSelected(renamed))));
  }

  Future<void> _deleteSelected(
    BuildContext context,
    List<HistoryEntry> entries,
  ) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final selected = entries.where((e) => _selectedIds.contains(e.id)).toList();
    if (selected.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteSelected),
        content: Text(l.deleteSelectedConfirm(selected.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final removed = <String>[];
    for (final entry in selected) {
      if (await TalosStorageBridge.deleteDownloadedFile(entry.filePath)) {
        removed.add(entry.id);
      }
    }
    await manager.history.removeMany(removed);
    if (!mounted || !context.mounted) return;
    _exitSelection();
    if (removed.length != selected.length) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.deleteSelectedFailed)));
    }
  }

  Future<void> _showLog(BuildContext context, DownloadTask task) async {
    final l = AppLocalizations.of(context)!;
    // Engine output can echo headers, cookies, or proxy credentials: mask
    // them once here so both the view and the copy button are clean.
    final log = task.log.map(redactSecrets).toList();
    var queryText = '';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l.taskLog,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: log.join('\n'))),
              icon: const Icon(Icons.copy, size: 16),
              label: Text(l.copy),
            ),
          ],
        ),
        content: StatefulBuilder(
          builder: (dialogContext, setState) {
            final query = queryText.trim().toLowerCase();
            final lines = query.isEmpty
                ? log
                : log
                      .where((line) => line.toLowerCase().contains(query))
                      .toList();
            return SizedBox(
              width: double.maxFinite,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    onChanged: (value) => setState(() => queryText = value),
                    decoration: InputDecoration(
                      hintText: l.searchLogHint,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Text(
                        // The newest lines matter most, so keep the tail.
                        lines.isEmpty
                            ? l.logEmpty
                            : (lines.length > 200
                                      ? lines.sublist(lines.length - 200)
                                      : lines)
                                  .join('\n'),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.close),
          ),
        ],
      ),
    );
  }

  List<HistoryEntry> _buildFinished(
    List<HistoryEntry> history,
    String cacheKey,
  ) {
    final filtered = filterHistoryEntries(
      history,
      query: _query,
      kind: _kindFilter == 'all'
          ? null
          : HistoryKind.values.firstWhere(
              (k) => k.name == _kindFilter,
              orElse: () => HistoryKind.video,
            ),
      favoritesOnly: _showFavorites,
      collection: _collectionFilter,
      addedWithinDays: _periodDays == 0 ? null : _periodDays,
    );
    final result = sortedHistory(filtered, _finishedSort);
    _finishedCacheKey = cacheKey;
    _finishedCache = result;
    return result;
  }

  @override
  Widget build(BuildContext context) {
    // Only this screen needs the manager's progress notifications; the rest
    // of the app listens to the stores through TalosScope.
    return ListenableBuilder(
      listenable: TalosScope.of(context),
      builder: (context, _) => _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final tasks = manager.tasks
        .where((t) => t.status != TaskStatus.completed)
        .toList();
    // Entrance animation bookkeeping stays bounded across a long session.
    if (tasks.isEmpty) _animatedTaskIds.clear();
    final history = manager.history.entries;
    if (history.isEmpty) _animatedFinishedIds.clear();
    // This screen rebuilds on every throttled progress tick. Sorting up to 300
    // history rows each time is wasted work, so cache by store revision and
    // the active filter values.
    final cacheKey =
        '${manager.history.revision}|$_query|$_finishedSort|$_kindFilter|$_showFavorites|$_periodDays|$_collectionFilter';
    final finished = _finishedCacheKey == cacheKey && _finishedCache != null
        ? _finishedCache!
        : _buildFinished(history, cacheKey);
    final selectedCount = finished
        .where((e) => _selectedIds.contains(e.id))
        .length;

    return PopScope(
      canPop: !_selectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectionMode) _exitSelection();
      },
      child: Scaffold(
        appBar: _selectionMode && _tabController.index == 1
            ? AppBar(
                leading: IconButton(
                  tooltip: l.cancel,
                  icon: const Icon(Icons.close),
                  onPressed: _exitSelection,
                ),
                title: Text(l.selectedCount(selectedCount)),
                actions: [
                  IconButton(
                    tooltip: l.selectAll,
                    icon: const Icon(Icons.select_all),
                    onPressed: () => _toggleSelectAll(finished),
                  ),
                  IconButton(
                    tooltip: l.addToCollection,
                    icon: const Icon(Icons.folder_open_outlined),
                    onPressed: selectedCount == 0
                        ? null
                        : () => unawaited(_assignCollectionToSelected(context)),
                  ),
                  IconButton(
                    tooltip: l.renameSelected,
                    icon: const Icon(Icons.drive_file_rename_outline),
                    onPressed: selectedCount == 0
                        ? null
                        : () => _renameSelected(context, finished),
                  ),
                  IconButton(
                    tooltip: l.shareSelected,
                    icon: const Icon(Icons.share_outlined),
                    onPressed: selectedCount == 0
                        ? null
                        : () => _shareSelected(finished),
                  ),
                  IconButton(
                    tooltip: l.deleteSelected,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: selectedCount == 0
                        ? null
                        : () => _deleteSelected(context, finished),
                  ),
                ],
              )
            : AppBar(
                title: Text(l.downloads),
                bottom: TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(text: l.active),
                    Tab(text: l.finished),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: l.importUrls,
                    icon: const Icon(Icons.playlist_add),
                    onPressed: () => unawaited(_importUrls(context)),
                  ),
                  IconButton(
                    tooltip: manager.settings.value.queuePaused
                        ? l.resumeQueue
                        : l.pauseQueue,
                    icon: Icon(
                      manager.settings.value.queuePaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    onPressed: () {
                      feedbackTapAt(context);
                      unawaited(
                        manager.setQueuePaused(
                          !manager.settings.value.queuePaused,
                        ),
                      );
                    },
                  ),
                  if (tasks.any((t) => t.status == TaskStatus.queued))
                    IconButton(
                      tooltip: l.clearQueued,
                      icon: const Icon(Icons.playlist_remove_outlined),
                      onPressed: () => _confirmClearQueued(context),
                    ),
                  if (history.isNotEmpty)
                    IconButton(
                      tooltip: l.clearFinished,
                      icon: const Icon(Icons.delete_sweep_outlined),
                      onPressed: () => _confirmClearHistory(context),
                    ),
                ],
              ),
        body: Column(
          children: [
            if (_tabController.index == 0)
              Builder(
                builder: (context) {
                  final retryable = tasks
                      .where(
                        (t) =>
                            t.status == TaskStatus.failed ||
                            t.status == TaskStatus.cancelled,
                      )
                      .toList();
                  if (retryable.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () {
                          for (final task in retryable) {
                            unawaited(manager.retry(task));
                          }
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l.retryAll),
                      ),
                    ),
                  );
                },
              ),
            if (_tabController.index == 0)
              Builder(
                builder: (context) {
                  final remaining = queueRemainingSeconds(tasks);
                  if (remaining == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        avatar: const Icon(Icons.timer_outlined, size: 18),
                        label: Text(
                          l.queueEtaRemaining(
                            formatEta(remaining.inSeconds.toDouble()),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            if (_tabController.index == 0)
              Builder(
                builder: (context) {
                  const waitingStages = {
                    'queuePaused',
                    'waitingForWifi',
                    'batteryLow',
                    'quietHours',
                    'waitingCharging',
                    'lowStorage',
                    'scheduled',
                  };
                  final waiting = tasks
                      .where((t) => waitingStages.contains(t.stage))
                      .map((t) => t.stage)
                      .toSet()
                      .toList();
                  if (waiting.isEmpty) return const SizedBox.shrink();
                  String textFor(String stage) => switch (stage) {
                    'queuePaused' => l.waitingPaused,
                    'waitingForWifi' => l.waitingWifi,
                    'batteryLow' => l.waitingBattery,
                    'quietHours' => l.waitingQuiet,
                    'waitingCharging' => l.waitingCharging,
                    'lowStorage' => l.waitingLowStorage,
                    'scheduled' => l.waitingScheduled,
                    _ => l.queueWaiting,
                  };
                  final reason = waiting.map(textFor).join(' ');
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: WaitReasonBanner(message: reason),
                  );
                },
              ),
            if (_tabController.index == 1) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l.searchFinishedHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                // Wrap keeps the favorites chip and the control group on one
                // spread line when they fit, and moves the controls to a
                // second line on narrow screens or large text instead of
                // overflowing.
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: TalosSpacing.sm,
                  children: [
                    FilterChip(
                      avatar: Icon(
                        _showFavorites
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 18,
                      ),
                      label: Text(l.favorite),
                      selected: _showFavorites,
                      showCheckmark: false,
                      onSelected: (value) {
                        setState(() {
                          _showFavorites = value;
                          _selectionMode = false;
                          _selectedIds.clear();
                        });
                      },
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: l.filterByType,
                          icon: Icon(
                            Icons.filter_list,
                            color: _kindFilter == 'all'
                                ? null
                                : Theme.of(context).colorScheme.primary,
                          ),
                          onSelected: (value) {
                            setState(() {
                              _kindFilter = value;
                              _selectionMode = false;
                              _selectedIds.clear();
                            });
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'all',
                              child: Text(l.filterAll),
                            ),
                            PopupMenuItem(
                              value: 'video',
                              child: Text(l.filterVideo),
                            ),
                            PopupMenuItem(
                              value: 'audio',
                              child: Text(l.filterAudio),
                            ),
                          ],
                        ),
                        PopupMenuButton<String>(
                          tooltip: l.sortBy,
                          icon: const Icon(Icons.sort),
                          onSelected: (value) {
                            setState(() {
                              _finishedSort = value;
                            });
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'newest',
                              child: Text(l.sortNewest),
                            ),
                            PopupMenuItem(
                              value: 'oldest',
                              child: Text(l.sortOldest),
                            ),
                            PopupMenuItem(
                              value: 'largest',
                              child: Text(l.sortLargest),
                            ),
                            PopupMenuItem(
                              value: 'smallest',
                              child: Text(l.sortSmallest),
                            ),
                            PopupMenuItem(
                              value: 'title',
                              child: Text(l.sortTitleAToZ),
                            ),
                          ],
                        ),
                        PopupMenuButton<int>(
                          tooltip: l.filterByPeriod,
                          icon: Icon(
                            Icons.calendar_month_outlined,
                            color: _periodDays == 0
                                ? null
                                : Theme.of(context).colorScheme.primary,
                          ),
                          onSelected: (value) {
                            setState(() {
                              _periodDays = value;
                              _selectionMode = false;
                              _selectedIds.clear();
                            });
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 0, child: Text(l.filterAll)),
                            PopupMenuItem(
                              value: 7,
                              child: Text(l.filterLast7Days),
                            ),
                            PopupMenuItem(
                              value: 30,
                              child: Text(l.filterLast30Days),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: manager.settings.value.finishedGridView
                              ? l.listView
                              : l.gridView,
                          icon: Icon(
                            manager.settings.value.finishedGridView
                                ? Icons.view_list_rounded
                                : Icons.grid_view_rounded,
                          ),
                          onPressed: () => unawaited(
                            manager.settings.mutate(
                              (s) => s.copyWith(
                                finishedGridView:
                                    !manager.settings.value.finishedGridView,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (collectionsOf(history).length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: Text(l.filterAll),
                          selected: _collectionFilter.isEmpty,
                          showCheckmark: false,
                          onSelected: (_) {
                            setState(() {
                              _collectionFilter = '';
                              _selectionMode = false;
                              _selectedIds.clear();
                            });
                          },
                        ),
                        for (final name in collectionsOf(history)) ...[
                          const SizedBox(width: 8),
                          FilterChip(
                            label: Text(name),
                            selected: _collectionFilter == name,
                            showCheckmark: false,
                            onSelected: (_) {
                              setState(() {
                                _collectionFilter = name;
                                _selectionMode = false;
                                _selectedIds.clear();
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 4),
            ],
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  if (tasks.isEmpty)
                    EmptyState(
                      icon: Icons.download_outlined,
                      title: l.nothingHere,
                      message: l.nothingHereHint,
                      actionLabel: widget.onGoHome != null ? l.home : null,
                      onAction: widget.onGoHome,
                    )
                  else
                    ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: tasks.length,
                      onReorderItem: (oldIndex, newIndex) {
                        manager.reorder(oldIndex, newIndex);
                      },
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final delay = staggerDelay(context, index);
                        // Animate a task only the first time it appears, not
                        // every time it scrolls back into view.
                        final firstBuild = _animatedTaskIds.add(task.id);
                        final card = RepaintBoundary(
                          child: _TaskCard(
                            dragIndex: index,
                            compact: manager.settings.value.compactCards,
                            task: task,
                            onCancel: () {
                              feedbackImpactAt(context);
                              unawaited(manager.cancel(task));
                            },
                            onRetry: () {
                              feedbackImpactAt(context);
                              unawaited(manager.retry(task));
                            },
                            onRemove: () {
                              feedbackTapAt(context);
                              manager.removeTask(task);
                            },
                            onPause: () {
                              feedbackTapAt(context);
                              unawaited(manager.pauseTask(task));
                            },
                            onResume: () {
                              feedbackTapAt(context);
                              unawaited(manager.resumeTask(task));
                            },
                            onMoveUp: () {
                              feedbackTapAt(context);
                              manager.moveTask(task, -1);
                            },
                            onMoveDown: () {
                              feedbackTapAt(context);
                              manager.moveTask(task, 1);
                            },
                            onRunNext: () {
                              feedbackTapAt(context);
                              manager.promoteTask(task);
                            },
                            onTap: () =>
                                unawaited(_showTaskDetail(context, task)),
                            onShowLog: () => _showLog(context, task),
                            onCopyUrl: () async {
                              await Clipboard.setData(
                                ClipboardData(text: task.url),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l.linkCopied)),
                              );
                            },
                          ),
                        );
                        if (!motionEnabled(context) || !firstBuild) {
                          return KeyedSubtree(
                            key: ValueKey(task.id),
                            child: card,
                          );
                        }
                        return TweenAnimationBuilder<double>(
                          key: ValueKey(task.id),
                          tween: Tween(begin: 0, end: 1),
                          duration: delay + TalosMotion.standard,
                          curve: TalosMotion.standardCurve,
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - value)),
                              child: child,
                            ),
                          ),
                          child: card,
                        );
                      },
                    ),
                  if (history.isEmpty)
                    EmptyState(
                      icon: Icons.download_done_outlined,
                      title: l.nothingHere,
                      message: l.nothingHereHint,
                      actionLabel: widget.onGoHome != null ? l.home : null,
                      onAction: widget.onGoHome,
                    )
                  else if (finished.isEmpty)
                    EmptyState(
                      icon: Icons.search_off_outlined,
                      title: l.noResultsTitle,
                      message: _showFavorites
                          ? l.noFavoritesYet
                          : l.searchFinishedHint,
                    )
                  else if (manager.settings.value.finishedGridView)
                    GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.sizeOf(context).width >= 700
                            ? 3
                            : 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: finished.length,
                      itemBuilder: (context, index) {
                        final entry = finished[index];
                        // Same first-appear rule as the task list: grid
                        // cells recycle on scroll and must not replay.
                        final firstBuild = _animatedFinishedIds.add(entry.id);
                        return TalosStaggerItem(
                          index: index,
                          animate: firstBuild,
                          child: _HistoryGridCard(
                            entry: entry,
                            selectionMode: _selectionMode,
                            selected: _selectedIds.contains(entry.id),
                            onToggleSelection: () => _toggleSelection(entry.id),
                            onLongPress: () => _enterSelection(entry.id),
                            onOpen: () => _openEntry(context, entry, finished),
                            onToggleFavorite: () => unawaited(
                              manager.history.toggleFavorite(entry.id),
                            ),
                            onCollection: () =>
                                unawaited(_editCollection(context, entry)),
                            onRemove: () =>
                                unawaited(_removeEntryWithUndo(context, entry)),
                          ),
                        );
                      },
                    )
                  else
                    ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: finished.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final entry = finished[index];
                        final firstBuild = _animatedFinishedIds.add(entry.id);
                        return Dismissible(
                          key: ValueKey('history-${entry.id}'),
                          // A swipe would delete a row the user is selecting.
                          direction: _selectionMode
                              ? DismissDirection.none
                              : DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(
                                TalosRadius.card,
                              ),
                            ),
                            // The file stays on disk: this only removes the row.
                            child: Icon(
                              Icons.playlist_remove,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          onDismissed: (_) => unawaited(
                            _removeEntryWithUndo(this.context, entry),
                          ),
                          child: TalosStaggerItem(
                            index: index,
                            animate: firstBuild,
                            child: _HistoryCard(
                              entry: entry,
                              compact: manager.settings.value.compactCards,
                              selectionMode: _selectionMode,
                              selected: _selectedIds.contains(entry.id),
                              onToggleSelection: () =>
                                  _toggleSelection(entry.id),
                              onLongPress: () => _enterSelection(entry.id),
                              onCopyPath: () => _copyPath(entry.filePath),
                              onOpen: () =>
                                  _openEntry(context, entry, finished),
                              onOpenExternal: () =>
                                  _openWithSystem(entry.filePath),
                              onToggleFavorite: () => unawaited(
                                manager.history.toggleFavorite(entry.id),
                              ),
                              onFolder: () => _openFolder(entry.filePath),
                              onShare: Platform.isAndroid || Platform.isIOS
                                  ? () => _share(entry.filePath)
                                  : null,
                              onDownloadAgain: () =>
                                  unawaited(_downloadAgain(context, entry)),
                              onRename: () =>
                                  unawaited(_renameFile(context, entry)),
                              onMove: () =>
                                  unawaited(_moveFile(context, entry)),
                              onSubtitles: () =>
                                  unawaited(_showSubtitles(context, entry)),
                              onDelete: () => _deleteFile(context, entry),
                              onRemove: () => unawaited(
                                _removeEntryWithUndo(context, entry),
                              ),
                              onCollection: () =>
                                  unawaited(_editCollection(context, entry)),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shared collection picker dialog: existing collections as suggestion
  /// chips plus a free-text field. Returns the picked name (possibly
  /// empty to clear), or null when cancelled.
  /// Task detail dialog: status, progress, and the same actions as the
  /// card menu, for users who tap the card instead of hunting the menu.
  Future<void> _showTaskDetail(BuildContext context, DownloadTask task) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final statusLabel = switch (task.status) {
      TaskStatus.running => l.running,
      TaskStatus.queued => l.queued,
      TaskStatus.paused => l.paused,
      TaskStatus.failed => l.failed,
      TaskStatus.cancelled => l.cancelled,
      TaskStatus.completed => l.completed,
    };
    final pct = (task.progress * 100).clamp(0, 100).round();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$statusLabel · $pct%'),
            if (task.speedBytesPerSecond != null)
              Text('${l.speed}: ${formatSpeed(task.speedBytesPerSecond)}'),
            if (task.etaSeconds != null)
              Text('${l.eta}: ${formatEta(task.etaSeconds)}'),
            if (task.outputPath != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                task.outputPath!,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ],
            if (task.error != null) ...[
              const SizedBox(height: 8),
              Text(
                _resolveTaskError(l, task.error!),
                style: TextStyle(
                  color: Theme.of(dialogContext).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _showLog(context, task);
            },
            child: Text(l.taskLog),
          ),
          if (task.status == TaskStatus.running ||
              task.status == TaskStatus.queued)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(manager.pauseTask(task));
              },
              child: Text(l.pauseTask),
            ),
          if (task.status == TaskStatus.paused)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(manager.resumeTask(task));
              },
              child: Text(l.resumeTask),
            ),
          if (task.status == TaskStatus.failed ||
              task.status == TaskStatus.cancelled)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(manager.retry(task));
              },
              child: Text(l.retry),
            ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
        ],
      ),
    );
  }

  Future<String?> _pickCollection(BuildContext context, String initial) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final suggestions = collectionsOf(manager.history.entries);
    final controller = TextEditingController(text: initial);
    var draft = initial;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l.editCollection),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 40,
                decoration: InputDecoration(labelText: l.collectionName),
                onChanged: (value) => draft = value,
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in suggestions)
                      ActionChip(
                        label: Text(name),
                        onPressed: () {
                          controller.text = name;
                          setDialogState(() => draft = name);
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (saved != true) return null;
    return draft;
  }

  /// Edits the collection of one finished entry.
  Future<void> _editCollection(BuildContext context, HistoryEntry entry) async {
    final manager = TalosScope.of(context);
    final picked = await _pickCollection(context, entry.collection);
    if (picked == null || !mounted) return;
    await manager.history.setCollection(entry.id, picked);
  }

  /// Assigns one collection to every selected entry in a single write.
  Future<void> _assignCollectionToSelected(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    if (_selectedIds.isEmpty) return;
    final picked = await _pickCollection(context, '');
    if (picked == null || !context.mounted) return;
    final changed = await manager.history.setCollectionMany(
      _selectedIds,
      picked,
    );
    if (!context.mounted) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.collectionApplied(changed))));
  }

  /// Probes the stored URL again and opens Configure with fresh media info,
  /// so the user can change settings before re-downloading a finished item.
  Future<void> _downloadAgain(BuildContext context, HistoryEntry entry) async {
    if (entry.url.isEmpty) return;
    final manager = TalosScope.of(context);
    try {
      final probe = await manager.engine.probe(
        entry.url,
        transport: probeTransportFromSettings(manager.settings.value),
      );
      if (!context.mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ConfigureScreen(probe: probe)));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyError(context, error))));
    }
  }

  Future<void> _openEntry(
    BuildContext context,
    HistoryEntry entry,
    List<HistoryEntry> queue,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          entry: entry,
          queue: queue,
          heroTag: historyHeroTag(entry.id, source: 'downloads'),
        ),
      ),
    );
  }

  Future<void> _openWithSystem(String path) async {
    final l = AppLocalizations.of(context)!;
    if (Platform.isAndroid && path.startsWith('content://')) {
      final ok = await TalosStorageBridge.openUri(path);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.unknownError)));
      }
      return;
    }
    try {
      final result = await OpenFile.open(path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.unknownError)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.unknownError)));
      }
    }
  }
}
