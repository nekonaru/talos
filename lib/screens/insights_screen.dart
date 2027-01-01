import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../core/design_tokens.dart';
import '../core/format.dart';
import '../core/insights.dart';
import '../core/history_store.dart';
import '../core/motion.dart';
import '../core/storage_bridge.dart';
import '../gen/app_localizations.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_label.dart';

// DateFormat construction is comparatively expensive and this widget can
// rebuild at 10 Hz while a download runs.
final Map<String, DateFormat> _weekdayFormats = {};

/// Read-only view of the finished-download library plus one guarded cleanup
/// action. All numbers come from [buildInsights], which is pure and tested.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int? _cacheRevision;
  InsightStats? _cache;
  int? _folderCacheRevision;
  List<({String folder, int count, int bytes})> _folderCache = const [];
  int? _freeMb;
  // The activity bars animate once per screen lifetime: this screen stays
  // mounted in the shell, and its lazy list would otherwise replay the
  // entrance on every scroll back.
  bool _activityAnimated = false;

  @override
  void initState() {
    super.initState();
    // Best effort: Android reports free space, desktop bridges return
    // null and the storage gauge simply stays hidden there.
    unawaited(_loadFreeSpace());
  }

  Future<void> _loadFreeSpace() async {
    final free = await TalosStorageBridge.freeSpaceMb();
    if (mounted && free != null) setState(() => _freeMb = free);
  }

  InsightStats _buildStats(List<HistoryEntry> entries, int revision) {
    final stats = buildInsights(entries);
    _cacheRevision = revision;
    _cache = stats;
    return stats;
  }

  /// Folder grouping is O(n) over history. The Insights tab stays mounted and
  /// rebuilds on every progress tick, so cache it by history revision.
  List<({String folder, int count, int bytes})> _buildFolders(
    List<HistoryEntry> entries,
    int revision,
  ) {
    if (_folderCacheRevision == revision) return _folderCache;
    final folders = folderBreakdown(entries);
    _folderCacheRevision = revision;
    _folderCache = folders;
    return folders;
  }

  Future<void> _removeDuplicates(
    BuildContext context,
    List<HistoryEntry> entries,
  ) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    var keepNewest = true;
    var duplicates = duplicateHistoryEntries(entries, keepNewest: keepNewest);
    if (duplicates.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.noDuplicates)));
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.findDuplicates),
        content: StatefulBuilder(
          builder: (dialogContext, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.keepNewest),
                value: keepNewest,
                onChanged: (value) {
                  setState(() {
                    keepNewest = value;
                    duplicates = duplicateHistoryEntries(
                      entries,
                      keepNewest: keepNewest,
                    );
                  });
                },
              ),
              Text(l.duplicatesFound(duplicates.length)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await manager.history.removeMany(duplicates.map((e) => e.id));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.duplicatesRemoved(duplicates.length))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final manager = TalosScope.of(context);
    final entries = manager.history.entries;
    // This tab stays mounted in the shell's IndexedStack and rebuilds on every
    // progress tick. Re-sorting up to 300 rows each time is wasted work.
    final revision = manager.history.revision;
    final stats = _cacheRevision == revision && _cache != null
        ? _cache!
        : _buildStats(entries, revision);
    if (!_activityAnimated) {
      // Mark after this build so the entrance runs exactly once; no
      // setState is needed because only future builds read the flag.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _activityAnimated = true;
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.insights),
        actions: [
          IconButton(
            tooltip: l.findDuplicates,
            icon: const Icon(Icons.merge_type_outlined),
            onPressed: () => _removeDuplicates(context, entries),
          ),
        ],
      ),
      body: entries.isEmpty
          ? EmptyState(
              icon: Icons.insights_outlined,
              title: l.insightsHint,
              message: l.noInsightsYet,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(l.insightsHint, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                _SummaryCard(stats: stats),
                if (stats.downloadStreakDays > 1) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      avatar: Icon(
                        Icons.local_fire_department_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      label: Text(l.downloadStreak(stats.downloadStreakDays)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SectionLabel(l.activity),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.activityHint, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 16),
                        _ActivityBars(
                          days: stats.last7Days,
                          animate: !_activityAnimated,
                        ),
                        const SizedBox(height: 10),
                        _WeekComparison(days: stats.last30Days),
                        const SizedBox(height: 16),
                        Text(l.last30Days, style: theme.textTheme.labelSmall),
                        const SizedBox(height: 8),
                        _ActivityHeatmap(days: stats.last30Days),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionLabel(l.breakdown),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      children: [
                        _TypeRow(
                          label: l.filterVideo,
                          count: stats.videoCount,
                          bytes: stats.videoBytes,
                          share: stats.videoShare,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 14),
                        _TypeRow(
                          label: l.filterAudio,
                          count: stats.audioCount,
                          bytes: stats.audioBytes,
                          share: stats.audioShare,
                          color: theme.colorScheme.tertiary,
                        ),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l.favorite,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            Text(
                              '${stats.favoriteCount}',
                              style: theme.textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (collectionBreakdown(entries).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  SectionLabel(l.collections),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(
                        children: [
                          for (final item in collectionBreakdown(entries)) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.folder_open_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                Text(
                                  '${item.count} · ${formatBytes(item.bytes)}',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                if (siteBreakdown(entries).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  SectionLabel(l.topSites),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(
                        children: [
                          for (final site in siteBreakdown(
                            entries,
                          ).take(6)) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.language,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    site.host,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                Text(
                                  '${site.count} · ${formatBytes(site.bytes)}',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SectionLabel(l.storageFolders),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      children: [
                        if (_freeMb != null) ...[
                          Builder(
                            builder: (context) {
                              final usedBytes = stats.totalBytes;
                              final freeBytes = _freeMb! * 1024 * 1024;
                              final capacity = usedBytes + freeBytes;
                              final fraction = capacity > 0
                                  ? usedBytes / capacity
                                  : 0.0;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        l.storageGaugeLabel,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      Text(
                                        l.storageGauge(
                                          formatBytes(usedBytes),
                                          formatBytes(freeBytes),
                                        ),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Semantics(
                                    label: l.storageGaugeLabel,
                                    value:
                                        '${(fraction.clamp(0.0, 1.0) * 100).round()}%',
                                    child: ExcludeSemantics(
                                      child: LinearProgressIndicator(
                                        value: fraction.clamp(0.0, 1.0),
                                        minHeight: 8,
                                        borderRadius: BorderRadius.circular(
                                          TalosRadius.progress,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              );
                            },
                          ),
                        ],
                        for (final folder in _buildFolders(
                          entries,
                          revision,
                        ).take(6)) ...[
                          Row(
                            children: [
                              Icon(
                                Icons.folder_outlined,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  folder.folder,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                '${folder.count} · ${formatBytes(folder.bytes)}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionLabel(l.largestDownloads),
                Card(
                  child: Column(
                    children: [
                      for (final entry in stats.largest)
                        ListTile(
                          leading: Icon(
                            entry.kind == HistoryKind.audio
                                ? Icons.music_note_outlined
                                : Icons.movie_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            formatBytes(entry.sizeBytes),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SectionLabel(l.cleanup),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.cleaning_services_outlined,
                          color: theme.colorScheme.error,
                        ),
                        title: Text(l.cleanupOlderThan(30)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _confirmCleanup(context, entries, 30),
                      ),
                      ListTile(
                        leading: Icon(
                          Icons.folder_off_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l.checkMissingFiles),
                        subtitle: Text(l.checkMissingFilesHint),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _checkMissingFiles(context, entries),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  /// Integrity check: find history rows whose local file is gone from
  /// disk, then offer to drop just those rows. Files are never touched;
  /// they are already missing.
  Future<void> _checkMissingFiles(
    BuildContext context,
    List<HistoryEntry> entries,
  ) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final missing = missingFileEntries(
      entries,
      (entry) => File(entry.filePath).existsSync(),
    );
    if (missing.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.noMissingFiles)));
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.missingFilesFound(missing.length)),
        content: SizedBox(
          width: double.maxFinite,
          height: 280,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final entry in missing)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.error_outline),
                  title: Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    entry.filePath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.removeMissingRows),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await manager.history.removeMany(missing.map((e) => e.id));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.missingRowsRemoved(missing.length))),
    );
  }

  Future<void> _confirmCleanup(
    BuildContext context,
    List<HistoryEntry> entries,
    int days,
  ) async {
    final l = AppLocalizations.of(context)!;
    final manager = TalosScope.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final cutoff = now - Duration(days: days).inMilliseconds;
    final old = entries
        .where((e) => e.dateMs > 0 && e.dateMs < cutoff)
        .toList();
    if (old.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.cleanupNone)));
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.cleanup),
        content: Text(l.cleanupConfirm(old.length)),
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
    final removed = <String>[];
    for (final entry in old) {
      if (await TalosStorageBridge.deleteDownloadedFile(entry.filePath)) {
        removed.add(entry.id);
      }
    }
    await manager.history.removeMany(removed);
    if (!context.mounted) return;
    final partial = removed.length != old.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          partial
              ? l.cleanupPartial(removed.length, old.length)
              : l.cleanupDone(removed.length),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});

  final InsightStats stats;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: _Stat(
                value: '${stats.totalCount}',
                label: l.totalDownloads,
              ),
            ),
            _Divider(theme: theme),
            Expanded(
              child: _Stat(
                value: formatBytes(stats.totalBytes),
                label: l.totalSize,
              ),
            ),
            _Divider(theme: theme),
            Expanded(
              child: _Stat(value: '${stats.monthCount}', label: l.thisMonth),
            ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 40, color: theme.dividerColor);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// One-line comparison of the last seven days against the seven before
/// them, shown under the 7-day bars. Hidden when both windows are empty,
/// because there is nothing to compare yet.
class _WeekComparison extends StatelessWidget {
  const _WeekComparison({required this.days});

  final List<int> days;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final week = weekOverWeek(days);
    if (week.current == 0 && week.previous == 0) {
      return const SizedBox.shrink();
    }
    final delta = week.current - week.previous;
    final (IconData icon, String label) = delta > 0
        ? (Icons.trending_up, l.activityWeekUp(delta))
        : delta < 0
        ? (Icons.trending_down, l.activityWeekDown(-delta))
        : (Icons.trending_flat, l.activityWeekSame);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 16,
          color: delta > 0
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _ActivityBars extends StatelessWidget {
  const _ActivityBars({required this.days, this.animate = true});

  final List<int> days;

  /// Whether bars grow in from the baseline on this build. The screen passes
  /// false after the first visit shown, because the Insights list is lazy
  /// and would otherwise replay the entrance every time it is scrolled back.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = days.isEmpty ? 1 : days.reduce((a, b) => a > b ? a : b);
    final now = DateTime.now();
    final locale = AppLocalizations.of(context)!.localeName;
    final weekday = _weekdayFormats.putIfAbsent(
      locale,
      () => DateFormat.E(locale),
    );
    final labels = List<String>.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      return weekday.format(date);
    });
    final fullLabels = List<String>.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      return '${date.day}/${date.month}: ${days[i]}';
    });

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Semantics(
              label: fullLabels[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _entranceBar(
                      context,
                      index: i,
                      target: days[i] == 0
                          ? 4
                          : (24 + 56 * (days[i] / max)).toDouble(),
                      empty: days[i] == 0,
                      theme: theme,
                    ),
                    const SizedBox(height: 8),
                    // Scale the 3-letter label down instead of clipping at
                    // the 2.0 text scale on narrow phones.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels[i],
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// One bar. On the entrance build it grows from the baseline with a small
  /// stagger; afterwards the outer tween holds at 1 and the inner
  /// AnimatedContainer keeps handling data changes, so the two animations
  /// never fight.
  Widget _entranceBar(
    BuildContext context, {
    required int index,
    required double target,
    required bool empty,
    required ThemeData theme,
  }) {
    Widget bar(double height) => Container(
      height: 80,
      alignment: Alignment.bottomCenter,
      child: AnimatedContainer(
        duration: motionEnabled(context) ? TalosMotion.standard : Duration.zero,
        curve: TalosMotion.standardCurve,
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: empty
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(TalosRadius.chart),
        ),
      ),
    );
    if (!animate || !motionEnabled(context)) return bar(target);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: staggerDelay(context, index) + TalosMotion.standard,
      curve: TalosMotion.emphasizedCurve,
      builder: (context, value, _) => bar(4 + (target - 4) * value),
    );
  }
}

/// Thirty small squares, one per day (oldest first). Intensity scales
/// with the busiest day; zero days stay on the raised surface. The whole
/// strip carries one semantics sentence (totals, active days, busiest
/// day); per-cell detail stays available through the tooltips.
class _ActivityHeatmap extends StatelessWidget {
  const _ActivityHeatmap({required this.days});

  final List<int> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final max = days.isEmpty ? 1 : days.reduce((a, b) => a > b ? a : b);
    final now = DateTime.now();
    // Screen readers get a sentence, not a bare list of numbers: totals,
    // active days, and the busiest day with its date.
    final summary = summarizeActivity(days);
    final busiestDate = summary.busiestIndex >= 0
        ? now.subtract(Duration(days: days.length - 1 - summary.busiestIndex))
        : now;
    final semanticsLabel = summary.total == 0
        ? l.activityHeatmapEmpty
        : l.activityHeatmapSemantics(
            summary.total,
            summary.activeDays,
            busiestDate.day,
            busiestDate.month,
            summary.busiestCount,
          );
    return Semantics(
      label: semanticsLabel,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Tooltip(
                message:
                    '${now.subtract(Duration(days: days.length - 1 - i)).day}/'
                    '${now.subtract(Duration(days: days.length - 1 - i)).month}: ${days[i]}',
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: days[i] == 0
                        ? theme.colorScheme.surfaceContainerHighest
                        : theme.colorScheme.primary.withValues(
                            alpha: max == 0
                                ? 0.3
                                : 0.25 + 0.75 * (days[i] / max),
                          ),
                    borderRadius: BorderRadius.circular(TalosRadius.progress),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.label,
    required this.count,
    required this.bytes,
    required this.share,
    required this.color,
  });

  final String label;
  final int count;
  final int bytes;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$label  ·  $count', style: theme.textTheme.bodyMedium),
            Text(formatBytes(bytes), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(TalosRadius.progress),
          child: Semantics(
            label: label,
            value: '${(share.clamp(0.0, 1.0) * 100).round()}%',
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: share.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
