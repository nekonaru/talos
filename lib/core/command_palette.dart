import '../gen/app_localizations.dart';

/// One global action offered by the command palette (Ctrl/Cmd+K).
/// [id] is the stable action key the shell switches on; [label] is the
/// already-localized display text used for both rendering and filtering.
class TalosCommand {
  const TalosCommand({required this.id, required this.label});

  final String id;
  final String label;
}

/// The full command list for the current queue state. Labels come from
/// the running localizations so the palette follows the in-app language.
List<TalosCommand> buildTalosCommands(
  AppLocalizations l, {
  required bool queuePaused,
}) {
  return [
    TalosCommand(id: 'home', label: l.home),
    TalosCommand(id: 'downloads', label: l.downloads),
    TalosCommand(id: 'insights', label: l.insights),
    TalosCommand(id: 'settings', label: l.settings),
    TalosCommand(id: 'diagnostics', label: l.diagnostics),
    TalosCommand(
      id: 'toggleQueue',
      label: queuePaused ? l.resumeQueue : l.pauseQueue,
    ),
    TalosCommand(id: 'retryAll', label: l.retryAll),
  ];
}

/// Case-insensitive substring filter over command labels. An empty query
/// returns every command in its original order.
List<TalosCommand> filterTalosCommands(
  List<TalosCommand> commands,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return commands;
  return [
    for (final command in commands)
      if (command.label.toLowerCase().contains(q)) command,
  ];
}
