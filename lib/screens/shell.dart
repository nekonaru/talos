import 'dart:async';
import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'diagnostics_screen.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'settings_screen.dart';
import '../app_scope.dart';
import '../core/app_events.dart';
import '../core/command_palette.dart';
import '../core/design_tokens.dart';
import '../core/desktop_tray.dart';
import '../core/download_manager.dart'
    show DownloadManager, parseUrlList, queueWidgetState;
import '../core/engine/models.dart' show TaskStatus;
import '../core/motion.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';

class TalosShell extends StatefulWidget {
  const TalosShell({super.key});

  @override
  State<TalosShell> createState() => _TalosShellState();
}

class _TalosShellState extends State<TalosShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  // Direction of the last tab change (+1 forward, -1 back) drives the
  // shared-axis slide. The IndexedStack itself is passed as the AnimatedBuilder
  // child, so page state (scroll, text fields) survives the transition.
  int _direction = 1;
  late final AnimationController _tabTransition = AnimationController(
    vsync: this,
    duration: TalosMotion.standard,
  )..value = 1;

  @override
  void initState() {
    super.initState();
    // Built once: IndexedStack rebuilds on every progress tick, and these
    // children must not be recreated each time.
    _pages = [
      const HomeScreen(),
      DownloadsScreen(onGoHome: () => _select(0)),
      const InsightsScreen(),
      const SettingsScreen(),
    ];
    talosTabRequest.addListener(_applyTabRequest);
    // Android home-screen widget: follow queue changes from here, where a
    // localized context is available. Throttled inside _pushWidgetState
    // because progress ticks arrive far more often than a widget redraw
    // is worth. Desktop builds skip the bridge call entirely.
    if (Platform.isAndroid) {
      TalosScope.read(context).addListener(_pushWidgetState);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _pushWidgetState(force: true),
      );
    }
  }

  DateTime? _lastWidgetPush;

  void _pushWidgetState({bool force = false}) {
    if (!mounted || !Platform.isAndroid) return;
    final now = DateTime.now();
    final last = _lastWidgetPush;
    if (!force && last != null && now.difference(last).inSeconds < 4) return;
    _lastWidgetPush = now;
    final manager = TalosScope.read(context);
    final state = queueWidgetState(manager.tasks);
    final l = AppLocalizations.of(context);
    final String status;
    if (state.hasRunning) {
      status = '${state.title} · ${state.percent}%';
    } else if (state.hasPaused || manager.settings.value.queuePaused) {
      status = l?.widgetPaused ?? 'Paused';
    } else if (state.queued > 0) {
      status = l?.widgetQueued(state.queued) ?? '${state.queued} queued';
    } else {
      status = l?.widgetIdle ?? '';
    }
    unawaited(
      TalosStorageBridge.updateQueueWidget(
        status: status,
        percent: state.percent,
        active: state.hasRunning || state.queued > 0,
      ),
    );
  }

  void _applyTabRequest() {
    final requested = talosTabRequest.value;
    if (requested == null || !mounted) return;
    // Consume the request so the same tab can be requested again later: a
    // ValueNotifier does not notify when the value is unchanged.
    talosTabRequest.value = null;
    _select(requested);
  }

  late final List<Widget> _pages;

  @override
  void dispose() {
    talosTabRequest.removeListener(_applyTabRequest);
    if (Platform.isAndroid) {
      TalosScope.read(context).removeListener(_pushWidgetState);
    }
    _tabTransition.dispose();
    super.dispose();
  }

  /// Desktop drag-and-drop: dropped text files are read as URL lists and
  /// queued with the global settings (video mode), like bulk import.
  /// Anything unreadable is skipped and reported in the summary counts.
  Future<void> _onDrop(DropDoneDetails details) async {
    if (!mounted) return;
    final manager = TalosScope.of(context);
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final urls = <String>{};
    for (final item in details.files) {
      if (item is DropItemDirectory) continue;
      final path = item.path;
      if (path.isEmpty) continue;
      if (item.path.contains('://')) {
        urls.addAll(parseUrlList(path));
        continue;
      }
      try {
        final text = await File(path).readAsString();
        urls.addAll(parseUrlList(text));
      } catch (_) {
        // Unreadable drops are skipped silently; the summary says why.
      }
    }
    if (urls.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidUrl)));
      return;
    }
    final list = urls.toList();
    final result = await manager.enqueueDiscoveredUrls(list, audio: false);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l.batchQueued(result.queued, list.length))),
    );
    if (result.failed > 0) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.importUrlsFailed(result.failed))),
      );
    }
  }

  Future<void> _openCommandPalette() async {
    final manager = TalosScope.read(context);
    final id = await showDialog<String>(
      context: context,
      builder: (context) => _CommandPaletteDialog(manager: manager),
    );
    if (id == null || !mounted) return;
    _executeCommand(id);
  }

  void _executeCommand(String id) {
    final manager = TalosScope.read(context);
    switch (id) {
      case 'home':
        _select(0);
      case 'downloads':
        _select(1);
      case 'insights':
        _select(2);
      case 'settings':
        _select(3);
      case 'diagnostics':
        unawaited(
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const DiagnosticsScreen())),
        );
      case 'toggleQueue':
        unawaited(manager.setQueuePaused(!manager.settings.value.queuePaused));
      case 'retryAll':
        for (final task in manager.tasks) {
          if (task.status == TaskStatus.failed ||
              task.status == TaskStatus.cancelled) {
            unawaited(manager.retry(task));
          }
        }
    }
  }

  void _select(int index) {
    if (!mounted) return;
    feedbackTap(TalosScope.read(context).settings.value.hapticsEnabled);
    if (index == _index) return;
    _direction = index > _index ? 1 : -1;
    setState(() => _index = index);
    if (motionEnabled(context)) {
      _tabTransition.forward(from: 0);
    } else {
      _tabTransition.value = 1;
    }
  }

  /// Shared-axis style transition for tab switches: a short directional
  /// slide with a fade and a subtle settle into place. The [pages] child
  /// is passed through untouched, so IndexedStack keeps every page's
  /// State alive across switches.
  Widget _animatedPages(Widget pages) {
    return AnimatedBuilder(
      animation: _tabTransition,
      child: pages,
      builder: (context, child) {
        final t = TalosMotion.emphasizedCurve.transform(_tabTransition.value);
        return Opacity(
          opacity: 0.35 + 0.65 * t,
          child: Transform.scale(
            // Ease slightly into place so the tab switch reads as a
            // settle instead of a hard cut.
            scale: 0.96 + 0.04 * t,
            child: Transform.translate(
              offset: Offset(
                TalosMotion.sharedAxisTravel * _direction * (1 - t),
                0,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }

  /// Downloads tab icon with a live count badge for active work
  /// (running, queued, or paused). Listens to the manager only around
  /// this icon, so progress ticks do not rebuild the whole shell.
  Widget _downloadsIcon(bool selected) {
    final manager = TalosScope.read(context);
    return ListenableBuilder(
      listenable: manager,
      builder: (context, _) {
        final active = manager.tasks
            .where(
              (t) =>
                  t.status == TaskStatus.running ||
                  t.status == TaskStatus.queued ||
                  t.status == TaskStatus.paused,
            )
            .length;
        return Badge(
          isLabelVisible: active > 0,
          label: Text(active > 99 ? '99+' : '$active'),
          // Small pop whenever the count changes; keyed by the count so
          // each change restarts the tween. Skipped under reduced motion.
          child: TweenAnimationBuilder<double>(
            key: ValueKey(active),
            tween: Tween(begin: 1.25, end: 1),
            duration: motionEnabled(context)
                ? TalosMotion.feedback
                : Duration.zero,
            curve: TalosMotion.emphasizedCurve,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Icon(selected ? Icons.download : Icons.download_outlined),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= TalosBreakpoints.expanded;
    final pages = _pages;

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.travel_explore_outlined),
        selectedIcon: const Icon(Icons.travel_explore),
        label: l.home,
      ),
      NavigationDestination(
        icon: _downloadsIcon(false),
        selectedIcon: _downloadsIcon(true),
        label: l.downloads,
      ),
      NavigationDestination(
        icon: const Icon(Icons.insights_outlined),
        selectedIcon: const Icon(Icons.insights),
        label: l.insights,
      ),
      NavigationDestination(
        icon: const Icon(Icons.tune_outlined),
        selectedIcon: const Icon(Icons.tune),
        label: l.settings,
      ),
    ];

    final scaffold = wide
        ? Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(Icons.travel_explore_outlined),
                      selectedIcon: const Icon(Icons.travel_explore),
                      label: Text(l.home),
                    ),
                    NavigationRailDestination(
                      icon: _downloadsIcon(false),
                      selectedIcon: _downloadsIcon(true),
                      label: Text(l.downloads),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.insights_outlined),
                      selectedIcon: const Icon(Icons.insights),
                      label: Text(l.insights),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.tune_outlined),
                      selectedIcon: const Icon(Icons.tune),
                      label: Text(l.settings),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _animatedPages(
                    IndexedStack(index: _index, children: pages),
                  ),
                ),
              ],
            ),
          )
        : Scaffold(
            body: _animatedPages(IndexedStack(index: _index, children: pages)),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: destinations,
            ),
          );

    final shortcuts = <ShortcutActivator, VoidCallback>{
      SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
          _select(0),
      SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
          _select(1),
      SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
          _select(2),
      SingleActivator(LogicalKeyboardKey.digit4, control: true): () =>
          _select(3),
      SingleActivator(LogicalKeyboardKey.digit1, meta: true): () => _select(0),
      SingleActivator(LogicalKeyboardKey.digit2, meta: true): () => _select(1),
      SingleActivator(LogicalKeyboardKey.digit3, meta: true): () => _select(2),
      SingleActivator(LogicalKeyboardKey.digit4, meta: true): () => _select(3),
      SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
          unawaited(_openCommandPalette()),
      SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
          unawaited(_openCommandPalette()),
    };

    final shortcutsWidget = CallbackShortcuts(
      bindings: shortcuts,
      child: scaffold,
    );
    if (!TalosDesktopTray.isDesktopPlatform) return shortcutsWidget;
    return DropTarget(onDragDone: _onDrop, child: shortcutsWidget);
  }
}

/// Global action search (Ctrl/Cmd+K). Typing filters the command list;
/// Enter or a tap runs the highlighted command and closes the dialog.
class _CommandPaletteDialog extends StatefulWidget {
  const _CommandPaletteDialog({required this.manager});

  final DownloadManager manager;

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final commands = filterTalosCommands(
      buildTalosCommands(
        l,
        queuePaused: widget.manager.settings.value.queuePaused,
      ),
      _query,
    );
    return AlertDialog(
      title: Text(l.commandPaletteTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: l.commandPaletteHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
              onSubmitted: (_) {
                if (commands.isNotEmpty) {
                  Navigator.of(context).pop(commands.first.id);
                }
              },
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final command in commands)
                    ListTile(
                      dense: true,
                      title: Text(command.label),
                      onTap: () => Navigator.of(context).pop(command.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}
