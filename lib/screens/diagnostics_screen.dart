import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../core/app_info.dart';
import '../core/crash_log.dart';
import '../core/engine/models.dart';
import '../core/redact.dart';
import '../gen/app_localizations.dart';
import '../widgets/section_label.dart';

/// Plain-text diagnostics summary for support reports: app version,
/// engine state, library size, and queue counts, one `Label: value` per
/// line in the user's locale. Pure so the exact copied text is testable.
String buildDiagnosticsSummary(
  AppLocalizations l, {
  required bool engineReady,
  required String? engineVersion,
  required String? ffmpegPath,
  required int historyTotal,
  required int running,
  required int queued,
  required int paused,
  required bool queuePaused,
  required bool wifiOnly,
}) {
  String row(String label, String value) => '$label: $value';
  return [
    'Talos ${TalosInfo.appVersion} (${TalosInfo.buildNumber})',
    row(l.engineStatus, engineReady ? l.engineReady : l.engineMissing),
    row(l.engineVersion, engineVersion ?? '-'),
    row(l.ffmpeg, ffmpegPath ?? '-'),
    row(l.historyCount, '$historyTotal'),
    row(l.queueCounts, l.queueCountsValue(running, queued, paused)),
    row(l.pauseQueue, queuePaused ? l.featureOn : l.featureOff),
    row(l.wifiOnly, wifiOnly ? l.featureOn : l.featureOff),
  ].join('\n');
}

/// Read-only view of engine and queue state, useful when a download behaves
/// unexpectedly. It never changes settings.
class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  EngineStatus? _status;
  String? _error;
  String _crashLog = '';
  // The FFmpeg actually used (configured, managed, or PATH), which the
  // engine status alone cannot know because it has no settings access.
  String? _ffmpegPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // A retry must not keep the previous result or error on screen. The first
    // call from initState has nothing to clear (and must not setState).
    if (_status != null || _error != null) {
      setState(() {
        _status = null;
        _error = null;
      });
    }
    try {
      final manager = TalosScope.read(context);
      final status = await manager.engine.status();
      final ffmpeg = await manager.engine.ffmpegPath(
        manager.settings.value.ffmpegPath,
      );
      // A stack trace can quote a URL with a token or a proxy password.
      final crashLog = redactSecrets(await CrashLog.read());
      if (mounted) {
        setState(() {
          _status = status;
          _ffmpegPath = ffmpeg;
          _crashLog = crashLog;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final manager = TalosScope.of(context);
    final settings = manager.settings.value;
    final status = _status;

    final runningCount = manager.tasks
        .where((t) => t.status == TaskStatus.running)
        .length;
    final queuedCount = manager.tasks
        .where((t) => t.status == TaskStatus.queued)
        .length;
    final pausedCount = manager.tasks
        .where((t) => t.status == TaskStatus.paused)
        .length;

    return Scaffold(
      appBar: AppBar(title: Text(l.diagnostics)),
      floatingActionButton: FloatingActionButton.small(
        onPressed: _load,
        tooltip: l.retry,
        child: const Icon(Icons.refresh),
      ),
      body: ListView(
        // Extra bottom room so the floating refresh button cannot cover the
        // Copy action in the last (crash-log) card when fully scrolled.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SectionLabel(l.sessionSummary),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(l.appVersion),
                  subtitle: Text(
                    'Talos ${TalosInfo.appVersion} (${TalosInfo.buildNumber})',
                  ),
                ),
                ListTile(
                  title: Text(l.historyCount),
                  subtitle: Text('${manager.history.entries.length}'),
                ),
                ListTile(
                  title: Text(l.queueCounts),
                  subtitle: Text(
                    l.queueCountsValue(runningCount, queuedCount, pausedCount),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.copy_outlined),
                      label: Text(l.copySummary),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text: buildDiagnosticsSummary(
                              l,
                              engineReady: status?.ready ?? false,
                              engineVersion: status?.version,
                              ffmpegPath:
                                  (status?.ffmpegPath?.isNotEmpty ?? false)
                                  ? status!.ffmpegPath
                                  : null,
                              historyTotal: manager.history.entries.length,
                              running: runningCount,
                              queued: queuedCount,
                              paused: pausedCount,
                              queuePaused: settings.queuePaused,
                              wifiOnly: settings.wifiOnly,
                            ),
                          ),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(l.copied)));
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionLabel(l.engine),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(l.engineStatus),
                  subtitle: Text(
                    status == null
                        ? (_error ?? l.checking)
                        : status.ready
                        ? l.engineReady
                        : l.engineMissing,
                  ),
                ),
                ListTile(
                  title: Text(l.engineVersion),
                  subtitle: Text(status?.version ?? '-'),
                ),
                ListTile(
                  title: Text(l.ffmpeg),
                  subtitle: Text(
                    (_ffmpegPath?.isEmpty ?? true)
                        ? l.engineMissing
                        : _ffmpegPath!,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionLabel(l.activeTasks),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(l.pauseQueue),
                  subtitle: Text(
                    settings.queuePaused ? l.featureOn : l.featureOff,
                  ),
                ),
                ListTile(
                  title: Text(l.wifiOnly),
                  subtitle: Text(
                    settings.wifiOnly ? l.featureOn : l.featureOff,
                  ),
                ),
                ListTile(
                  title: Text(l.batterySaver),
                  subtitle: Text(
                    settings.batterySaverEnabled ? l.featureOn : l.featureOff,
                  ),
                ),
                ListTile(
                  title: Text(l.quietHours),
                  subtitle: Text(
                    settings.quietHoursEnabled ? l.featureOn : l.featureOff,
                  ),
                ),
                // Task count changes with progress notifications, which the
                // scope no longer forwards, so listen here.
                ListenableBuilder(
                  listenable: manager,
                  builder: (context, _) => ListTile(
                    title: Text(l.pendingTasks),
                    subtitle: Text('${manager.tasks.length}'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionLabel(l.crashLog),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_crashLog.isEmpty)
                    Text(l.noCrashLog, style: theme.textTheme.bodyMedium)
                  else ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _crashLog,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l.clearCrashLog),
                          onPressed: () async {
                            await CrashLog.clear();
                            if (mounted) setState(() => _crashLog = '');
                          },
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.copy_outlined),
                          label: Text(l.copyCrashLog),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _crashLog),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(l.copied)));
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
