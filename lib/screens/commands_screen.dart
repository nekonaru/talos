import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../core/command_template_store.dart';
import '../core/design_tokens.dart';
import '../gen/app_localizations.dart';

class CommandsScreen extends StatefulWidget {
  const CommandsScreen({super.key});

  @override
  State<CommandsScreen> createState() => _CommandsScreenState();
}

class _CommandsScreenState extends State<CommandsScreen> {
  CommandTemplateStore? _store;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final store = await CommandTemplateStore.load();
      if (mounted) {
        setState(() {
          _store = store;
          _loadFailed = false;
        });
      }
    } catch (_) {
      // Without an error state a failed load shows an endless spinner.
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _editTemplate([CommandTemplate? existing]) async {
    final l = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final argsController = TextEditingController(text: existing?.args ?? '{url}');
    final result = await showDialog<CommandTemplate>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
        title: Text(existing == null ? l.addCommand : l.edit),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: l.commandName),
              onChanged: (_) => setDialogState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: argsController,
              decoration: InputDecoration(labelText: l.commandArgs, hintText: l.commandArgsHint),
              minLines: 2,
              maxLines: 4,
              onChanged: (_) => setDialogState(() {}),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          FilledButton(
            // Disabled instead of a silent no-op when a field is empty.
            onPressed: nameController.text.trim().isEmpty || argsController.text.trim().isEmpty
                ? null
                : () {
              final name = nameController.text.trim();
              final args = argsController.text.trim();
              Navigator.of(context).pop(CommandTemplate(
                id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toRadixString(16),
                name: name,
                args: args,
              ));
            },
            child: Text(l.save),
          ),
        ],
        ),
      ),
    ).whenComplete(() {
      nameController.dispose();
      argsController.dispose();
    });
    if (result == null || _store == null) return;
    if (existing == null) {
      await _store!.add(result);
    } else {
      await _store!.update(result);
    }
    if (mounted) setState(() {});
  }

  /// Asks before running a template restored from a backup: it was written
  /// elsewhere and may contain flags the user never chose.
  Future<bool?> _confirmUntrusted(CommandTemplate template) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.untrustedCommandTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.untrustedCommandBody, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(
              template.args,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
            child: Text(l.trustAndRun),
          ),
        ],
      ),
    );
  }

  Future<void> _runTemplate(CommandTemplate template) async {
    final l = AppLocalizations.of(context)!;
    if (!template.trusted) {
      final approved = await _confirmUntrusted(template);
      if (approved != true || !mounted) return;
      template = template.copyWith(trusted: true);
      await _store!.update(template);
      if (mounted) setState(() {});
    }
    String initialUrl = '';
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (text.startsWith('http://') || text.startsWith('https://')) {
        initialUrl = text;
      }
    } catch (_) {
      // Clipboard access is best effort.
    }
    if (!mounted) return;
    final controller = TextEditingController(text: initialUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(template.name),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(hintText: l.urlHint),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l.run)),
        ],
      ),
    ).whenComplete(controller.dispose);
    if (url == null || url.isEmpty || !mounted) return;
    await _showRunOutput(template, url);
  }

  Future<void> _showRunOutput(CommandTemplate template, String url) async {
    final manager = TalosScope.of(context);
    // Honour the configured custom-command output folder when set.
    final configuredDir = manager.settings.value.customCommandDirectory?.trim();
    final workingDir = configuredDir != null && configuredDir.isNotEmpty ? configuredDir : null;
    // Create the stream once. Subscribing inside the dialog builder caused a
    // rebuild loop: onDone cleared the subscription, the rebuild started a
    // new one, and the command ran forever.
    final stream = manager.engine.runCustomCommand(template.args, url, workingDir: workingDir);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _RunOutputDialog(
        template: template,
        stream: stream,
        // Android runs the command as one blocking native call, so it needs
        // an explicit cancel through the engine.
        onCancel: manager.engine.cancelCustomCommand,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final store = _store;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.commands),
        actions: [
          IconButton(
            tooltip: l.addCommand,
            icon: const Icon(Icons.add),
            // Nothing can be added until the store has loaded.
            onPressed: store == null ? null : _editTemplate,
          ),
        ],
      ),
      body: _loadFailed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.commandsLoadFailed, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _load,
                    child: Text(l.retry),
                  ),
                ],
              ),
            )
          : store == null
              ? const Center(child: CircularProgressIndicator())
              : store.templates.isEmpty
              ? Center(child: Text(l.commandsHint, style: theme.textTheme.bodyMedium))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  itemCount: store.templates.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final template = store.templates[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.terminal_outlined),
                        title: Text(template.name),
                        subtitle: Text(
                          template.args,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                        onTap: () => _editTemplate(template),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!template.trusted)
                              Tooltip(
                                message: l.untrustedCommandTitle,
                                child: const Icon(Icons.gpp_maybe_outlined),
                              ),
                            IconButton(
                              tooltip: l.run,
                              icon: const Icon(Icons.play_arrow_rounded),
                              onPressed: () => _runTemplate(template),
                            ),
                            IconButton(
                              tooltip: l.delete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: Text(template.name),
                                    content: Text(l.deleteCommandConfirm),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(dialogContext).pop(false),
                                        child: Text(l.cancel),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.of(dialogContext).pop(true),
                                        child: Text(l.delete),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true) return;
                                await store.remove(template.id);
                                if (mounted) setState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

/// Owns its subscription so the command starts exactly once and is cancelled
/// when the dialog closes. The log stays readable and Cancel is available for
/// long-running commands.
class _RunOutputDialog extends StatefulWidget {
  const _RunOutputDialog({
    required this.template,
    required this.stream,
    this.onCancel,
  });

  final CommandTemplate template;
  final Stream<String> stream;
  final Future<void> Function()? onCancel;

  @override
  State<_RunOutputDialog> createState() => _RunOutputDialogState();
}

class _RunOutputDialogState extends State<_RunOutputDialog> {
  // A verbose command can print thousands of lines. Keeping a bounded tail
  // protects memory and layout.
  static const _maxLines = 500;

  final lines = <String>[];
  StreamSubscription<String>? _subscription;
  bool _running = true;
  Timer? _updateTimer;

  void _addLine(String line) {
    lines.add(line);
    if (lines.length > _maxLines) {
      lines.removeRange(0, lines.length - _maxLines);
    }
  }

  // Coalesce bursts of lines into one rebuild.
  void _scheduleUpdate() {
    _updateTimer ??= Timer(const Duration(milliseconds: 100), () {
      _updateTimer = null;
      if (mounted) setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _subscription = widget.stream.listen(
      (line) {
        if (!mounted) return;
        _addLine(line);
        _scheduleUpdate();
      },
      onDone: () {
        _updateTimer?.cancel();
        _updateTimer = null;
        if (mounted) setState(() => _running = false);
      },
      onError: (Object error) {
        _updateTimer?.cancel();
        _updateTimer = null;
        if (mounted) {
          setState(() {
            _addLine(error.toString());
            _running = false;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    // The back gesture pops the dialog without going through _cancel, so the
    // native command must be stopped here too.
    if (_running) {
      final onCancel = widget.onCancel;
      if (onCancel != null) unawaited(onCancel());
    }
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _cancel() {
    // Tell the engine first: on Android the native call keeps running
    // otherwise. Cancelling the stream stops the output we display.
    final onCancel = widget.onCancel;
    if (onCancel != null) unawaited(onCancel());
    unawaited(_subscription?.cancel());
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.template.name),
      content: SizedBox(
        width: double.maxFinite,
        height: 320,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(TalosRadius.chip),
          ),
          padding: const EdgeInsets.all(12),
          child: lines.isEmpty
              ? Text(
                  l.logEmpty,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                )
              : ListView.builder(
                  reverse: true,
                  itemCount: lines.length,
                  itemBuilder: (context, index) => Text(
                    // reverse shows the newest line at the bottom.
                    lines[lines.length - 1 - index],
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
        ),
      ),
      actions: [
        if (_running)
          TextButton(onPressed: _cancel, child: Text(l.cancel)),
        if (_running)
          const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
        if (!_running)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.close),
          ),
      ],
    );
  }
}
