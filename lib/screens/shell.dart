import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'downloads_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'settings_screen.dart';
import '../app_scope.dart';
import '../core/app_events.dart';
import '../core/motion.dart';
import '../gen/app_localizations.dart';

class TalosShell extends StatefulWidget {
  const TalosShell({super.key});

  @override
  State<TalosShell> createState() => _TalosShellState();
}

class _TalosShellState extends State<TalosShell> {
  int _index = 0;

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
  }

  void _applyTabRequest() {
    final requested = talosTabRequest.value;
    if (requested == null || !mounted) return;
    // Consume the request so the same tab can be requested again later: a
    // ValueNotifier does not notify when the value is unchanged.
    talosTabRequest.value = null;
    if (requested == _index) return;
    setState(() => _index = requested);
  }

  late final List<Widget> _pages;

  @override
  void dispose() {
    talosTabRequest.removeListener(_applyTabRequest);
    super.dispose();
  }

  void _select(int index) {
    if (!mounted) return;
    feedbackTap(TalosScope.read(context).settings.value.hapticsEnabled);
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = _pages;

    final destinations = [
      NavigationDestination(icon: const Icon(Icons.travel_explore_outlined), selectedIcon: const Icon(Icons.travel_explore), label: l.home),
      NavigationDestination(icon: const Icon(Icons.download_outlined), selectedIcon: const Icon(Icons.download), label: l.downloads),
      NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: l.insights),
      NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: l.settings),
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
                    NavigationRailDestination(icon: const Icon(Icons.travel_explore_outlined), selectedIcon: const Icon(Icons.travel_explore), label: Text(l.home)),
                    NavigationRailDestination(icon: const Icon(Icons.download_outlined), selectedIcon: const Icon(Icons.download), label: Text(l.downloads)),
                    NavigationRailDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: Text(l.insights)),
                    NavigationRailDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: Text(l.settings)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: IndexedStack(index: _index, children: pages)),
              ],
            ),
          )
        : Scaffold(
            body: IndexedStack(index: _index, children: pages),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: destinations,
            ),
          );

    final shortcuts = <ShortcutActivator, VoidCallback>{
      SingleActivator(LogicalKeyboardKey.digit1, control: true): () => _select(0),
      SingleActivator(LogicalKeyboardKey.digit2, control: true): () => _select(1),
      SingleActivator(LogicalKeyboardKey.digit3, control: true): () => _select(2),
      SingleActivator(LogicalKeyboardKey.digit4, control: true): () => _select(3),
      SingleActivator(LogicalKeyboardKey.digit1, meta: true): () => _select(0),
      SingleActivator(LogicalKeyboardKey.digit2, meta: true): () => _select(1),
      SingleActivator(LogicalKeyboardKey.digit3, meta: true): () => _select(2),
      SingleActivator(LogicalKeyboardKey.digit4, meta: true): () => _select(3),
    };

    return CallbackShortcuts(bindings: shortcuts, child: scaffold);
  }
}
