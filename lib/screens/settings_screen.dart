import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../widgets/section_label.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/app_info.dart';
import '../core/history_store.dart';
import '../core/backup.dart';
import '../core/desktop_tray.dart';
import '../core/engine/desktop_engine.dart';
import '../core/motion.dart';
import '../core/command_template_store.dart';
import '../core/cookie_export.dart';
import '../core/design_tokens.dart';
import '../core/queue_store.dart';
import '../core/settings_store.dart';
import '../core/storage_cleanup.dart';
import '../core/storage_bridge.dart';
import '../core/update_checker.dart';
import '../core/theme.dart';
import '../gen/app_localizations.dart';
import 'about_screen.dart';
import 'commands_screen.dart';
import 'cookie_generator_screen.dart';
import 'error_message.dart';

/// Section ids used by the quick jump chips and the scroll anchors.
abstract final class SettingsSection {
  static const engine = 'engine';
  static const downloads = 'downloads';
  static const format = 'format';
  static const network = 'network';
  static const appearance = 'appearance';
  static const backup = 'backup';
  static const about = 'about';
  static const all = [engine, downloads, format, network, appearance, backup, about];
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.initialSection});

  /// Optional section id to scroll to on first frame.
  final String? initialSection;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _engineVersion;
  String? _ffmpegDetected;
  bool _engineReady = false;
  bool _updating = false;
  double _updateFraction = 0;
  final ScrollController _scrollController = ScrollController();
  // Per instance: the shell keeps one SettingsScreen mounted while quick jump
  // pushes another, and two screens can never share a GlobalKey.
  final Map<String, GlobalKey> _sectionKeys = {
    for (final id in SettingsSection.all) id: GlobalKey(),
  };
  String _settingsQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshEngine();
      final target = _sectionKeys[widget.initialSection]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: motionEnabled(context) ? TalosMotion.standard : Duration.zero,
          curve: TalosMotion.enterCurve,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshEngine() async {
    try {
      final status = await TalosScope.of(context).engine.status();
      if (!mounted) return;
      setState(() {
        _engineReady = status.ready;
        _engineVersion = status.version;
        _ffmpegDetected = status.ffmpegPath;
      });
    } catch (_) {
      // A channel failure is shown as an unavailable engine, not a crash.
      if (mounted) setState(() => _engineReady = false);
    }
  }

  /// Shows the whole backup as text so it can be copied or shared. No file
  /// permission is required, and the payload stays readable and portable.
  /// Settings-only export: same copy/share dialog as the full backup,
  /// without the history/link payload.
  /// Android file picking for cookies paths: the system picker returns a
  /// content URI the engines cannot read, so the file is first copied
  /// into app storage and the local path is what gets saved.
  /// Desktop keeps the typed-path dialog (no picker assumed there).
  Future<void> _pickInto(
    Future<void> Function(String localPath) apply,
  ) async {
    if (!Platform.isAndroid) return;
    final uri = await TalosStorageBridge.pickFile();
    if (uri == null || !mounted) return;
    final local = await TalosStorageBridge.copyUriToAppFile(uri);
    if (local.isEmpty || !mounted) return;
    await apply(local);
  }

  /// True when the configured proxy embeds credentials (user:pass@host).
  /// They land in every exported backup in plain text, so the export
  /// dialogs warn before the JSON is copied or shared.
  static bool proxyHasCredentials(String proxy) => proxy.contains('@');

  Future<void> _exportSettingsOnly() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final json = TalosBackup.exportSettingsOnlyJson(manager);
    // Redacted by default: these payloads are usually shared.
    var includeSecrets = false;
    String currentJson() => includeSecrets ? json : withoutSecrets(json);
    final controller = TextEditingController(text: currentJson());
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(l.exportSettingsOnly),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (proxyHasCredentials(manager.settings.value.proxy)) ...[
                  Text(
                    l.backupProxyWarning,
                    style: Theme.of(
                      dialogContext,
                    ).textTheme.bodySmall?.copyWith(
                      color: Theme.of(dialogContext).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.maxFinite,
                  child: TextField(
                    controller: controller,
                    maxLines: 10,
                    readOnly: true,
                  ),
                ),
                CheckboxListTile(
                  value: includeSecrets,
                  onChanged: (value) => setDialogState(() {
                    includeSecrets = value ?? false;
                    controller.text = currentJson();
                  }),
                  title: Text(
                    l.backupIncludeSecrets,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l.close),
              ),
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: currentJson()));
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l.backupExported)),
                    );
                  }
                },
                child: Text(l.copy),
              ),
              FilledButton(
                onPressed: () {
                  unawaited(
                    SharePlus.instance.share(
                      ShareParams(text: currentJson(), subject: 'Talos settings'),
                    ),
                  );
                  Navigator.of(dialogContext).pop();
                },
                child: Text(l.share),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _exportBackup() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    try {
      final json = await TalosBackup.exportJson(manager);
      final queue = await QueueStore.load();
      final commands = await CommandTemplateStore.load();
      final summary = l.backupSummary(
        manager.history.entries.length,
        manager.savedLinks.entries.length,
        manager.presets.entries.length,
        commands.templates.length,
        queue.length,
      );
      if (!mounted) return;
      // Redacted by default: backups are often shared or pasted around.
      var includeSecrets = false;
      String currentJson() => includeSecrets ? json : withoutSecrets(json);
      final controller = TextEditingController(text: currentJson());
      try {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
            builder: (dialogContext, setDialogState) => AlertDialog(
              title: Text(l.backupExport),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  if (proxyHasCredentials(manager.settings.value.proxy)) ...[
                    Text(
                      l.backupProxyWarning,
                      style: Theme.of(dialogContext).textTheme.bodySmall
                          ?.copyWith(
                            color: Theme.of(dialogContext).colorScheme.error,
                          ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.maxFinite,
                    child: TextField(
                      controller: controller,
                      maxLines: 8,
                      readOnly: true,
                    ),
                  ),
                  CheckboxListTile(
                    value: includeSecrets,
                    onChanged: (value) => setDialogState(() {
                      includeSecrets = value ?? false;
                      controller.text = currentJson();
                    }),
                    title: Text(
                      l.backupIncludeSecrets,
                      style: Theme.of(dialogContext).textTheme.bodySmall,
                    ),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l.close),
                ),
                TextButton(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: currentJson()),
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l.backupExported)),
                      );
                    }
                  },
                  child: Text(l.copy),
                ),
                FilledButton(
                  onPressed: () {
                    unawaited(
                      SharePlus.instance.share(
                        ShareParams(text: currentJson(), subject: 'Talos backup'),
                      ),
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(l.share),
                ),
              ],
            ),
          ),
        );
      } finally {
        controller.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.backupFailed)),
        );
      }
    }
  }

  Future<void> _showPermissions() async {
    final l = AppLocalizations.of(context)!;
    final status = await TalosStorageBridge.permissionStatus();
    if (!mounted) return;
    final notifications = status['notifications'] ?? false;
    final storage = status['storage'] ?? false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.permissions),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.permissionsIntro, style: Theme.of(dialogContext).textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  notifications
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  color: notifications
                      ? TalosStatusColors.successFor(
                          Theme.of(dialogContext).brightness,
                        )
                      : TalosStatusColors.errorFor(
                          Theme.of(dialogContext).brightness,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l.permissionNotifications)),
                Text(notifications ? l.permissionGranted : l.permissionDenied),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  storage
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  color: storage
                      ? TalosStatusColors.successFor(
                          Theme.of(dialogContext).brightness,
                        )
                      : TalosStatusColors.errorFor(
                          Theme.of(dialogContext).brightness,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l.permissionStorage)),
                Text(storage ? l.permissionGranted : l.permissionDenied),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
          FilledButton(
            onPressed: () async {
              await TalosStorageBridge.openAppSettings();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: Text(l.openSettings),
          ),
        ],
      ),
    );
  }

  Future<void> _cleanTemporaryFiles() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.read(context);
    // Any task, not just an active one, may own a .part file: a paused or
    // queued download resumes from it. Wait until the queue is empty.
    if (manager.tasks.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.cleanTempBusy)));
      return;
    }
    final support = await getApplicationSupportDirectory();
    // In the user's download folder only files this app recorded are
    // candidates: a browser's .part file must never be deleted.
    final candidates = [
      ...await findStaleTemporaryFiles(support),
      ...await findStaleTemporaryFiles(
        Directory(manager.outputDirectory),
        ownedPaths: manager.partialPaths,
      ),
    ];
    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.cleanTempDone(0))),
      );
      return;
    }
    final names = [
      for (final file in candidates)
        file.path.split(Platform.pathSeparator).last,
    ];
    final shown = names.take(8).toList();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(l.cleanTemp),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.cleanTempBody),
              const SizedBox(height: 8),
              for (final name in shown)
                Text(name, style: theme.textTheme.bodySmall),
              if (names.length > shown.length)
                Text(
                  '+${names.length - shown.length}',
                  style: theme.textTheme.bodySmall,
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
              child: Text(l.cleanTemp),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    var removed = 0;
    for (final file in candidates) {
      try {
        await file.delete();
        removed++;
      } catch (_) {
        // A locked file stays for the next run.
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.cleanTempDone(removed))),
    );
  }

  Future<void> _exportHistoryHtml() async {
    final manager = TalosScope.read(context);
    final html = buildHistoryHtml(manager.history.entries);
    await SharePlus.instance.share(
      ShareParams(text: html, subject: 'Talos history'),
    );
  }

  Future<void> _importHistoryCsv() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    var csvText = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.importHistory),
        content: TextFormField(
          maxLines: 8,
          decoration: InputDecoration(hintText: l.historyCsvPasteHint),
          onChanged: (value) => csvText = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.importHistory),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final entries = historyFromCsv(csvText.trim());
    if (entries.isEmpty) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(l.backupInvalid)));
      return;
    }
    await manager.history.addMany(entries);
    if (mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.historyImported(entries.length))),
      );
    }
  }

  Future<void> _exportQueue() async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    // Live queue: the file may lag behind the last status change.
    final queue = TalosScope.read(context).exportQueue();
    final json = const JsonEncoder.withIndent('  ').convert([
      for (final item in queue) item.toJson(),
    ]);
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l.queueExported(queue.length))));
  }

  Future<void> _importQueue() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    var pasted = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.importQueue),
        content: TextFormField(
          maxLines: 6,
          decoration: InputDecoration(hintText: l.queuePasteHint),
          onChanged: (value) => pasted = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.importQueue),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final decoded = jsonDecode(pasted.trim());
      if (decoded is! List) throw const FormatException('not a list');
      final items = <QueuedDownload>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        try {
          // One bad row must not discard the rest of the import.
          items.add(QueuedDownload.fromJson(item));
        } catch (_) {}
      }
      if (items.isEmpty) throw const FormatException('no items');
      final added = await manager.importQueue(items, replace: true);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l.queueImported(added))),
      );
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l.backupInvalid)),
        );
      }
    }
  }

  Future<void> _exportHistoryCsv() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final csv = manager.history.exportCsv();
    if (!mounted) return;
    final controller = TextEditingController(text: csv);
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.exportHistory),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: controller,
              maxLines: 8,
              readOnly: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l.historyCsvCopied)),
                );
              }
            },
            child: Text(l.copy),
          ),
          FilledButton(
            onPressed: () {
              unawaited(SharePlus.instance.share(
                ShareParams(text: csv, subject: 'Talos history'),
              ));
              Navigator.of(dialogContext).pop();
            },
            child: Text(l.share),
          ),
        ],
      ),
    );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _importBackup() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    var pasted = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.backupImport),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.backupImportConfirmBody),
            const SizedBox(height: 12),
            TextFormField(
              maxLines: 6,
              decoration: InputDecoration(hintText: l.backupPasteHint),
              onChanged: (value) => pasted = value,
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
            child: Text(l.backupContinue),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Review step: show what the payload actually contains (counts,
    // export date, settings-only) before anything is replaced. An
    // unparseable paste gets the same invalid-backup message as before.
    final preview = TalosBackup.previewJson(pasted.trim());
    if (!mounted) return;
    if (preview == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.backupInvalid)),
      );
      return;
    }
    final exported = preview.exportedAt;
    final exportedLine = exported == null
        ? null
        : l.backupPreviewExported(
            '${exported.year}-'
            '${exported.month.toString().padLeft(2, '0')}-'
            '${exported.day.toString().padLeft(2, '0')}',
          );
    // Risky templates stay off unless the user ticks the box in the review.
    var includeRisky = false;
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(l.backupPreviewTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (exportedLine != null) ...[
                  Text(exportedLine),
                  const SizedBox(height: 8),
                ],
                if (preview.proxy.isNotEmpty)
                  Text(
                    l.backupPreviewProxy(
                      maskProxyCredentials(preview.proxy),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                if (preview.outputFolder.isNotEmpty)
                  Text(
                    l.backupPreviewFolder(preview.outputFolder),
                    style: theme.textTheme.bodySmall,
                  ),
                if (preview.proxy.isNotEmpty ||
                    preview.outputFolder.isNotEmpty)
                  const SizedBox(height: 8),
                Text(
                  preview.settingsOnly
                      ? l.backupPreviewSettingsOnly
                      : l.backupSummary(
                          preview.history,
                          preview.links,
                          preview.presets,
                          preview.commands,
                          preview.queue,
                        ),
                ),
                if (preview.riskyCommandNames.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.backupRiskyWarning,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  for (final name in preview.riskyCommandNames)
                    Text(
                      '- $name',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  CheckboxListTile(
                    value: includeRisky,
                    onChanged: (value) =>
                        setDialogState(() => includeRisky = value ?? false),
                    title: Text(
                      l.backupIncludeRisky,
                      style: theme.textTheme.bodySmall,
                    ),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  l.backupImportConfirmBody,
                  style: theme.textTheme.bodySmall,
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
                child: Text(l.backupImport),
              ),
            ],
          ),
        );
      },
    );
    if (approved != true) return;
    try {
      final skipped = await TalosBackup.restoreJson(
        manager,
        pasted.trim(),
        allowRiskyCommands: includeRisky,
      );
      await manager.refreshOutputDirectory();
      // Restored settings may have removed a gate that was holding the queue.
      manager.kickQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skipped > 0 ? l.backupImportedSkipped(skipped) : l.backupImported,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.backupInvalid)),
        );
      }
    }
  }

  /// One-line summary under the cookies path: domains (first three), row
  /// count, and the file's last-modified date. Read synchronously because
  /// the row is built synchronously, and the file is small. Empty when the
  /// file is missing or unreadable.
  String _cookieSummaryLine(String path) {
    try {
      final file = File(path);
      if (!file.existsSync()) return '';
      final summary = summarizeCookieFile(file.readAsStringSync());
      if (summary == null) return '';
      final date = file.statSync().modified;
      final shown = summary.domains.take(3).join(', ');
      final extra = summary.domains.length > 3
          ? ', +${summary.domains.length - 3}'
          : '';
      return '$shown$extra · ${summary.count} cookies · '
          '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return '';
    }
  }

  /// Deletes the saved cookies file and clears the setting. A confirmation
  /// names the exact path, because it can be the user's own export rather
  /// than a file Talos created.
  Future<void> _deleteCookies() async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final path = manager.settings.value.cookiesPath;
    if (path.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.deleteCookies),
        content: Text(l.deleteCookiesConfirm(path)),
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
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Clearing the setting still stops Talos from using the file.
    }
    await manager.settings.mutate((s) => s.copyWith(cookiesPath: ''));
  }

  Future<void> _updateEngine() async {
    final desktop = Theme.of(context).platform != TargetPlatform.android &&
        Theme.of(context).platform != TargetPlatform.iOS;
    setState(() {
      _updating = true;
      _updateFraction = 0;
    });
    final manager = TalosScope.of(context);
    try {
      await manager.engine.ensureReady(
        onPhase: (phase, fraction) {
          if (mounted) setState(() => _updateFraction = fraction);
        },
        force: desktop,
      );
      await _refreshEngine();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(context, error))),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final l = AppLocalizations.of(context)!;
    try {
      final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        await Clipboard.setData(ClipboardData(text: url));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.linkUnavailable)));
        }
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.unknownError)));
    }
  }

  Future<String?> _editDialog({
    required String title,
    required String initial,
    String? hint,
    String? label,
  }) {
    // A captured value instead of a controller: a controller disposed right
    // after the dialog can still be used during its exit animation.
    var value = initial;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          decoration: InputDecoration(hintText: hint, labelText: label),
          onChanged: (text) => value = text,
          onFieldSubmitted: (text) => Navigator.of(context).pop(text.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppLocalizations.of(context)!.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(value.trim()), child: Text(AppLocalizations.of(context)!.save)),
        ],
      ),
    );
  }

  Future<(int?, int?)?> _clipRangeDialog(BuildContext context, int? startSec, int? endSec) {
    // Captured values instead of controllers (see _editDialog).
    var startText = startSec?.toString() ?? '';
    var endText = endSec?.toString() ?? '';
    String? error;
    return showDialog<(int?, int?)?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final l = AppLocalizations.of(context)!;
          return AlertDialog(
            title: Text(l.clipVideo),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: startText,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.clipFrom),
                  onChanged: (value) => startText = value,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: endText,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.clipTo),
                  onChanged: (value) => endText = value,
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
              FilledButton(
                onPressed: () {
                  // Empty fields mean no bound; typed garbage is rejected
                  // instead of silently clearing the range.
                  final startTextTrimmed = startText.trim();
                  final endTextTrimmed = endText.trim();
                  if (startTextTrimmed.isNotEmpty && int.tryParse(startTextTrimmed) == null ||
                      endTextTrimmed.isNotEmpty && int.tryParse(endTextTrimmed) == null) {
                    setDialogState(() => error = l.clipInvalid);
                    return;
                  }
                  final start = startTextTrimmed.isEmpty ? null : int.parse(startTextTrimmed);
                  final end = endTextTrimmed.isEmpty ? null : int.parse(endTextTrimmed);
                  if ((start != null && start < 0) ||
                      (end != null && end < 0) ||
                      (start != null && end != null && end <= start)) {
                    setDialogState(() => error = l.clipInvalid);
                    return;
                  }
                  Navigator.of(context).pop((start, end));
                },
                child: Text(l.save),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final manager = TalosScope.of(context);
    final settings = manager.settings.value;
    final desktop = Theme.of(context).platform != TargetPlatform.android &&
        Theme.of(context).platform != TargetPlatform.iOS;

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      // Eager rather than a lazy ListView: quick jump needs every section
      // mounted to scroll to it, and the page rebuilds only on store changes.
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          SectionLabel(l.quickJump),
          TextField(
            decoration: InputDecoration(
              hintText: l.searchSettings,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _settingsQuery = value),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in <(String, String)>[
                (l.engine, SettingsSection.engine),
                (l.downloadsSection, SettingsSection.downloads),
                (l.formatSection, SettingsSection.format),
                (l.network, SettingsSection.network),
                (l.appearance, SettingsSection.appearance),
                (l.backupRestore, SettingsSection.backup),
                (l.about, SettingsSection.about),
              ])
                if (_settingsQuery.trim().isEmpty ||
                    entry.$1.toLowerCase().contains(
                      _settingsQuery.trim().toLowerCase(),
                    ))
                ActionChip(
                  label: Text(entry.$1),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(initialSection: entry.$2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          KeyedSubtree(key: _sectionKeys[SettingsSection.engine], child: SectionLabel(l.engine)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(_engineReady ? Icons.check_circle_outline : Icons.error_outline,
                      color: _engineReady ? theme.colorScheme.primary : theme.colorScheme.error),
                  title: Text(l.engineStatus),
                  subtitle: Text(_engineReady ? (_engineVersion ?? l.engineReady) : l.engineMissing),
                  trailing: _updating
                      ? SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(value: _updateFraction > 0 ? _updateFraction : null, strokeWidth: 2),
                        )
                      : desktop
                          ? TextButton(onPressed: _updateEngine, child: Text(l.updateEngine))
                          : null,
                ),
                // On mobile FFmpegKit is bundled; a user path is not a
                // spawnable binary and would only mislead.
                if (desktop)
                ListTile(
                  leading: const Icon(Icons.movie_filter_outlined),
                  title: Text(l.ffmpegPath),
                  subtitle: Text(settings.ffmpegPath.isNotEmpty ? settings.ffmpegPath : (_ffmpegDetected ?? l.ffmpegAuto)),
                  onTap: () async {
                    final value = await _editDialog(title: l.ffmpegPath, initial: settings.ffmpegPath, hint: l.ffmpegAuto);
                    if (value != null) {
                      await manager.settings.mutate((s) => s.copyWith(ffmpegPath: value));
                      await _refreshEngine();
                    }
                  },
                ),
              ],
            ),
          ),
          KeyedSubtree(key: _sectionKeys[SettingsSection.downloads], child: SectionLabel(l.downloadsSection)),
          Card(
            child: Column(
              children: [
                if (desktop)
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(l.downloadFolder),
                    subtitle: Text(settings.downloadFolder?.isNotEmpty == true ? settings.downloadFolder! : manager.outputDirectory),
                    onTap: () async {
                      final value = await _editDialog(title: l.downloadFolder, initial: settings.downloadFolder ?? '', hint: manager.outputDirectory);
                      if (value != null) {
                        await manager.settings.mutate((s) => value.isEmpty ? s.copyWith(clearDownloadFolder: true) : s.copyWith(downloadFolder: value));
                        // The fallback directory is cached: recompute it so a
                        // cleared folder takes effect without a restart.
                        await manager.refreshOutputDirectory();
                      }
                    },
                  )
                else ...[
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(settings.downloadFolderSAF.isNotEmpty ? l.downloadsCustomFolder : l.downloadsDefault),
                    subtitle: Text(
                      settings.downloadFolderSAF.isNotEmpty ? l.downloadsCustomFolderHint : l.downloadsDefaultHint,
                    ),
                    trailing: settings.downloadFolderSAF.isNotEmpty
                        ? TextButton(
                            onPressed: () async {
                              await TalosStorageBridge.clearTree();
                              await manager.settings.mutate((s) => s.copyWith(downloadFolderSAF: ''));
                            },
                            child: Text(l.downloadsResetDefault),
                          )
                        : TextButton(
                            onPressed: () async {
                              final uri = await TalosStorageBridge.pickDownloadsTree();
                              if (uri != null && uri.isNotEmpty) {
                                await manager.settings.mutate((s) => s.copyWith(downloadFolderSAF: uri));
                              }
                            },
                            child: Text(l.safStoragePick),
                          ),
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.drive_file_rename_outline),
                  title: Text(l.filenameTemplate),
                  subtitle: Text(settings.filenameTemplate),
                  onTap: () async {
                    final value = await _editDialog(title: l.filenameTemplate, initial: settings.filenameTemplate, hint: '%(title)s.%(ext)s');
                    if (value != null && value.isNotEmpty) {
                      await manager.settings.mutate((s) => s.copyWith(filenameTemplate: value));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(l.customCommandDirectory),
                  subtitle: Text(settings.customCommandDirectory?.isNotEmpty == true ? settings.customCommandDirectory! : l.customCommandDirectoryHint),
                  onTap: () async {
                    final value = await _editDialog(title: l.customCommandDirectory, initial: settings.customCommandDirectory ?? '', hint: l.customCommandDirectoryHint);
                    if (value != null) {
                      await manager.settings.mutate((s) => value.isEmpty
                          ? s.copyWith(clearCustomCommandDirectory: true)
                          : s.copyWith(customCommandDirectory: value));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_special_outlined),
                  title: Text(l.folderRules),
                  subtitle: Text(
                    settings.folderRules.isEmpty
                        ? l.folderRulesHint
                        : settings.folderRules.split(RegExp(r'\r?\n')).first,
                  ),
                  onTap: () async {
                    final value = await _editDialog(
                      title: l.folderRules,
                      initial: settings.folderRules,
                      hint: l.folderRulesHint,
                    );
                    if (value != null) {
                      await manager.settings.mutate((s) => s.copyWith(folderRules: value));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.text_fields_outlined),
                  title: Text(l.textScale),
                  trailing: DropdownButton<int>(
                    value: settings.textScalePercent,
                    underline: const SizedBox(),
                    items: [
                      for (final percent in const [100, 110, 125, 150])
                        DropdownMenuItem(
                          value: percent,
                          child: Text(l.percent(percent)),
                        ),
                    ],
                    onChanged: (value) => manager.settings.mutate(
                      (s) => s.copyWith(textScalePercent: value ?? 100),
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.density_medium_outlined),
                  title: Text(l.compactCards),
                  value: settings.compactCards,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(compactCards: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration_outlined),
                  title: Text(l.hapticsEnabled),
                  value: settings.hapticsEnabled,
                  onChanged: (value) {
                    manager.settings.mutate((s) => s.copyWith(hapticsEnabled: value));
                    if (value) feedbackTap(true);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.sd_storage_outlined),
                  title: Text(l.minFreeSpace),
                  subtitle: Text(l.minFreeSpaceHint),
                  trailing: DropdownButton<int>(
                    value: settings.minFreeSpaceMb,
                    underline: const SizedBox(),
                    items: [
                      for (final mb in const [0, 500, 1000, 5000])
                        DropdownMenuItem(
                          value: mb,
                          child: Text(mb == 0 ? l.autoRetryOff : l.megabytes(mb)),
                        ),
                    ],
                    onChanged: (value) => manager.settings.mutate(
                      (s) => s.copyWith(minFreeSpaceMb: value ?? 0),
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.schedule_outlined),
                  title: Text(l.quietHours),
                  subtitle: Text(l.quietHoursHint),
                  value: settings.quietHoursEnabled,
                  onChanged: (value) async {
                    await manager.settings.mutate(
                      (s) => s.copyWith(quietHoursEnabled: value),
                    );
                    manager.kickQueue();
                  },
                ),
                if (settings.quietHoursEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 20, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(l.quietStart),
                        ),
                        DropdownButton<int>(
                          value: settings.quietStartHour,
                          underline: const SizedBox(),
                          items: [
                            for (var hour = 0; hour < 24; hour++)
                              DropdownMenuItem(value: hour, child: Text('$hour')),
                          ],
                          onChanged: (value) => manager.settings.mutate(
                            (s) => s.copyWith(quietStartHour: value ?? 22),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: Text(l.quietEnd)),
                        DropdownButton<int>(
                          value: settings.quietEndHour,
                          underline: const SizedBox(),
                          items: [
                            for (var hour = 0; hour < 24; hour++)
                              DropdownMenuItem(value: hour, child: Text('$hour')),
                          ],
                          onChanged: (value) => manager.settings.mutate(
                            (s) => s.copyWith(quietEndHour: value ?? 6),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (Theme.of(context).platform == TargetPlatform.android)
                  SwitchListTile(
                    secondary: const Icon(Icons.battery_saver_outlined),
                    title: Text(l.batterySaver),
                    subtitle: Text(l.batterySaverHint),
                    value: settings.batterySaverEnabled,
                    onChanged: (value) async {
                      await manager.settings.mutate(
                        (s) => s.copyWith(batterySaverEnabled: value),
                      );
                      manager.kickQueue();
                    },
                  ),
                if (Theme.of(context).platform == TargetPlatform.android)
                  SwitchListTile(
                    secondary: const Icon(Icons.power_outlined),
                    title: Text(l.chargingOnly),
                    subtitle: Text(l.chargingOnlyHint),
                    value: settings.chargingOnly,
                    onChanged: (value) async {
                      await manager.settings.mutate(
                        (s) => s.copyWith(chargingOnly: value),
                      );
                      manager.kickQueue();
                    },
                  ),
                if (Theme.of(context).platform == TargetPlatform.android &&
                    settings.batterySaverEnabled)
                  ListTile(
                    leading: const Icon(Icons.battery_full_outlined),
                    title: Text(l.batteryThreshold),
                    trailing: DropdownButton<int>(
                      value: settings.batteryThreshold,
                      underline: const SizedBox(),
                      items: [
                        for (final percent in const [5, 10, 20, 30])
                          DropdownMenuItem(
                            value: percent,
                            child: Text(l.batteryPercent(percent)),
                          ),
                      ],
                      onChanged: (value) => manager.settings.mutate(
                        (s) => s.copyWith(batteryThreshold: value ?? 20),
                      ),
                    ),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: Text(l.downloadNotification),
                  subtitle: Text(l.downloadNotificationHint),
                  value: settings.downloadNotification,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(downloadNotification: value)),
                ),
                ListTile(
                  leading: const Icon(Icons.replay_outlined),
                  title: Text(l.autoRetry),
                  subtitle: Text(l.autoRetryHint),
                  trailing: DropdownButton<int>(
                    value: settings.autoRetryAttempts,
                    underline: const SizedBox(),
                    items: [
                      for (var count = 0; count <= 3; count++)
                        DropdownMenuItem(
                          value: count,
                          child: Text(count == 0 ? l.autoRetryOff : '$count'),
                        ),
                    ],
                    onChanged: (value) => manager.settings.mutate(
                      (s) => s.copyWith(autoRetryAttempts: value ?? 0),
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.open_in_new_outlined),
                  title: Text(l.autoOpen),
                  value: settings.autoOpen,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoOpen: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.share_outlined),
                  title: Text(l.autoShare),
                  value: settings.autoShare,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoShare: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.star_outline),
                  title: Text(l.autoFavorite),
                  value: settings.autoFavorite,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoFavorite: value)),
                ),
                ListTile(
                  leading: const Icon(Icons.timeline_outlined),
                  title: Text(l.retryBackoff),
                  trailing: DropdownButton<String>(
                    value: settings.retryBackoff,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: 'linear', child: Text(l.retryBackoffLinear)),
                      DropdownMenuItem(value: 'exponential', child: Text(l.retryBackoffExponential)),
                    ],
                    onChanged: (value) => manager.settings.mutate(
                      (s) => s.copyWith(retryBackoff: value ?? 'linear'),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.hourglass_disabled_outlined),
                  title: Text(l.stallTimeout),
                  subtitle: Text(l.stallTimeoutHint),
                  trailing: DropdownButton<int>(
                    value: settings.stallTimeoutMinutes,
                    underline: const SizedBox(),
                    items: [
                      for (final minutes in const [0, 2, 5, 10, 30])
                        DropdownMenuItem(
                          value: minutes,
                          child: Text(minutes == 0 ? l.autoRetryOff : l.stallMinutes(minutes)),
                        ),
                    ],
                    onChanged: (value) => manager.settings.mutate(
                      (s) => s.copyWith(stallTimeoutMinutes: value ?? 0),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.history_toggle_off_outlined),
                  title: Text(l.historyRetention),
                  subtitle: Text(
                    settings.historyRetentionDays == 0
                        ? l.historyRetentionHint
                        : l.retentionPreview(
                            manager.history.entries
                                .where((entry) =>
                                    entry.dateMs > 0 &&
                                    entry.dateMs <
                                        DateTime.now()
                                            .subtract(Duration(days: settings.historyRetentionDays))
                                            .millisecondsSinceEpoch)
                                .length,
                          ),
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.historyRetentionDays,
                    underline: const SizedBox(),
                    items: [
                      for (final days in const [0, 7, 30, 90])
                        DropdownMenuItem(
                          value: days,
                          child: Text(days == 0
                              ? l.autoRetryOff
                              : l.historyRetentionDays(days)),
                        ),
                    ],
                    onChanged: (value) async {
                      await manager.settings.mutate(
                        (s) => s.copyWith(historyRetentionDays: value ?? 0),
                      );
                      // Apply right away instead of at the next launch.
                      await manager.applyHistoryRetention();
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: Text(l.autoDeleteFiles),
                  subtitle: Text(
                    settings.autoDeleteFilesAfterDays == 0
                        ? l.autoDeleteFilesHint
                        : l.autoDeletePreview(
                            manager.history.entries
                                .where((entry) =>
                                    entry.dateMs > 0 &&
                                    entry.dateMs <
                                        DateTime.now()
                                            .subtract(Duration(days: settings.autoDeleteFilesAfterDays))
                                            .millisecondsSinceEpoch)
                                .length,
                          ),
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.autoDeleteFilesAfterDays,
                    underline: const SizedBox(),
                    items: [
                      for (final days in const [0, 30, 90, 365])
                        DropdownMenuItem(
                          value: days,
                          child: Text(days == 0
                              ? l.autoRetryOff
                              : l.autoDeleteDays(days)),
                        ),
                    ],
                    onChanged: (value) async {
                      await manager.settings.mutate(
                        (s) => s.copyWith(autoDeleteFilesAfterDays: value ?? 0),
                      );
                      // Apply right away instead of at the next launch.
                      await manager.applyAutoDelete();
                    },
                  ),
                ),
                if (Theme.of(context).platform == TargetPlatform.android)
                  SwitchListTile(
                    secondary: const Icon(Icons.wifi_outlined),
                    title: Text(l.wifiOnly),
                    subtitle: Text(l.wifiOnlyHint),
                    value: settings.wifiOnly,
                    onChanged: (value) async {
                      await manager.settings.mutate((s) => s.copyWith(wifiOnly: value));
                      manager.kickQueue();
                    },
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: Text(l.privateMode),
                  subtitle: Text(l.privateModeHint),
                  value: settings.privateMode,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(privateMode: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.archive_outlined),
                  title: Text(l.downloadArchive),
                  subtitle: Text(l.downloadArchiveHint),
                  value: settings.downloadArchive,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(downloadArchive: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.text_fields),
                  title: Text(l.restrictFilenames),
                  subtitle: Text(l.restrictFilenamesHint),
                  value: settings.restrictFilenames,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(restrictFilenames: value)),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(l.videoFolder),
                  subtitle: Text(settings.videoFolder?.isNotEmpty == true ? settings.videoFolder! : l.videoFolderHint),
                  onTap: () async {
                    final value = await _editDialog(title: l.videoFolder, initial: settings.videoFolder ?? '', hint: l.videoFolderHint);
                    if (value != null) {
                      await manager.settings.mutate((s) => value.isEmpty
                          ? s.copyWith(clearVideoFolder: true)
                          : s.copyWith(videoFolder: value));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.music_note_outlined),
                  title: Text(l.audioFolder),
                  subtitle: Text(settings.audioFolder?.isNotEmpty == true ? settings.audioFolder! : l.audioFolderHint),
                  onTap: () async {
                    final value = await _editDialog(title: l.audioFolder, initial: settings.audioFolder ?? '', hint: l.audioFolderHint);
                    if (value != null) {
                      await manager.settings.mutate((s) => value.isEmpty
                          ? s.copyWith(clearAudioFolder: true)
                          : s.copyWith(audioFolder: value));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.straighten),
                  title: Text(l.maxFilesize),
                  subtitle: Text(settings.maxFilesize.isEmpty ? l.maxFilesizeHint : settings.maxFilesize),
                  onTap: () async {
                    final value = await _editDialog(title: l.maxFilesize, initial: settings.maxFilesize, hint: l.maxFilesizeHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(maxFilesize: value));
                  },
                ),
              ],
            ),
          ),
          KeyedSubtree(key: _sectionKeys[SettingsSection.format], child: SectionLabel(l.formatSection)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.high_quality_outlined),
                  title: Text(l.defaultVideoHeight),
                  trailing: DropdownButton<int>(
                    value: settings.defaultMaxHeight,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: 0, child: Text(l.qualityBest)),
                      DropdownMenuItem(value: 2160, child: Text('2160p')),
                      DropdownMenuItem(value: 1440, child: Text('1440p')),
                      DropdownMenuItem(value: 1080, child: Text('1080p')),
                      DropdownMenuItem(value: 720, child: Text('720p')),
                      DropdownMenuItem(value: 480, child: Text('480p')),
                      DropdownMenuItem(value: 360, child: Text('360p')),
                    ],
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(defaultMaxHeight: value ?? 0)),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.music_note_outlined),
                  title: Text(l.defaultAudioFormat),
                  trailing: DropdownButton<String>(
                    value: settings.defaultAudioFormat,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: 'mp3', child: Text('MP3')),
                      DropdownMenuItem(value: 'm4a', child: Text('M4A')),
                      DropdownMenuItem(value: 'opus', child: Text('Opus')),
                      DropdownMenuItem(value: 'flac', child: Text('FLAC')),
                      DropdownMenuItem(value: 'best', child: Text(l.qualityBest)),
                    ],
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(defaultAudioFormat: value ?? 'mp3')),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.sort),
                  title: Text(l.formatSort),
                  subtitle: Text(settings.formatSort.isEmpty ? l.formatSortHint : settings.formatSort),
                  onTap: () async {
                    final value = await _editDialog(title: l.formatSort, initial: settings.formatSort, hint: l.formatSortHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(formatSort: value));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.graphic_eq),
                  title: Text(l.defaultAudioBitrate),
                  trailing: DropdownButton<String>(
                    value: settings.defaultAudioBitrate,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '128', child: Text('128k')),
                      DropdownMenuItem(value: '192', child: Text('192k')),
                      DropdownMenuItem(value: '256', child: Text('256k')),
                      DropdownMenuItem(value: '320', child: Text('320k')),
                    ],
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(defaultAudioBitrate: value ?? '192')),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.crop_square_outlined),
                  title: Text(l.cropArtwork),
                  subtitle: Text(l.cropArtworkHint),
                  value: settings.cropArtwork,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(cropArtwork: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.subtitles_outlined),
                  title: Text(l.downloadSubtitles),
                  subtitle: Text(l.downloadSubtitlesHint),
                  value: settings.downloadSubtitles,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(downloadSubtitles: value)),
                ),
                if (settings.downloadSubtitles) ...[
                  SwitchListTile(
                    secondary: const Icon(Icons.closed_caption_outlined),
                    title: Text(l.autoSubtitle),
                    subtitle: Text(l.autoSubtitleHint),
                    value: settings.autoSubtitle,
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoSubtitle: value)),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.save_outlined),
                    title: Text(l.keepSubtitles),
                    subtitle: Text(l.keepSubtitlesHint),
                    value: settings.keepSubtitles,
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(keepSubtitles: value)),
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.subtitles_outlined),
                  title: Text(l.subtitleLanguage),
                  subtitle: Text(settings.subtitleLanguage.isEmpty ? l.subtitleLanguageHint : settings.subtitleLanguage),
                  onTap: () async {
                    final value = await _editDialog(
                      title: l.subtitleLanguage,
                      initial: settings.subtitleLanguage,
                      hint: l.subtitleLanguageHint,
                    );
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(subtitleLanguage: value));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: Text(l.subtitleFormat),
                  subtitle: Text(settings.subtitleFormat.isEmpty ? l.subtitleFormatHint : settings.subtitleFormat),
                  onTap: () async {
                    final value = await _editDialog(
                      title: l.subtitleFormat,
                      initial: settings.subtitleFormat,
                      hint: l.subtitleFormatHint,
                    );
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(subtitleFormat: value));
                  },
                ),
                // Clip sections need an ffmpeg executable, which only exists
                // on desktop. Hiding the control avoids a setting that is
                // silently ignored on Android and iOS.
                if (desktop)
                ListTile(
                  leading: const Icon(Icons.content_cut_outlined),
                  title: Text(l.clipVideo),
                  subtitle: Text(() {
                    final start = settings.clipStartSeconds;
                    final end = settings.clipEndSeconds;
                    if (start == null && end == null) return l.clipVideoHint;
                    final from = start ?? 0;
                    if (end == null) return '${l.clipFrom} $from ${l.secondsUnit}';
                    return '$from - $end ${l.secondsUnit}';
                  }()),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final ctx = context;
                    final result = await _clipRangeDialog(ctx, settings.clipStartSeconds, settings.clipEndSeconds);
                    if (!mounted) return;
                    if (result == null) return;
                    // Null means "this bound was cleared", not "keep it".
                    await manager.settings.mutate((s) => s.copyWith(
                          clipStartSeconds: result.$1,
                          clipEndSeconds: result.$2,
                          clearClipStart: result.$1 == null,
                          clearClipEnd: result.$2 == null,
                        ));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.movie_outlined),
                  title: Text(l.remuxContainer),
                  subtitle: Text(settings.remuxContainer.isEmpty ? l.remuxContainerHint : settings.remuxContainer.toUpperCase()),
                  trailing: DropdownButton<String>(
                    value: settings.remuxContainer,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: '', child: Text(l.qualityNone)),
                      DropdownMenuItem(value: 'mp4', child: Text('MP4')),
                      DropdownMenuItem(value: 'mkv', child: Text('MKV')),
                      DropdownMenuItem(value: 'webm', child: Text('WebM')),
                    ],
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(remuxContainer: value ?? '')),
                  ),
                ),
              ],
            ),
          ),
          KeyedSubtree(key: _sectionKeys[SettingsSection.network], child: SectionLabel(l.network)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.public),
                  title: Text(l.proxy),
                  subtitle: Text(settings.proxy.isEmpty ? l.proxyHint : settings.proxy),
                  onTap: () async {
                    final value = await _editDialog(title: l.proxy, initial: settings.proxy, hint: l.proxyHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(proxy: value));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.speed_outlined),
                  title: Text(l.rateLimit),
                  subtitle: Text(settings.rateLimit.isEmpty ? l.rateLimitHint : settings.rateLimit),
                  onTap: () async {
                    final value = await _editDialog(title: l.rateLimit, initial: settings.rateLimit, hint: l.rateLimitHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(rateLimit: value));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(l.userAgent),
                  subtitle: Text(settings.userAgent.isEmpty ? l.userAgentHint : settings.userAgent),
                  onTap: () async {
                    final value = await _editDialog(title: l.userAgent, initial: settings.userAgent, hint: l.userAgentHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(userAgent: value));
                  },
                ),
                if (TalosDesktopTray.isDesktopPlatform)
                  ListTile(
                    leading: const Icon(Icons.layers_outlined),
                    title: Text(l.parallelDownloads),
                    subtitle: Text(l.parallelDownloadsHint),
                    trailing: DropdownButton<int>(
                      value: settings.queueConcurrency,
                      underline: const SizedBox(),
                      items: const [1, 2, 3]
                          .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                          .toList(),
                      onChanged: (value) async {
                        await manager.settings.mutate((s) => s.copyWith(queueConcurrency: value ?? 1));
                        manager.kickQueue();
                      },
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.account_tree_outlined),
                  title: Text(l.fragments),
                  trailing: DropdownButton<int>(
                    value: settings.concurrentFragments,
                    underline: const SizedBox(),
                    items: const [1, 2, 4, 8, 16]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(concurrentFragments: value ?? 4)),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.settings_ethernet),
                  title: Text(l.forceIpv4),
                  subtitle: Text(l.forceIpv4Hint),
                  value: settings.forceIpv4,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(forceIpv4: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.block_outlined),
                  title: Text(l.sponsorBlock),
                  value: settings.sponsorBlockEnabled,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(sponsorBlockEnabled: value)),
                ),
                if (settings.sponsorBlockEnabled)
                  ListTile(
                    leading: const SizedBox(width: 24),
                    title: Text(l.sponsorBlock),
                    subtitle: Text(settings.sponsorBlockCategories),
                    onTap: () async {
                      final value = await _editDialog(
                        title: l.sponsorBlock,
                        initial: settings.sponsorBlockCategories,
                        hint: l.sponsorBlockHint,
                      );
                      if (value != null && value.isNotEmpty) {
                        await manager.settings.mutate((s) => s.copyWith(sponsorBlockCategories: value));
                      }
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.cookie_outlined),
                  title: Text(l.cookies),
                  subtitle: Text(
                    settings.cookiesPath.isEmpty
                        ? l.cookiesHint
                        : [
                            settings.cookiesPath,
                            _cookieSummaryLine(settings.cookiesPath),
                          ].where((s) => s.isNotEmpty).join('\n'),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (settings.cookiesPath.isNotEmpty)
                        IconButton(
                          tooltip: l.deleteCookies,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _deleteCookies,
                        ),
                      if (Platform.isAndroid)
                        IconButton(
                          tooltip: l.pickFile,
                          icon: const Icon(Icons.folder_open_outlined),
                          onPressed: () => _pickInto(
                            (local) => manager.settings.mutate(
                              (s) => s.copyWith(cookiesPath: local),
                            ),
                          ),
                        ),
                    ],
                  ),
                  onTap: () async {
                    final value = await _editDialog(title: l.cookies, initial: settings.cookiesPath, hint: l.cookiesHint);
                    if (value != null) await manager.settings.mutate((s) => s.copyWith(cookiesPath: value));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.http_outlined),
                  title: Text(l.customHeaders),
                  subtitle: Text(
                    settings.customHeaders.isEmpty
                        ? l.customHeadersHint
                        : settings.customHeaders.split(RegExp(r'\r?\n')).first,
                  ),
                  onTap: () async {
                    final value = await _editDialog(
                      title: l.customHeaders,
                      initial: settings.customHeaders,
                      hint: l.customHeadersHint,
                    );
                    if (value != null) {
                      await manager.settings.mutate((s) => s.copyWith(customHeaders: value));
                    }
                  },
                ),
                if (desktop)
                  ListTile(
                    leading: const Icon(Icons.verified_outlined),
                    title: Text(l.enginePinned),
                    subtitle: Text(
                      l.enginePinnedHint(DesktopEngine.pinnedEngineVersion),
                    ),
                  ),
                if (desktop)
                  SwitchListTile(
                    secondary: const Icon(Icons.bolt_outlined),
                    title: Text(l.aria2),
                    value: settings.useAria2,
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(useAria2: value)),
                  ),
              ],
            ),
          ),
          if (!desktop)
            SectionLabel(l.cookieGenerator),
          if (!desktop)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cookie_outlined),
                title: Text(l.cookieGenerator),
                subtitle: Text(l.cookieGeneratorHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CookieGeneratorScreen())),
              ),
            ),
          KeyedSubtree(key: _sectionKeys[SettingsSection.appearance], child: SectionLabel(l.appearance)),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.brightness_6_outlined, size: 24),
                          const SizedBox(width: 12),
                          Text(l.theme, style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        segments: [
                          ButtonSegment(value: 'system', label: Text(l.themeSystem)),
                          ButtonSegment(value: 'light', label: Text(l.themeLight)),
                          ButtonSegment(value: 'dark', label: Text(l.themeDark)),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) => manager.settings.mutate((s) => s.copyWith(themeMode: selection.first)),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l.accent),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final accent in TalosAccent.values)
                          _AccentDot(
                            accent: accent,
                            selected: settings.accent == accent.name,
                            onTap: () => manager.settings.mutate((s) => s.copyWith(accent: accent.name)),
                          ),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.language_outlined),
                  title: Text(l.appLanguage),
                  subtitle: Text(l.appLanguageHint),
                  trailing: DropdownButton<String>(
                    value: settings.localeOverride,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: 'system', child: Text(l.languageSystem)),
                      const DropdownMenuItem(value: 'en', child: Text('English')),
                      const DropdownMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
                    ],
                    onChanged: (value) => manager.settings.mutate((s) => s.copyWith(localeOverride: value ?? 'system')),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.animation_outlined),
                  title: Text(l.reduceMotion),
                  subtitle: Text(l.reduceMotionHint),
                  value: settings.reduceMotion,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(reduceMotion: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(l.amoledTheme),
                  subtitle: Text(l.amoledThemeHint),
                  value: settings.amoledTheme,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(amoledTheme: value)),
                ),
              ],
            ),
          ),
          SectionLabel(l.commands),
          Card(
            child: ListTile(
              leading: const Icon(Icons.terminal_outlined),
              title: Text(l.commands),
              subtitle: Text(l.commandsHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CommandsScreen())),
            ),
          ),
          KeyedSubtree(key: _sectionKeys[SettingsSection.about], child: SectionLabel(l.about)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l.aboutTalos),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
                ),
                const Divider(height: 1),
                _UpdateTile(
                  checkingForText: l.checking,
                  availableText: l.updateAvailable,
                  upToDateText: l.upToDate,
                  failedText: l.updateCheckFailed,
                  updateAvailableNotesLabel: l.updateReleaseNotes,
                  downloadText: l.downloadUpdate,
                ),
              ],
            ),
          ),
          SectionLabel(l.author),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Nicolas Dwi Dharma'),
              subtitle: Text(l.authorGithub),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => _openLink(context, TalosInfo.authorUrl),
            ),
          ),
          SectionLabel(l.support),
          Card(
            child: Column(
              children: [
                for (final sponsor in TalosInfo.sponsors)
                  ListTile(
                    leading: const Icon(Icons.favorite_border_rounded),
                    title: Text(sponsor.$1),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => _openLink(context, sponsor.$2),
                  ),
              ],
            ),
          ),
          if (Theme.of(context).platform == TargetPlatform.android) ...[
            SectionLabel(l.permissions),
            Card(
              child: ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: Text(l.permissions),
                subtitle: Text(l.permissionsHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showPermissions,
              ),
            ),
          ],
          KeyedSubtree(key: _sectionKeys[SettingsSection.backup], child: SectionLabel(l.backupRestore)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(l.backupExport),
                  subtitle: Text(l.backupExportHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportBackup,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.tune_outlined),
                  title: Text(l.exportSettingsOnly),
                  subtitle: Text(l.exportSettingsOnlyHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportSettingsOnly,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: Text(l.backupImport),
                  subtitle: Text(l.backupImportHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importBackup,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.cloud_upload_outlined),
                  title: Text(l.autoBackup),
                  subtitle: Text(l.autoBackupHint),
                  value: settings.autoBackup,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoBackup: value)),
                ),
                if (TalosDesktopTray.isDesktopPlatform)
                  SwitchListTile(
                    secondary: const Icon(Icons.push_pin_outlined),
                    title: Text(l.minimizeToTray),
                    subtitle: Text(l.minimizeToTrayHint),
                    value: settings.minimizeToTray,
                    onChanged: (value) async {
                      await manager.settings.mutate((s) => s.copyWith(minimizeToTray: value));
                      await talosDesktopTray.setEnabled(value, manager);
                    },
                  ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: Text(l.exportHistory),
                  subtitle: Text(l.exportHistoryHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportHistoryCsv,
                ),
                ListTile(
                  leading: const Icon(Icons.html_outlined),
                  title: Text(l.exportHistoryHtml),
                  subtitle: Text(l.exportHistoryHtmlHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportHistoryHtml,
                ),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: Text(l.importHistory),
                  subtitle: Text(l.importHistoryHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importHistoryCsv,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: Text(l.exportQueue),
                  subtitle: Text(l.exportQueueHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportQueue,
                ),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: Text(l.importQueue),
                  subtitle: Text(l.importQueueHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importQueue,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.auto_mode_outlined),
                  title: Text(l.autoCleanTemp),
                  value: settings.autoCleanTemp,
                  onChanged: (value) => manager.settings.mutate((s) => s.copyWith(autoCleanTemp: value)),
                ),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined),
                  title: Text(l.cleanTemp),
                  subtitle: Text(l.cleanTempHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _cleanTemporaryFiles,
                ),
              ],
            ),
          ),
          SectionLabel(l.dangerZone),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete_forever_outlined, color: theme.colorScheme.error),
              title: Text(l.resetAllData),
              subtitle: Text(l.resetAllDataHint),
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.error),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l.resetAllDataTitle),
                    content: Text(l.resetAllDataBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(l.cancel),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(l.resetAllDataConfirm),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                // Cancel and drop in-flight work first so a running download
                // cannot add a fresh history row after the reset.
                await manager.resetAll();
                await manager.settings.mutate((_) => TalosSettings());
                await manager.refreshOutputDirectory();
                await manager.history.clear();
                await manager.savedLinks.clear();
                await manager.presets.clear();
                await CommandTemplateStore.resetAll();
                await TalosStorageBridge.clearTree();
                if (!context.mounted) return;
                messenger.showSnackBar(
                  SnackBar(content: Text(l.resetAllDataDone)),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({required this.accent, required this.selected, required this.onTap});

  final TalosAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dotColor = isDark ? accent.dark : accent.deep;
    final checkColor = ThemeData.estimateBrightnessForColor(dotColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF161311);
    return Semantics(
      button: true,
      selected: selected,
      label: accent.name,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: InkWell(
          excludeFromSemantics: true,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: TalosSpacing.touchTarget,
            height: TalosSpacing.touchTarget,
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: 16, color: checkColor)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpdateTile extends StatefulWidget {
  const _UpdateTile({
    required this.checkingForText,
    required this.availableText,
    required this.upToDateText,
    required this.failedText,
    required this.updateAvailableNotesLabel,
    required this.downloadText,
  });

  final String checkingForText;
  final String availableText;
  final String upToDateText;
  final String failedText;
  final String updateAvailableNotesLabel;
  final String downloadText;

  @override
  State<_UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<_UpdateTile> {
  final UpdateChecker _checker = const UpdateChecker();
  bool _checking = false;
  UpdateCheckResult? _result;

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _result = null;
    });
    final result = await _checker.check();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = result;
    });
  }

  Future<void> _open(String url) async {
    final l = AppLocalizations.of(context)!;
    try {
      final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        await Clipboard.setData(ClipboardData(text: url));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.linkUnavailable)));
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.updateCheckFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _result?.info;
    return ListTile(
      leading: Icon(_result?.updateAvailable == true ? Icons.system_update_alt : Icons.search),
      title: Text(() {
        if (_checking) return widget.checkingForText;
        if (_result?.updateAvailable == true) return '${widget.availableText}: ${info?.tagName ?? ''}';
        if (_result?.upToDate == true) return widget.upToDateText;
        if (_result != null) return widget.failedText;
        return AppLocalizations.of(context)!.checkForUpdates;
      }()),
      subtitle: _result?.updateAvailable == true
          ? Text(widget.updateAvailableNotesLabel)
          : null,
      isThreeLine: _result?.updateAvailable == true,
      trailing: _checking
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : _result?.updateAvailable == true
              ? TextButton.icon(
                  onPressed: () => _open(info?.htmlUrl ?? 'https://github.com/nekonaru/talos/releases'),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(widget.downloadText),
                )
              : const Icon(Icons.chevron_right),
      enabled: !_checking,
      onTap: _checking ? null : _runCheck,
    );
  }
}

