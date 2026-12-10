import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/app_events.dart';
import '../core/app_info.dart';
import '../core/engine/models.dart';
import '../core/format.dart';
import '../core/history_store.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';
import 'configure_screen.dart';
import 'error_message.dart';
import 'player_screen.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/section_label.dart';
import '../widgets/undo_snackbar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _intentChannel = MethodChannel('id.nekonaru.talos/intent');

  final _urlController = TextEditingController();
  final _urlFocus = FocusNode();
  StreamSubscription<dynamic>? _intentSubscription;
  bool _busy = false;
  bool _settingUp = false;
  double _setupFraction = 0;
  String _setupPhase = '';
  String? _engineVersion;
  bool _engineReady = true;
  bool _permissionsOk = true;
  bool? _onWifi;
  bool? _isCharging;
  bool? _batteryLow;
  AppLifecycleListener? _lifecycleListener;
  bool _sharedUrlApplied = false;
  bool _showAllSaved = false;
  String _savedTagFilter = '';
  String _homeQuery = '';
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    _checkSharedIntent();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshEngine());
    WidgetsBinding.instance.addPostFrameCallback((_) => _detectClipboardUrl());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPermissions());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkStatus());
    // Permissions can be changed in system settings while the app is in the
    // background. Recheck on resume so granted access removes the reminder.
    _lifecycleListener = AppLifecycleListener(onResume: _checkPermissions);
  }

  Future<void> _checkStatus() async {
    if (!Platform.isAndroid) return;
    final wifi = await TalosStorageBridge.isOnWifi();
    final charging = await TalosStorageBridge.isCharging();
    final low = await TalosStorageBridge.isBatteryLow(20);
    if (!mounted) return;
    setState(() {
      _onWifi = wifi;
      _isCharging = charging;
      _batteryLow = low;
    });
  }

  Future<void> _checkPermissions() async {
    final status = await TalosStorageBridge.permissionStatus();
    if (!mounted || status.isEmpty) return;
    final allGranted = status.values.every((granted) => granted);
    if (allGranted != _permissionsOk) {
      setState(() => _permissionsOk = allGranted);
    }
  }

  Future<void> _detectClipboardUrl() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text == null || !mounted) return;
      // A shared link always wins over clipboard content, even when the
      // clipboard read resolves after the intent event has arrived.
      if (_sharedUrlApplied || _urlController.text.isNotEmpty) return;
      final matches = RegExp(r'https?://\S+')
          .allMatches(text)
          .map((m) => m.group(0)!)
          .where((u) => u.length > 10)
          .toList();
      if (matches.isEmpty || !mounted) return;
      setState(() {
        _urlController.text = matches.join('\n');
        _urlController.selection = TextSelection.collapsed(
          offset: _urlController.text.length,
        );
      });
    } catch (_) {
      // Clipboard is optional; silent fallback.
    }
  }

  List<String> _detectUrls(String text) {
    return RegExp(r'https?://\S+')
        .allMatches(text)
        .map((m) => trimUrlPunctuation(m.group(0)!))
        .where((u) => u.length > 10)
        .toList();
  }

  Future<void> _saveCurrentLink() async {
    final l = AppLocalizations.of(context)!;
    final store = TalosScope.of(context).savedLinks;
    final text = _urlController.text.trim();
    if (text.isEmpty || !mounted) return;
    if (store.contains(text)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.linkAlreadySaved)));
      return;
    }
    await store.add(text);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.linkSaved)));
  }

  /// Applies an Android app shortcut: search focuses the URL field,
  /// downloads switches tab, pause holds the queue.
  void _applyShortcut(String shortcut) {
    if (!mounted) return;
    switch (shortcut) {
      case 'search':
        _urlFocus.requestFocus();
      case 'downloads':
        talosTabRequest.value = 1;
      case 'pause':
        unawaited(TalosScope.read(context).setQueuePaused(true));
      case 'toggle_queue':
        final manager = TalosScope.read(context);
        unawaited(manager.setQueuePaused(!manager.settings.value.queuePaused));
    }
  }

  void _checkSharedIntent() {
    // Shared links only arrive on Android.
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Install the handler before the initial reads: a warm shortcut can be
      // delivered while they are awaited.
      _intentChannel.setMethodCallHandler((call) async {
        if (call.method == 'shortcut' && call.arguments is String) {
          _applyShortcut(call.arguments as String);
        }
      });
      String? shared;
      String? shortcut;
      try {
        shared = await _intentChannel.invokeMethod<String>(
          'getInitialPendingUrl',
        );
        shortcut = await _intentChannel.invokeMethod<String>(
          'getInitialShortcut',
        );
      } catch (_) {
        // Intent bridging is best effort; still subscribe for live shares.
      }
      if (!mounted) return;
      if (shortcut != null && shortcut.isNotEmpty) _applyShortcut(shortcut);
      if (shared != null && shared.isNotEmpty) {
        _sharedUrlApplied = true;
        _urlController.text = shared;
        _urlController.selection = TextSelection.collapsed(
          offset: shared.length,
        );
      }
      _intentSubscription = EventChannel('id.nekonaru.talos/intent/share')
          .receiveBroadcastStream()
          .listen((event) {
            if (event is String && event.isNotEmpty && mounted) {
              setState(() {
                _sharedUrlApplied = true;
                _urlController.text = event;
                _urlController.selection = TextSelection.collapsed(
                  offset: event.length,
                );
              });
            }
          }, onError: (_) {});
    });
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _lifecycleListener?.dispose();
    _intentSubscription?.cancel();
    if (Platform.isAndroid) _intentChannel.setMethodCallHandler(null);
    _urlFocus.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _refreshEngine() async {
    try {
      final status = await TalosScope.of(context).engine.status();
      if (!mounted) return;
      setState(() {
        _engineReady = status.ready;
        _engineVersion = status.version;
      });
    } catch (_) {
      if (mounted) setState(() => _engineReady = false);
    }
  }

  /// Wrapper for the banner button. Unlike fetch/batch, the banner has no
  /// surrounding try/catch, so errors must be surfaced here to avoid an
  /// unhandled async error (for example on iOS or a failed download).
  Future<void> _setupEngineFromBanner() async {
    try {
      await _setupEngine();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyError(context, error))));
    }
  }

  /// Sets up the engine and lets errors propagate so callers can show one
  /// friendly message instead of a raw error followed by a second one.
  Future<void> _setupEngine() async {
    setState(() => _settingUp = true);
    final manager = TalosScope.of(context);
    try {
      await manager.engine.ensureReady(
        onPhase: (phase, fraction) {
          if (!mounted) return;
          setState(() {
            _setupPhase = phase;
            _setupFraction = fraction;
          });
        },
      );
      await _refreshEngine();
    } finally {
      if (mounted) setState(() => _settingUp = false);
    }
  }

  Future<void> _paste() async {
    ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (_) {
      // Clipboard is best effort; a channel failure must not throw from onPressed.
      return;
    }
    if (!mounted) return;
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _urlController.text = text;
      _urlController.selection = TextSelection.collapsed(offset: text.length);
    }
  }

  Future<void> _saveAllLinks() async {
    final l = AppLocalizations.of(context)!;
    final urls = _detectUrls(_urlController.text);
    if (urls.isEmpty) return;
    final manager = TalosScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final added = await manager.savedLinks.addMany(urls);
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(SnackBar(content: Text(l.linksSaved(added))));
  }

  void _handleFetch() {
    final urls = _detectUrls(_urlController.text);
    if (urls.length > 1) {
      unawaited(_batchFetch());
    } else if (urls.length == 1) {
      // Pass the extracted URL so surrounding text or trailing punctuation
      // does not break the probe, matching the batch path.
      unawaited(_fetch(urls.first));
    } else {
      // The button is enabled for any non-empty text. Without feedback a
      // typed link without a scheme looks like a dead app.
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.invalidUrl)),
      );
    }
  }

  Future<void> _batchFetch({List<String>? sourceUrls}) async {
    // Saved links can be downloaded in bulk by passing their URLs explicitly;
    // otherwise use the URLs detected in the input field.
    final urls = sourceUrls ?? _detectUrls(_urlController.text);
    if (urls.length < 2 || _busy) return;
    // Claim the flow before the dialog: two quick taps would otherwise open
    // two dialogs and enqueue the same URLs twice.
    setState(() => _busy = true);
    final l = AppLocalizations.of(context)!;
    try {
      final mode = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(l.batchFetchTitle),
          children: [
            ListTile(
              leading: const Icon(Icons.movie_outlined),
              title: Text(l.batchFetchVideo),
              onTap: () => Navigator.of(dialogContext).pop('video'),
            ),
            ListTile(
              leading: const Icon(Icons.music_note_outlined),
              title: Text(l.batchFetchAudio),
              onTap: () => Navigator.of(dialogContext).pop('audio'),
            ),
          ],
        ),
      );
      if (mode == null || !mounted) return;
      final isAudio = mode == 'audio';
      final manager = TalosScope.of(context);
      final settings = manager.settings.value;
      // Ensure the engine is ready before probing. Errors are handled by the
      // outer catch so the user gets one clear message.
      if (!_engineReady) await _setupEngine();
      if (!mounted) return;
      final outputDir = isAudio
          ? (settings.audioFolder?.isNotEmpty == true
                ? settings.audioFolder!
                : manager.outputDirectory)
          : (settings.videoFolder?.isNotEmpty == true
                ? settings.videoFolder!
                : manager.outputDirectory);
      final support = await getApplicationSupportDirectory();
      final archivePath = settings.downloadArchive
          ? '${support.path}${Platform.pathSeparator}download_archive.txt'
          : '';
      var queued = 0;
      for (final url in urls) {
        try {
          final probe = await manager.engine.probe(url, proxy: settings.proxy);
          if (!mounted) return;
          await manager.enqueue(
            DownloadRequest(
              url: probe.webpageUrl,
              videoMode: !isAudio,
              outputDir: outputDir,
              maxHeight: isAudio
                  ? null
                  : (settings.defaultMaxHeight == 0
                        ? null
                        : settings.defaultMaxHeight),
              audioFormat: isAudio ? settings.defaultAudioFormat : 'mp3',
              audioBitrate: isAudio ? settings.defaultAudioBitrate : '192',
              embedSubtitles: settings.embedSubtitles,
              embedMetadata: settings.embedMetadata,
              includePlaylist: probe.isPlaylist,
              filenameTemplate: settings.filenameTemplate,
              // Batch downloads must honour the same transport settings as a
              // single download, otherwise a configured proxy or cookies file
              // is silently dropped and every queued item fails.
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
            ),
            title: probe.title,
            kind: isAudio ? HistoryKind.audio : HistoryKind.video,
            thumbnailUrl: probe.thumbnail,
          );
          queued++;
        } catch (_) {
          // Continue with the rest even if one URL fails.
        }
      }
      if (mounted && sourceUrls == null) setState(_urlController.clear);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.batchQueued(queued, urls.length))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyError(context, error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fetch(String url) async {
    if (url.isEmpty || _busy) return;
    setState(() => _busy = true);
    final manager = TalosScope.of(context);
    try {
      if (!_engineReady) await _setupEngine();
      if (!mounted) return;
      final probe = await manager.engine.probe(
        url,
        proxy: manager.settings.value.proxy,
      );
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ConfigureScreen(probe: probe)));
    } catch (error) {
      if (!mounted) return;
      final message = friendlyError(context, error);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFile(HistoryEntry entry) async {
    // Finished downloads open in the built-in player, queued with the full
    // finished history so next and previous have somewhere to go.
    final queue = TalosScope.of(context).history.entries.toList();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(entry: entry, queue: queue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final theme = Theme.of(context);
    final recent = manager.history.entries.take(4).toList();
    final savedTags = {
      for (final link in manager.savedLinks.entries)
        if (link.tag.isNotEmpty) link.tag,
    };
    // A filter whose tag no longer exists would hide every saved link with no
    // visible chip to clear it.
    final activeTagFilter = savedTags.contains(_savedTagFilter)
        ? _savedTagFilter
        : '';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
              children: [
                Text(
                  TalosInfo.appName.toUpperCase(),
                  style: theme.textTheme.displaySmall?.copyWith(
                    letterSpacing: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.tagline.toUpperCase(),
                  style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 2),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 2,
                  width: 56,
                  color: theme.colorScheme.primary,
                ),
                if (Platform.isAndroid &&
                    (_onWifi != null ||
                        _isCharging != null ||
                        _batteryLow != null))
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        if (_onWifi != null)
                          Semantics(
                            label: _onWifi! ? l.statusWifi : l.statusCellular,
                            child: Chip(
                              avatar: Icon(
                                _onWifi!
                                    ? Icons.wifi
                                    : Icons.signal_cellular_alt,
                                size: 16,
                              ),
                              label: Text(
                                _onWifi! ? l.statusWifi : l.statusCellular,
                              ),
                            ),
                          ),
                        if (_isCharging != null && _isCharging!)
                          Chip(
                            avatar: const Icon(Icons.power, size: 16),
                            label: Text(l.statusCharging),
                          ),
                        if (_batteryLow == true)
                          Chip(
                            avatar: const Icon(
                              Icons.battery_alert_outlined,
                              size: 16,
                            ),
                            label: Text(l.statusBatteryLow),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),
                if (!manager.settings.value.setupChecklistDone)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.checklist_outlined,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l.setupTitle,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: l.setupDismiss,
                                icon: const Icon(Icons.close),
                                onPressed: () => unawaited(
                                  manager.settings.mutate(
                                    (s) => s.copyWith(setupChecklistDone: true),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _SetupRow(
                            done: _permissionsOk,
                            label: l.setupPermissions,
                          ),
                          _SetupRow(done: _engineReady, label: l.setupEngine),
                          _SetupRow(
                            done: recent.isNotEmpty,
                            label: l.setupFirstDownload,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!manager.settings.value.setupChecklistDone)
                  const SizedBox(height: 16),
                if (!_engineReady)
                  _EngineBanner(
                    settingUp: _settingUp,
                    fraction: _setupFraction,
                    phase: _setupPhase,
                    unsupported:
                        Theme.of(context).platform == TargetPlatform.iOS,
                    onSetup: () => unawaited(_setupEngineFromBanner()),
                  ),
                if (!_engineReady) const SizedBox(height: 16),
                if (!_permissionsOk)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.permissionBanner,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () async {
                              await TalosStorageBridge.openAppSettings();
                              await _checkPermissions();
                            },
                            icon: const Icon(Icons.settings_outlined, size: 18),
                            label: Text(l.openSettings),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!_permissionsOk) const SizedBox(height: 16),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _urlController,
                  builder: (context, value, _) {
                    final url = value.text.trim();
                    final detected = _detectUrls(url);
                    final isBatch = detected.length > 1;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _urlController,
                          focusNode: _urlFocus,
                          keyboardType: TextInputType.url,
                          textInputAction: TextInputAction.go,
                          onSubmitted: (_) => _handleFetch(),
                          style: theme.textTheme.bodyLarge,
                          decoration: InputDecoration(
                            hintText: l.urlHint,
                            prefixIcon: const Icon(Icons.link),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (value.text.isNotEmpty)
                                  IconButton(
                                    tooltip: l.clear,
                                    icon: const Icon(Icons.close),
                                    onPressed: _urlController.clear,
                                  ),
                                IconButton(
                                  tooltip: l.paste,
                                  icon: const Icon(Icons.content_paste_rounded),
                                  onPressed: _paste,
                                ),
                                IconButton(
                                  tooltip: l.saveLink,
                                  icon: Icon(
                                    manager.savedLinks.contains(url)
                                        ? Icons.bookmark_added_rounded
                                        : Icons.bookmark_add_outlined,
                                  ),
                                  onPressed: detected.isEmpty
                                      ? null
                                      : _saveCurrentLink,
                                ),
                                if (isBatch)
                                  IconButton(
                                    tooltip: l.saveAllLinks,
                                    icon: const Icon(
                                      Icons.bookmark_add_outlined,
                                    ),
                                    onPressed: _saveAllLinks,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: (_busy || url.isEmpty)
                                ? null
                                : _handleFetch,
                            icon: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.south_east_rounded),
                            label: Text(
                              _busy
                                  ? l.fetching
                                  : (isBatch ? l.fetchAll : l.fetch),
                            ),
                          ),
                        ),
                        // Skeleton preview while the probe runs, so the wait
                        // shows the shape of the result instead of a bare button.
                        if (_busy) ...[
                          const SizedBox(height: 20),
                          const TalosSkeletonList(count: 3),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                TextField(
                  onChanged: (value) {
                    _searchDebounceTimer?.cancel();
                    _searchDebounceTimer = Timer(
                      const Duration(milliseconds: 150),
                      () {
                        if (mounted) {
                          setState(
                            () => _homeQuery = value.trim().toLowerCase(),
                          );
                        }
                      },
                    );
                  },
                  decoration: InputDecoration(
                    hintText: l.searchSavedAndRecent,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 20),
                if (recent.isNotEmpty && _homeQuery.isEmpty) ...[
                  SectionLabel(l.finished),
                  for (final entry in recent)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Hero(
                          tag: historyHeroTag(entry.id),
                          child: Icon(
                            entry.kind == HistoryKind.audio
                                ? Icons.music_note
                                : Icons.movie_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            formatDate(entry.dateMs),
                            formatBytes(entry.sizeBytes),
                          ].where((s) => s.isNotEmpty).join('  ·  '),
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.open_in_new, size: 18),
                        onTap: () => _openFile(entry),
                      ),
                    ),
                ],
                if (_homeQuery.isNotEmpty) ...[
                  SectionLabel(l.searchResults),
                  for (final entry
                      in manager.history.entries
                          .where(
                            (e) => e.title.toLowerCase().contains(_homeQuery),
                          )
                          .take(8))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history_toggle_off_outlined),
                      title: Text(entry.title, maxLines: 1),
                      onTap: () => _openFile(entry),
                    ),
                  for (final link
                      in manager.savedLinks.entries
                          .where(
                            (l) =>
                                l.text.toLowerCase().contains(_homeQuery) ||
                                l.tag.toLowerCase().contains(_homeQuery),
                          )
                          .take(8))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bookmark_outline),
                      title: Text(link.text, maxLines: 1),
                      onTap: () {
                        _urlController.text = link.text;
                        _handleFetch();
                      },
                    ),
                ],
                if (_homeQuery.isEmpty &&
                    manager.savedLinks.entries.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: SectionLabel(l.savedLinks)),
                      TextButton.icon(
                        onPressed: _busy
                            ? null
                            : () {
                                // Flatten every saved text through the same detector
                                // used by the input field, so multi-link saves keep
                                // all their URLs.
                                final urls = manager.savedLinks.entries
                                    .expand((link) => _detectUrls(link.text))
                                    .toList();
                                if (urls.isEmpty) return;
                                if (urls.length == 1) {
                                  unawaited(_fetch(urls.first));
                                } else {
                                  unawaited(_batchFetch(sourceUrls: urls));
                                }
                              },
                        icon: const Icon(
                          Icons.download_done_outlined,
                          size: 18,
                        ),
                        label: Text(l.downloadAllSaved),
                      ),
                    ],
                  ),
                  if (savedTags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final tag in savedTags)
                            FilterChip(
                              label: Semantics(
                                label: l.tagLabel(tag),
                                child: Text(tag),
                              ),
                              selected: activeTagFilter == tag,
                              onSelected: (selected) => setState(
                                () => _savedTagFilter = selected ? tag : '',
                              ),
                            ),
                        ],
                      ),
                    ),
                  Builder(
                    builder: (context) {
                      final links = activeTagFilter.isEmpty
                          ? manager.savedLinks.entries
                          : manager.savedLinks.entries
                                .where((link) => link.tag == activeTagFilter)
                                .toList();
                      // The list is nested in the page scroll view, so every
                      // row is built anyway. Show a short list by default and
                      // let the user expand it.
                      const previewCount = 6;
                      final visible = _showAllSaved
                          ? links
                          : links.take(previewCount).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: visible.length,
                            itemBuilder: (context, index) {
                              final link = visible[index];
                              Future<void> copyLink() async {
                                final messenger = ScaffoldMessenger.of(context);
                                await Clipboard.setData(
                                  ClipboardData(text: link.text),
                                );
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(content: Text(l.linkCopied)),
                                );
                              }

                              Future<void> editLink() async {
                                final messenger = ScaffoldMessenger.of(context);
                                final controller = TextEditingController(
                                  text: link.text,
                                );
                                final tagController = TextEditingController(
                                  text: link.tag,
                                );
                                try {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      title: Text(l.editSaved),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: controller,
                                            maxLines: 3,
                                            autofocus: true,
                                          ),
                                          const SizedBox(height: 8),
                                          TextField(
                                            controller: tagController,
                                            decoration: InputDecoration(
                                              labelText: l.savedLinkTag,
                                            ),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(dialogContext)
                                                  .pop(false),
                                          child: Text(l.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.of(dialogContext)
                                                  .pop(true),
                                          child: Text(l.save),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed != true ||
                                      controller.text.trim().isEmpty) {
                                    return;
                                  }
                                  await manager.savedLinks.update(
                                    link.id,
                                    controller.text,
                                    tag: tagController.text.trim(),
                                  );
                                  if (!mounted) return;
                                  setState(() {});
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(l.linkUpdated)),
                                  );
                                } finally {
                                  controller.dispose();
                                  tagController.dispose();
                                }
                              }

                              void openLink() {
                                final uri = Uri.tryParse(
                                  link.text.split(RegExp(r'\s+')).first,
                                );
                                if (uri != null && uri.hasScheme) {
                                  unawaited(launchUrl(uri));
                                }
                              }

                              Future<void> removeLink() async {
                                await manager.savedLinks.remove(link.id);
                                if (!mounted) return;
                                setState(() {});
                                showUndoSnackBar(
                                  this.context,
                                  message: l.linkRemoved,
                                  onUndo: () async {
                                    await manager.savedLinks.restore(link);
                                    if (!mounted) return;
                                    setState(() {});
                                  },
                                );
                              }

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: const Icon(Icons.bookmark_outlined),
                                  title: Text(
                                    link.text.split(RegExp(r'\s+')).first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    link.tag.isEmpty
                                        ? formatDate(link.dateMs)
                                        : '${link.tag} · ${formatDate(link.dateMs)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: l.fetchSaved,
                                        icon: const Icon(
                                          Icons.download_outlined,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          _urlController.text = link.text;
                                          _handleFetch();
                                        },
                                      ),
                                      // One menu instead of five buttons: the row stays
                                      // readable on narrow phones.
                                      PopupMenuButton<String>(
                                        tooltip: l.moreActions,
                                        icon: const Icon(
                                          Icons.more_vert,
                                          size: 20,
                                        ),
                                        onSelected: (value) {
                                          switch (value) {
                                            case 'copy':
                                              unawaited(copyLink());
                                            case 'edit':
                                              unawaited(editLink());
                                            case 'open':
                                              openLink();
                                            case 'remove':
                                              unawaited(removeLink());
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            value: 'copy',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.copy_all_outlined,
                                                ),
                                                const SizedBox(width: 12),
                                                Text(l.copy),
                                              ],
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                const Icon(Icons.edit_outlined),
                                                const SizedBox(width: 12),
                                                Text(l.editSaved),
                                              ],
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'open',
                                            child: Row(
                                              children: [
                                                const Icon(Icons.open_in_new),
                                                const SizedBox(width: 12),
                                                Text(l.openSaved),
                                              ],
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'remove',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.delete_outline,
                                                ),
                                                const SizedBox(width: 12),
                                                Text(l.removeSaved),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          if (links.length > previewCount)
                            TextButton(
                              onPressed: () => setState(
                                () => _showAllSaved = !_showAllSaved,
                              ),
                              child: Text(
                                _showAllSaved ? l.showLess : l.showAll,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
                if (_engineReady && _engineVersion != null) ...[
                  const SizedBox(height: 24),
                  Text(
                    'yt-dlp $_engineVersion',
                    style: theme.textTheme.bodySmall,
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

class _SetupRow extends StatelessWidget {
  const _SetupRow({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? theme.colorScheme.primary : theme.colorScheme.outline,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

class _EngineBanner extends StatelessWidget {
  const _EngineBanner({
    required this.settingUp,
    required this.fraction,
    required this.phase,
    required this.unsupported,
    required this.onSetup,
  });

  final bool settingUp;
  final double fraction;
  final String phase;
  final bool unsupported;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.build_circle_outlined,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unsupported ? l.engineUnsupportedIos : l.engineMissing,
                  style: theme.textTheme.bodyMedium,
                ),
                if (settingUp) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: phase == 'download' ? fraction : null,
                  ),
                ],
              ],
            ),
          ),
          if (!unsupported) ...[
            const SizedBox(width: 12),
            FilledButton.tonal(
              onPressed: settingUp ? null : onSetup,
              child: Text(settingUp ? l.updatingEngine : l.installEngine),
            ),
          ],
        ],
      ),
    );
  }
}
