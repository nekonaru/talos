import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/app_events.dart';
import '../core/app_info.dart';
import '../core/format.dart';
import '../core/design_tokens.dart';
import '../core/download_manager.dart'
    show probeTransportFromSettings, requestFromSettings;
import '../core/history_store.dart';
import '../core/motion.dart';
import '../core/saved_link_store.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';
import 'configure_screen.dart';
import 'error_message.dart';
import 'player_screen.dart';
import '../widgets/history_thumbnail.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/section_label.dart';
import '../widgets/undo_snackbar.dart';

/// Resolves a received link to the URL that belongs in the fetch field.
/// Plain http(s) links pass through unchanged. Talos deep links carry the
/// real target in the `url` query parameter (percent-encoded), for example
/// `talos://download?url=https%3A%2F%2Fexample.com%2Fwatch`.
/// A talos:// link without a usable target resolves to null so the raw
/// scheme is never pasted into the URL field.
String? deepLinkTargetUrl(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  if (!text.startsWith('talos://')) return text;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final target = uri.queryParameters['url'] ?? uri.queryParameters['u'];
  if (target == null || target.trim().isEmpty) return null;
  return target.trim();
}

/// Extracts every plausible http(s) URL from free text: surrounding prose
/// and trailing punctuation are dropped, anything without a host is
/// skipped. Used by the link stack so pasting a paragraph stacks only the
/// real links inside it.
List<String> extractLinkCandidates(String text) {
  final out = <String>[];
  for (final match in RegExp(r'https?://\S+').allMatches(text)) {
    final url = trimUrlPunctuation(match.group(0)!);
    if (url.length <= 10) continue;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) continue;
    out.add(url);
  }
  return out;
}

/// Appends every new URL found in [incomingText] to [existing], keeping
/// order and skipping exact duplicates. Returns a new list; the input is
/// never mutated.
List<String> mergeLinkStack(List<String> existing, String incomingText) {
  final out = [...existing];
  final seen = out.toSet();
  for (final url in extractLinkCandidates(incomingText)) {
    if (seen.add(url)) out.add(url);
  }
  return out;
}

/// Short human label for one stacked link chip: host plus the last path
/// segment, truncated so a long watch URL cannot stretch the row.
String linkStackLabel(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final tail = segments.isEmpty ? '' : ' / ${segments.last}';
  final full = '${uri.host}$tail';
  if (full.length <= 34) return full;
  return '${full.substring(0, 33)}…';
}

enum _BatchStatus { pending, probing, queued, failed }

/// One row of the batch progress sheet.
class _BatchItem {
  _BatchItem(this.url);

  final String url;
  String? title;
  _BatchStatus status = _BatchStatus.pending;
}

Widget _batchStatusIcon(BuildContext context, _BatchStatus status) {
  final theme = Theme.of(context);
  return switch (status) {
    _BatchStatus.pending => const Icon(Icons.hourglass_empty),
    _BatchStatus.probing => const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    ),
    _BatchStatus.queued => Icon(
      Icons.check_circle_outline,
      color: TalosStatusColors.successFor(theme.brightness),
    ),
    _BatchStatus.failed => Icon(
      Icons.error_outline,
      color: TalosStatusColors.errorFor(theme.brightness),
    ),
  };
}

String _batchStatusLabel(AppLocalizations l, _BatchStatus status) {
  return switch (status) {
    _BatchStatus.pending => l.batchWaiting,
    _BatchStatus.probing => l.fetching,
    _BatchStatus.queued => l.queued,
    _BatchStatus.failed => l.failed,
  };
}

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
  VoidCallback? _initialLinkListener;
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
  // Links the user stacked one by one. Session-only on purpose: the stack
  // is a staging area before Fetch, not another saved-links library.
  final List<String> _linkStack = [];
  // URLs found in the clipboard at launch, offered as a suggestion chip
  // instead of silently filling the field.
  List<String> _clipboardSuggestion = const [];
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
      setState(() => _clipboardSuggestion = matches);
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

  void _applyInitialLink(String initial) {
    if (!mounted) return;
    _sharedUrlApplied = true;
    _urlController.text = initial;
    _urlController.selection = TextSelection.collapsed(offset: initial.length);
  }

  void _checkSharedIntent() {
    // Desktop links (cold launch arguments and warm-start forwarding)
    // arrive through talosInitialLink; listen for both.
    if (!Platform.isAndroid) {
      void consume() {
        final initial = talosInitialLink.value;
        if (initial == null || initial.isEmpty) return;
        talosInitialLink.value = null;
        _applyInitialLink(initial);
      }

      talosInitialLink.addListener(consume);
      _initialLinkListener = consume;
      WidgetsBinding.instance.addPostFrameCallback((_) => consume());
      return;
    }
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
        final resolved = deepLinkTargetUrl(shared);
        if (resolved != null) {
          _sharedUrlApplied = true;
          _urlController.text = resolved;
          _urlController.selection = TextSelection.collapsed(
            offset: resolved.length,
          );
        }
      }
      _intentSubscription = EventChannel('id.nekonaru.talos/intent/share')
          .receiveBroadcastStream()
          .listen((event) {
            if (event is String && event.isNotEmpty && mounted) {
              final resolved = deepLinkTargetUrl(event);
              if (resolved == null) return;
              setState(() {
                _sharedUrlApplied = true;
                _urlController.text = resolved;
                _urlController.selection = TextSelection.collapsed(
                  offset: resolved.length,
                );
              });
            }
          }, onError: (_) {});
    });
  }

  @override
  void dispose() {
    final listener = _initialLinkListener;
    if (listener != null) talosInitialLink.removeListener(listener);
    _initialLinkListener = null;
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

  void _applyClipboardSuggestion() {
    final text = _clipboardSuggestion.join('\n');
    setState(() => _clipboardSuggestion = const []);
    _urlController.text = text;
    _urlController.selection = TextSelection.collapsed(offset: text.length);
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

  /// Moves every URL currently in the field into the stack. Duplicates are
  /// reported instead of stacked twice. The field clears so the next paste
  /// can be stacked right away.
  void _mergeFieldToStack() {
    final l = AppLocalizations.of(context)!;
    final merged = mergeLinkStack(_linkStack, _urlController.text);
    final messenger = ScaffoldMessenger.of(context);
    if (merged.length == _linkStack.length) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            extractLinkCandidates(_urlController.text).isEmpty
                ? l.invalidUrl
                : l.linkAlreadyInStack,
          ),
        ),
      );
      return;
    }
    setState(() {
      _linkStack
        ..clear()
        ..addAll(merged);
      _urlController.clear();
    });
    _urlFocus.requestFocus();
  }

  void _clearLinkStack() {
    setState(() => _linkStack.clear());
  }

  /// Saves every stacked link into Saved links, then empties the stack.
  Future<void> _saveStackLinks() async {
    final l = AppLocalizations.of(context)!;
    if (_linkStack.isEmpty) return;
    final manager = TalosScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final added = await manager.savedLinks.addMany(_linkStack);
    if (!mounted) return;
    setState(() => _linkStack.clear());
    messenger.showSnackBar(SnackBar(content: Text(l.linksSaved(added))));
  }

  /// Long-press Fetch: probe and queue right away with the global video
  /// defaults, skipping Configure entirely. Configure stays the path for
  /// per-download choices; this is the fast lane for "just download it".
  Future<void> _quickDownload() async {
    if (_busy) return;
    feedbackTapAt(context);
    final combined = mergeLinkStack(_linkStack, _urlController.text);
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    if (combined.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidUrl)));
      return;
    }
    setState(() => _busy = true);
    try {
      final manager = TalosScope.of(context);
      final result = await manager.enqueueDiscoveredUrls(
        combined,
        audio: false,
      );
      if (!mounted) return;
      if (result.queued > 0) {
        feedbackTapAt(context);
        setState(() {
          _linkStack.clear();
          _urlController.clear();
        });
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            combined.length == 1
                ? l.queued
                : l.batchQueued(result.queued, combined.length),
          ),
          action: result.queued > 0
              ? SnackBarAction(
                  label: l.viewDownloads,
                  onPressed: () => talosTabRequest.value = 1,
                )
              : null,
        ),
      );
      if (result.failed > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text(l.importUrlsFailed(result.failed))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _handleFetch() {
    feedbackTapAt(context);
    // A non-empty stack wins: Fetch queues the whole stack (plus anything
    // still typed in the field) through the batch path, one by one.
    if (_linkStack.isNotEmpty) {
      final combined = mergeLinkStack(_linkStack, _urlController.text);
      if (combined.length == 1) {
        final only = combined.single;
        setState(() {
          _linkStack.clear();
          _urlController.clear();
        });
        unawaited(_fetch(only));
      } else {
        unawaited(_batchFetch(sourceUrls: combined, fromStack: true));
      }
      return;
    }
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

  Future<void> _batchFetch({
    List<String>? sourceUrls,
    bool fromStack = false,
  }) async {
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
      // Live progress sheet: one row per URL so a long batch is visible
      // instead of a silent spinner ending in a bare count.
      final items = [for (final url in urls) _BatchItem(url)];
      var queued = 0;
      var sheetDone = false;
      StateSetter? setSheetState;
      void notifySheet() {
        try {
          setSheetState?.call(() {});
        } catch (_) {
          // The sheet is gone (app teardown); the loop keeps its count.
        }
      }

      final loopDone = Completer<void>();
      unawaited(() async {
        try {
          for (final item in items) {
            item.status = _BatchStatus.probing;
            notifySheet();
            try {
              final probe = await manager.engine.probe(
                item.url,
                transport: probeTransportFromSettings(settings),
              );
              item.title = probe.title;
              await manager.enqueue(
                requestFromSettings(
                  settings,
                  url: probe.webpageUrl,
                  audio: isAudio,
                  outputDir: outputDir,
                  archivePath: archivePath,
                  includePlaylist: probe.isPlaylist,
                ),
                title: probe.title,
                kind: isAudio ? HistoryKind.audio : HistoryKind.video,
                thumbnailUrl: probe.thumbnail,
              );
              item.status = _BatchStatus.queued;
              queued++;
            } catch (_) {
              // One bad link never blocks the rest of the batch.
              item.status = _BatchStatus.failed;
            }
            notifySheet();
          }
        } finally {
          sheetDone = true;
          notifySheet();
          if (!loopDone.isCompleted) loopDone.complete();
        }
      }());

      if (!mounted) {
        await loopDone.future;
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setState) {
            setSheetState = setState;
            final sheetL = AppLocalizations.of(context)!;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        sheetL.batchFetchTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      trailing: sheetDone
                          ? null
                          : const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in items)
                            ListTile(
                              dense: true,
                              leading: _batchStatusIcon(context, item.status),
                              title: Text(
                                item.title ?? linkStackLabel(item.url),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                linkStackLabel(item.url),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                _batchStatusLabel(sheetL, item.status),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: sheetDone
                          ? () => Navigator.of(sheetContext).pop()
                          : null,
                      child: Text(sheetL.close),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      await loopDone.future;
      if (mounted && sourceUrls == null) setState(_urlController.clear);
      // A completed stack download empties the staging area; cancelling
      // the mode dialog above returns earlier and keeps the stack intact.
      if (mounted && fromStack) {
        setState(() {
          _linkStack.clear();
          _urlController.clear();
        });
      }
      if (!mounted) return;
      if (queued > 0) feedbackTapAt(context);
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
        transport: probeTransportFromSettings(manager.settings.value),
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
        builder: (_) => PlayerScreen(
          entry: entry,
          queue: queue,
          heroTag: historyHeroTag(entry.id, source: 'home'),
        ),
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
    // Unified search matches history like the Finished search does
    // (title, URL, uploader) and saved links by text or tag. Computed
    // once so the empty state can tell when nothing matched.
    final historyMatches = _homeQuery.isEmpty
        ? const <HistoryEntry>[]
        : manager.history.entries
              .where(
                (e) =>
                    e.title.toLowerCase().contains(_homeQuery) ||
                    e.url.toLowerCase().contains(_homeQuery) ||
                    (e.uploader ?? '').toLowerCase().contains(_homeQuery),
              )
              .take(8)
              .toList();
    final linkMatches = _homeQuery.isEmpty
        ? const <SavedLink>[]
        : manager.savedLinks.entries
              .where(
                (link) =>
                    link.text.toLowerCase().contains(_homeQuery) ||
                    link.tag.toLowerCase().contains(_homeQuery),
              )
              .take(8)
              .toList();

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
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: TalosSpacing.sm),
                Text(
                  l.tagline.toUpperCase(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: TalosSpacing.lg),
                Container(
                  height: 4,
                  width: 56,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(TalosRadius.button / 2),
                  ),
                ),
                if (Platform.isAndroid &&
                    (_onWifi != null ||
                        _isCharging != null ||
                        _batteryLow != null))
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
                        if (_clipboardSuggestion.isNotEmpty && url.isEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ActionChip(
                                    avatar: const Icon(
                                      Icons.content_paste_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l.clipboardSuggestion(
                                        _clipboardSuggestion.length,
                                      ),
                                    ),
                                    onPressed: _applyClipboardSuggestion,
                                  ),
                                ),
                                IconButton(
                                  tooltip: l.close,
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(
                                    () => _clipboardSuggestion = const [],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        TextField(
                          controller: _urlController,
                          focusNode: _urlFocus,
                          keyboardType: TextInputType.url,
                          textInputAction: TextInputAction.go,
                          // Pasting several lines stacks every link at
                          // once instead of leaving a wall of text to
                          // parse at Fetch time.
                          onChanged: (value) {
                            if (value.contains('\n')) {
                              _mergeFieldToStack();
                            }
                          },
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
                                  tooltip: l.addLinksToStack,
                                  icon: const Icon(Icons.add_link),
                                  onPressed: detected.isEmpty
                                      ? null
                                      : _mergeFieldToStack,
                                ),
                                IconButton(
                                  tooltip: l.paste,
                                  icon: const Icon(Icons.content_paste_rounded),
                                  onPressed: _paste,
                                ),
                                IconButton(
                                  tooltip: _linkStack.isNotEmpty
                                      ? l.saveAllLinks
                                      : l.saveLink,
                                  icon: Icon(
                                    manager.savedLinks.contains(url)
                                        ? Icons.bookmark_added_rounded
                                        : Icons.bookmark_add_outlined,
                                  ),
                                  onPressed: _linkStack.isNotEmpty
                                      ? _saveStackLinks
                                      : (detected.isEmpty
                                            ? null
                                            : _saveCurrentLink),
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
                        if (_linkStack.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              // Delete by value, not by captured index:
                              // the list can change between build and tap,
                              // and the wrong chip (or a RangeError) would
                              // be the result of removing by position.
                              for (final (index, link) in _linkStack.indexed)
                                InputChip(
                                  avatar: Text('${index + 1}'),
                                  label: Text(linkStackLabel(link)),
                                  onDeleted: _busy
                                      ? null
                                      : () => setState(
                                          () => _linkStack.remove(link),
                                        ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                l.linksReady(_linkStack.length),
                                style: theme.textTheme.bodySmall,
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _busy ? null : _clearLinkStack,
                                child: Text(l.clearLinkStack),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 56,
                          child: FilledButton.icon(
                            onPressed:
                                (_busy || (url.isEmpty && _linkStack.isEmpty))
                                ? null
                                : _handleFetch,
                            onLongPress:
                                (_busy || (url.isEmpty && _linkStack.isEmpty))
                                ? null
                                : () => unawaited(_quickDownload()),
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
                                  : (_linkStack.isNotEmpty || isBatch
                                        ? l.fetchAll
                                        : l.fetch),
                            ),
                          ),
                        ),
                        if (!_busy && (url.isNotEmpty || _linkStack.isNotEmpty))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              l.quickDownloadHint,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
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
                  Row(
                    children: [
                      Expanded(child: SectionLabel(l.finished)),
                      TextButton(
                        onPressed: () => talosTabRequest.value = 1,
                        child: Text(l.seeAll),
                      ),
                    ],
                  ),
                  for (final entry in recent)
                    Dismissible(
                      key: ValueKey('recent-${entry.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(TalosRadius.card),
                        ),
                        child: Icon(
                          Icons.playlist_remove,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onDismissed: (_) {
                        unawaited(manager.history.remove(entry.id));
                        showUndoSnackBar(
                          this.context,
                          message: l.entryRemoved,
                          onUndo: () => manager.history.restore(entry),
                        );
                      },
                      // Entrance matches Downloads/Finished. The
                      // Dismissible key keeps the element (and its
                      // finished entrance) stable across rebuilds.
                      child: TalosStaggerItem(
                        index: recent.indexOf(entry),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Hero(
                              tag: historyHeroTag(entry.id, source: 'home'),
                              child: HistoryThumbnail(entry: entry),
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
                            trailing: const Icon(Icons.chevron_right, size: 18),
                            onTap: () => _openFile(entry),
                          ),
                        ),
                      ),
                    ),
                ],
                if (_homeQuery.isNotEmpty) ...[
                  SectionLabel(l.searchResults),
                  if (historyMatches.isEmpty && linkMatches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_off_outlined,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l.homeSearchNoResults,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final entry in historyMatches)
                    Card(
                      margin: const EdgeInsets.only(bottom: TalosSpacing.sm),
                      child: ListTile(
                        leading: const Icon(Icons.history_toggle_off_outlined),
                        title: Text(entry.title, maxLines: 1),
                        onTap: () => _openFile(entry),
                      ),
                    ),
                  for (final link in linkMatches)
                    Card(
                      margin: const EdgeInsets.only(bottom: TalosSpacing.sm),
                      child: ListTile(
                        leading: const Icon(Icons.bookmark_outline),
                        title: Text(link.text, maxLines: 1),
                        onTap: () {
                          _urlController.text = link.text;
                          _handleFetch();
                        },
                      ),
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
                        runSpacing: 8,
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
                                            case 'up':
                                              unawaited(
                                                manager.savedLinks.move(
                                                  link.id,
                                                  -1,
                                                ),
                                              );
                                            case 'down':
                                              unawaited(
                                                manager.savedLinks.move(
                                                  link.id,
                                                  1,
                                                ),
                                              );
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
                                                const Icon(
                                                  Icons.arrow_downward,
                                                ),
                                                const SizedBox(width: 12),
                                                Text(l.moveDown),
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
        borderRadius: BorderRadius.circular(TalosRadius.input),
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
                  Semantics(
                    label: l.updatingEngine,
                    value: phase == 'download'
                        ? '${(fraction.clamp(0.0, 1.0) * 100).round()}%'
                        : null,
                    child: ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: phase == 'download' ? fraction : null,
                      ),
                    ),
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
