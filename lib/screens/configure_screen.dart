import 'dart:async';
import 'dart:io';

import '../widgets/section_label.dart';
import '../widgets/undo_snackbar.dart';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'format_selection_screen.dart';
import 'error_message.dart';
import '../app_scope.dart';
import '../core/engine/models.dart';
import '../core/playlist_filter.dart';
import '../core/folder_rules.dart';
import '../core/playlist_export.dart';
import '../core/format.dart';
import '../core/app_events.dart';
import '../core/history_store.dart';
import '../core/motion.dart';
import '../core/preset_store.dart';
import '../gen/app_localizations.dart';

const _videoHeights = [0, 2160, 1440, 1080, 720, 480, 360];
const _audioFormats = ['mp3', 'm4a', 'opus', 'flac', 'best'];
const _audioBitrates = ['128', '192', '256', '320'];

class ConfigureScreen extends StatefulWidget {
  const ConfigureScreen({super.key, required this.probe});

  final MediaProbe probe;

  @override
  State<ConfigureScreen> createState() => _ConfigureScreenState();
}

class _ConfigureScreenState extends State<ConfigureScreen> {
  bool _videoMode = true;
  late int _maxHeight;
  late String _audioFormat;
  late String _audioBitrate;
  late bool _embedSubtitles;
  late String _subtitleLanguage;
  late bool _embedMetadata;
  late Set<int> _selected;
  String? _formatSelector;
  String? _selectedPresetId;
  bool? _engineReady;
  late String _rateLimit;
  late String _proxy;
  late String _customHeaders;
  String _playlistOrder = 'normal';
  int? _scheduledAtMs;
  bool _submitting = false;
  late final TextEditingController _fileNameController;
  late final TextEditingController _rateController;
  late final TextEditingController _proxyController;
  late final TextEditingController _headersController;

  @override
  void initState() {
    super.initState();
    final settings = TalosScope.read(context).settings.value;
    _maxHeight = settings.defaultMaxHeight;
    _audioFormat = settings.defaultAudioFormat;
    _audioBitrate = settings.defaultAudioBitrate;
    _embedSubtitles = settings.embedSubtitles;
    _subtitleLanguage = settings.subtitleLanguage;
    _embedMetadata = settings.embedMetadata;
    // A preset tied to this site wins over the global defaults.
    final autoPreset = presetForUrl(
      TalosScope.read(context).presets.entries,
      widget.probe.webpageUrl,
    );
    if (autoPreset != null) {
      _videoMode = autoPreset.videoMode;
      _maxHeight = autoPreset.maxHeight;
      _audioFormat = autoPreset.audioFormat;
      _audioBitrate = autoPreset.audioBitrate;
      _embedSubtitles = autoPreset.embedSubtitles;
      _embedMetadata = autoPreset.embedMetadata;
      _formatSelector = autoPreset.formatSelector;
      _selectedPresetId = autoPreset.id;
    }
    _selected = {for (final entry in widget.probe.entries) entry.index};
    _rateLimit = settings.rateLimit;
    _proxy = settings.proxy;
    _customHeaders = settings.customHeaders;
    _fileNameController = TextEditingController();
    _rateController = TextEditingController(text: _rateLimit);
    _proxyController = TextEditingController(text: _proxy);
    _headersController = TextEditingController(text: _customHeaders);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkEngine());
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    _rateController.dispose();
    _proxyController.dispose();
    _headersController.dispose();
    super.dispose();
  }

  Future<void> _checkEngine() async {
    bool ready;
    try {
      ready = (await TalosScope.of(context).engine.status()).ready;
    } catch (_) {
      // A channel failure must not leave Download disabled forever with no
      // explanation. Treat it as unavailable and keep the retry path open.
      ready = false;
    }
    if (mounted) setState(() => _engineReady = ready);
  }

  Future<void> _filterPlaylist(List<PlaylistEntry> entries) async {
    final l = AppLocalizations.of(context)!;
    var minText = '';
    var maxText = '';
    var query = '';
    final applied = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.filterPlaylist),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.filterMinMinutes),
              onChanged: (value) => minText = value,
            ),
            const SizedBox(height: 8),
            TextFormField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.filterMaxMinutes),
              onChanged: (value) => maxText = value,
            ),
            const SizedBox(height: 8),
            TextFormField(
              decoration: InputDecoration(labelText: l.filterTitleContains),
              onChanged: (value) => query = value,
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
            child: Text(l.filterApply),
          ),
        ],
      ),
    );
    if (applied != true) return;
    final min = int.tryParse(minText.trim());
    final max = int.tryParse(maxText.trim());
    final matches = filterPlaylistEntries(
      entries,
      minSeconds: min == null ? null : min * 60,
      maxSeconds: max == null ? null : max * 60,
      query: query,
    );
    if (!mounted) return;
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.filterNoMatches)));
      return;
    }
    setState(() => _selected = {for (final entry in matches) entry.index});
  }

  Future<void> _savePreset() async {
    final l = AppLocalizations.of(context)!;
    final store = TalosScope.read(context).presets;
    final nameController = TextEditingController();
    final siteController = TextEditingController();
    var siteDraft = '';
    final name =
        await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l.savePreset),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l.presetName),
                  onSubmitted: (value) =>
                      Navigator.of(dialogContext).pop(value.trim()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: siteController,
                  decoration: InputDecoration(
                    labelText: l.presetSitePattern,
                    hintText: 'youtube.com',
                  ),
                  onChanged: (value) => siteDraft = value,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(nameController.text.trim()),
                child: Text(l.save),
              ),
            ],
          ),
        ).whenComplete(() {
          nameController.dispose();
          siteController.dispose();
        });
    if (name == null || name.isEmpty || !mounted) return;
    final sitePattern = siteDraft.trim();
    final preset = DownloadPreset(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(16),
      name: name,
      videoMode: _videoMode,
      maxHeight: _maxHeight,
      audioFormat: _audioFormat,
      audioBitrate: _audioBitrate,
      embedSubtitles: _embedSubtitles,
      embedMetadata: _embedMetadata,
      formatSelector: _formatSelector,
      sitePattern: sitePattern,
    );
    await store.add(preset);
    if (!mounted) return;
    setState(() => _selectedPresetId = preset.id);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.presetSaved)));
  }

  Future<void> _deletePreset() async {
    final l = AppLocalizations.of(context)!;
    final id = _selectedPresetId;
    if (id == null) return;
    final store = TalosScope.read(context).presets;
    // Capture the preset so Undo can restore it exactly.
    final preset = store.entries.where((p) => p.id == id).firstOrNull;
    await store.remove(id);
    if (!mounted) return;
    setState(() => _selectedPresetId = null);
    if (preset == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.presetDeleted)));
      return;
    }
    showUndoSnackBar(
      context,
      message: l.presetDeleted,
      onUndo: () async {
        await store.add(preset);
        if (!mounted) return;
        setState(() => _selectedPresetId = preset.id);
      },
    );
  }

  String _autoLabel() {
    final l = AppLocalizations.of(context)!;
    final rec = widget.probe.formats.where((f) => f.recommended).toList();
    if (rec.isEmpty) return l.formatAuto;
    final video = rec.firstWhere(
      (f) => f.vcodec != 'none' && f.vcodec != 'images',
      orElse: () => rec.first,
    );
    final label = video.resolution ?? video.note;
    final codec = (video.vcodec ?? '').split('.').first.toUpperCase();
    final ext = video.ext.toUpperCase();
    final parts = [
      label,
      ext,
      codec,
    ].where((part) => part.trim().isNotEmpty).toList();
    if (parts.isEmpty) return l.formatAuto;
    return '${l.formatAuto} (${parts.join(' ')})';
  }

  Future<void> _startDownload() async {
    // Guard against a double tap enqueuing the same download twice.
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await _enqueueDownload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyError(context, error))));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _enqueueDownload() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final settings = manager.settings.value;

    String? items;
    if (widget.probe.isPlaylist && widget.probe.entries.isNotEmpty) {
      final indices = (_selected.toList()..sort());
      // Always send an explicit list for playlists so only the chosen entries
      // download. The order is applied by yt-dlp flags: --playlist-items is a
      // filter and ignores the order of the list itself.
      items = indices.join(',');
    }

    final outputDir = _videoMode
        ? (settings.videoFolder?.isNotEmpty == true
              ? settings.videoFolder!
              : manager.outputDirectory)
        : (settings.audioFolder?.isNotEmpty == true
              ? settings.audioFolder!
              : manager.outputDirectory);

    final requestedName = _fileNameController.text.trim();
    final request = DownloadRequest(
      url: widget.probe.webpageUrl,
      videoMode: _videoMode,
      outputDir: outputDir,
      maxHeight: _videoMode ? (_maxHeight == 0 ? null : _maxHeight) : null,
      audioFormat: _audioFormat,
      audioBitrate: _audioBitrate,
      embedSubtitles: _videoMode && _embedSubtitles,
      embedMetadata: _embedMetadata,
      // A single fixed name cannot be used for a playlist: yt-dlp would write
      // every entry to the same path. Fold the typed name into an indexed
      // template so it still takes effect, or fall back to the global template.
      filenameTemplate: widget.probe.isPlaylist && requestedName.isNotEmpty
          ? '$requestedName %(playlist_index)s.%(ext)s'
          : settings.filenameTemplate,
      outputFilename: requestedName.isNotEmpty && !widget.probe.isPlaylist
          ? requestedName
          : null,
      proxy: _proxyController.text.trim(),
      rateLimit: _rateController.text.trim(),
      useAria2: settings.useAria2,
      concurrentFragments: settings.concurrentFragments,
      playlistItems: items,
      playlistOrder: _playlistOrder,
      includePlaylist: widget.probe.isPlaylist,
      ffmpegPath: settings.ffmpegPath,
      sponsorBlockCategories: settings.sponsorBlockEnabled
          ? settings.sponsorBlockCategories
          : '',
      cookiesPath: settings.cookiesPath,
      subtitleLanguage: _subtitleLanguage,
      formatSelector: _formatSelector ?? '',
      restrictFilenames: settings.restrictFilenames,
      downloadArchive: settings.downloadArchive
          ? '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}download_archive.txt'
          : '',
      cropArtwork: settings.cropArtwork,
      subtitleFormat: settings.subtitleFormat,
      clipStartSeconds: settings.clipStartSeconds,
      clipEndSeconds: settings.clipEndSeconds,
      forceIpv4: settings.forceIpv4,
      remuxContainer: settings.remuxContainer,
      maxFilesize: settings.maxFilesize,
      userAgent: settings.userAgent,
      customHeaders: _headersController.text,
      scheduledAtMs: _scheduledAtMs,
      formatSort: settings.formatSort,
      downloadSubtitles: settings.downloadSubtitles,
      autoSubtitle: settings.autoSubtitle,
      keepSubtitles: settings.keepSubtitles,
    );

    await manager.enqueue(
      request,
      title: widget.probe.title,
      kind: _videoMode ? HistoryKind.video : HistoryKind.audio,
      thumbnailUrl: widget.probe.thumbnail,
    );

    if (!mounted) return;
    feedbackTapAt(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    navigator.maybePop();
    // Show on the previous route's messenger after the pop completes, so the
    // confirmation is not lost with this screen's disappearing Scaffold.
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.queued),
        action: SnackBarAction(
          label: l.viewDownloads,
          onPressed: () => talosTabRequest.value = 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final probe = widget.probe;
    final entries = probe.entries;

    final downloadCount = probe.isPlaylist && entries.isNotEmpty
        ? _selected.length
        : 1;
    final canDownload = _engineReady == true && downloadCount > 0;
    final presets = TalosScope.of(context).presets;

    final summary = _videoMode
        ? '${l.modeVideo} · ${_maxHeight == 0 ? l.formatAuto : '${_maxHeight}p'}'
        : '${l.modeAudio} · ${_audioFormat.toUpperCase()}';

    return Scaffold(
      appBar: AppBar(title: Text(l.configureTitle)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: canDownload && !_submitting
                        ? _startDownload
                        : null,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      probe.isPlaylist && entries.isNotEmpty
                          ? '${l.download} ($downloadCount)'
                          : l.download,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              children: [
                _MediaCard(probe: probe),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bookmarks_outlined, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            underline: const SizedBox(),
                            hint: Text(l.presets),
                            value: _selectedPresetId,
                            items: [
                              for (final preset in presets.entries)
                                DropdownMenuItem<String>(
                                  value: preset.id,
                                  child: Text(
                                    preset.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) {
                              if (id == null) return;
                              final matches = presets.entries
                                  .where((p) => p.id == id)
                                  .toList();
                              if (matches.isEmpty) return;
                              final preset = matches.first;
                              setState(() {
                                _videoMode = preset.videoMode;
                                _maxHeight = preset.maxHeight;
                                _audioFormat = preset.audioFormat;
                                _audioBitrate = preset.audioBitrate;
                                _embedSubtitles = preset.embedSubtitles;
                                _embedMetadata = preset.embedMetadata;
                                _formatSelector = preset.formatSelector;
                                _selectedPresetId = id;
                              });
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: l.savePreset,
                          icon: const Icon(Icons.add),
                          onPressed: _savePreset,
                        ),
                        if (_selectedPresetId != null)
                          IconButton(
                            tooltip: l.deletePreset,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: _deletePreset,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _fileNameController,
                  decoration: InputDecoration(
                    hintText: l.outputFileNameHint,
                    labelText: l.outputFileName,
                    prefixIcon: const Icon(Icons.edit_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  leading: const Icon(Icons.tune_outlined),
                  title: Text(l.advancedOptions),
                  subtitle: Text(l.advancedOptionsHint),
                  children: [
                    TextField(
                      controller: _rateController,
                      decoration: InputDecoration(
                        labelText: l.rateLimit,
                        hintText: l.rateLimitHint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _proxyController,
                      decoration: InputDecoration(
                        labelText: l.proxy,
                        hintText: l.proxyHint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _headersController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: l.customHeaders,
                        hintText: l.customHeadersHint,
                      ),
                    ),
                    if (widget.probe.isPlaylist &&
                        widget.probe.entries.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _playlistOrder,
                        decoration: InputDecoration(labelText: l.playlistOrder),
                        items: [
                          DropdownMenuItem(
                            value: 'normal',
                            child: Text(l.playlistOrderNormal),
                          ),
                          DropdownMenuItem(
                            value: 'reverse',
                            child: Text(l.playlistOrderReverse),
                          ),
                          DropdownMenuItem(
                            value: 'shuffle',
                            child: Text(l.playlistOrderShuffle),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _playlistOrder = value ?? 'normal'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.folder_special_outlined),
                      title: Text(l.matchedFolder),
                      subtitle: Text(
                        folderForUrl(
                              TalosScope.read(context)
                                  .settings
                                  .value
                                  .folderRules,
                              widget.probe.webpageUrl,
                            ) ??
                            l.noMatchedFolder,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_outlined),
                      title: Text(l.startAt),
                      subtitle: Text(
                        _scheduledAtMs == null
                            ? l.startAtHint
                            : DateTime.fromMillisecondsSinceEpoch(
                                _scheduledAtMs!,
                              ).toString(),
                      ),
                      trailing: _scheduledAtMs == null
                          ? null
                          : IconButton(
                              tooltip: l.clear,
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  setState(() => _scheduledAtMs = null),
                            ),
                      onTap: () async {
                        final now = DateTime.now();
                        final date = await showDatePicker(
                          context: context,
                          initialDate: now,
                          firstDate: now,
                          lastDate: now.add(const Duration(days: 365)),
                        );
                        if (date == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(now),
                        );
                        if (time == null || !context.mounted) return;
                        setState(() {
                          _scheduledAtMs = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          ).millisecondsSinceEpoch;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.movie_outlined),
                      label: Text(l.modeVideo),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.music_note_outlined),
                      label: Text(l.modeAudio),
                    ),
                  ],
                  selected: {_videoMode},
                  onSelectionChanged: (selection) => setState(() {
                    _videoMode = selection.first;
                    // A selector picked for one mode is invalid in the other:
                    // a video-only id would override the audio format choice.
                    _formatSelector = null;
                  }),
                ),
                if (probe.formats.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.tune),
                    title: Text(l.chooseFormats),
                    subtitle: Text(
                      _formatSelector == null ? _autoLabel() : _formatSelector!,
                    ),
                    onTap: () async {
                      final selected = await showModalBottomSheet<String?>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => SizedBox(
                          height: MediaQuery.of(context).size.height * 0.75,
                          child: FormatSelectionScreen(
                            probe: probe,
                            initialSelector: _formatSelector,
                          ),
                        ),
                      );
                      // A dismissed sheet returns null: keep the current
                      // choice instead of silently falling back to Auto.
                      if (!mounted || selected == null) return;
                      setState(
                        () => _formatSelector = selected.isEmpty
                            ? null
                            : selected,
                      );
                    },
                  ),
                const SizedBox(height: 12),
                if (_videoMode) ...[
                  SectionLabel(l.videoHeight),
                  DropdownButtonFormField<int>(
                    initialValue: _maxHeight,
                    decoration: const InputDecoration(),
                    items: [
                      for (final height in _videoHeights)
                        DropdownMenuItem(
                          value: height,
                          child: Text(
                            height == 0 ? l.qualityBest : '${height}p',
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _maxHeight = value ?? 0),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _embedSubtitles,
                    onChanged: (value) =>
                        setState(() => _embedSubtitles = value),
                    title: Text(l.subtitles),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (_embedSubtitles && probe.subtitleLangs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue:
                          probe.subtitleLangs.contains(_subtitleLanguage)
                          ? _subtitleLanguage
                          : probe.subtitleLangs.first,
                      decoration: InputDecoration(
                        labelText: l.subtitleLanguage,
                      ),
                      items: [
                        for (final lang in probe.subtitleLangs)
                          DropdownMenuItem(value: lang, child: Text(lang)),
                      ],
                      onChanged: (value) => setState(
                        () => _subtitleLanguage = value ?? _subtitleLanguage,
                      ),
                    ),
                  ],
                ] else ...[
                  SectionLabel(l.audioFormat),
                  DropdownButtonFormField<String>(
                    initialValue: _audioFormat,
                    decoration: const InputDecoration(),
                    items: [
                      for (final format in _audioFormats)
                        DropdownMenuItem(
                          value: format,
                          child: Text(format.toUpperCase()),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _audioFormat = value ?? 'mp3'),
                  ),
                  const SizedBox(height: 12),
                  SectionLabel(l.audioBitrate),
                  DropdownButtonFormField<String>(
                    initialValue: _audioBitrate,
                    decoration: const InputDecoration(),
                    items: [
                      for (final bitrate in _audioBitrates)
                        DropdownMenuItem(
                          value: bitrate,
                          child: Text('$bitrate kbps'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _audioBitrate = value ?? '192'),
                  ),
                ],
                SwitchListTile(
                  value: _embedMetadata,
                  onChanged: (value) => setState(() => _embedMetadata = value),
                  title: Text(l.metadata),
                  contentPadding: EdgeInsets.zero,
                ),
                if (probe.isPlaylist && entries.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l.playlistTitle} · ${l.playlistCount(entries.length)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 4,
                        children: [
                          TextButton(
                            onPressed: () => _filterPlaylist(entries),
                            child: Text(l.filterPlaylist),
                          ),
                          TextButton(
                            onPressed: () {
                              final m3u = buildM3u(widget.probe, _selected);
                              unawaited(
                                SharePlus.instance.share(
                                  ShareParams(
                                    text: m3u,
                                    subject: 'Talos playlist',
                                  ),
                                ),
                              );
                            },
                            child: Text(l.exportM3u),
                          ),
                          TextButton(
                            onPressed: () => showModalBottomSheet<void>(
                              context: context,
                              showDragHandle: true,
                              builder: (sheetContext) => ListView.builder(
                                shrinkWrap: true,
                                itemCount: entries.length,
                                itemBuilder: (_, index) {
                                  final entry = entries[index];
                                  return ListTile(
                                    leading: Text('${entry.index}'),
                                    title: Text(entry.title, maxLines: 2),
                                    subtitle: Text(
                                      entry.duration == null
                                          ? l.playlistUnknownDuration
                                          : formatDuration(entry.duration!),
                                    ),
                                  );
                                },
                              ),
                            ),
                            child: Text(l.playlistDetails),
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _selected = {
                                for (final e in entries) e.index,
                              },
                            ),
                            child: Text(l.selectAll),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _selected = {}),
                            child: Text(l.selectNone),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return CheckboxListTile(
                        key: ValueKey(entry.index),
                        value: _selected.contains(entry.index),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selected.add(entry.index);
                            } else {
                              _selected.remove(entry.index);
                            }
                          });
                        },
                        title: Text(
                          entry.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          formatDuration(entry.duration),
                          style: theme.textTheme.bodySmall,
                        ),
                        secondary: Text(
                          '${entry.index}',
                          style: theme.textTheme.bodySmall,
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_engineReady == false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.engineMissing,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          TextButton(
                            onPressed: _checkEngine,
                            child: Text(l.retry),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaCard extends StatelessWidget {
  const _MediaCard({required this.probe});

  final MediaProbe probe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 168,
            height: 104,
            child: probe.thumbnail != null
                ? Image.network(
                    probe.thumbnail!,
                    fit: BoxFit.cover,
                    // Decode at display size: the source thumbnail can be
                    // 1280 px wide for a 168 dp slot.
                    cacheWidth:
                        (168 *
                                (MediaQuery.maybeDevicePixelRatioOf(context) ??
                                    1))
                            .round(),
                    cacheHeight:
                        (104 *
                                (MediaQuery.maybeDevicePixelRatioOf(context) ??
                                    1))
                            .round(),
                    errorBuilder: (_, _, _) => Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.movie_outlined, size: 40),
                    ),
                  )
                : Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Icon(Icons.movie_outlined, size: 40),
                  ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    probe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (probe.uploader != null)
                        Text(probe.uploader!, style: theme.textTheme.bodySmall),
                      if (probe.duration != null)
                        Text(
                          formatDuration(probe.duration),
                          style: theme.textTheme.bodySmall,
                        ),
                      if (probe.isPlaylist)
                        Chip(
                          label: Text(
                            AppLocalizations.of(context)!.playlistTitle,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
