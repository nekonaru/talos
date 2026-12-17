import 'history_store.dart';

/// Pure, testable summary of the finished-download library. All sizes treat a
/// missing [HistoryEntry.sizeBytes] as zero, matching the Finished sort.
class InsightStats {
  const InsightStats({
    required this.totalCount,
    required this.videoCount,
    required this.audioCount,
    required this.favoriteCount,
    required this.totalBytes,
    required this.videoBytes,
    required this.audioBytes,
    required this.todayCount,
    required this.weekCount,
    required this.monthCount,
    required this.last7Days,
    required this.last30Days,
    required this.largest,
    required this.oldestDayMs,
    required this.downloadStreakDays,
  });

  final int totalCount;
  final int videoCount;
  final int audioCount;
  final int favoriteCount;
  final int totalBytes;
  final int videoBytes;
  final int audioBytes;
  final int todayCount;
  final int weekCount;
  final int monthCount;

  /// Download counts for the last seven local days, oldest first.
  final List<int> last7Days;

  /// Download counts for the last thirty local days, oldest first.
  /// Exactly 30 entries; days without downloads are zero.
  final List<int> last30Days;

  /// Up to five largest entries, descending by size.
  final List<HistoryEntry> largest;

  /// Timestamp of the oldest dated entry, or null when none are dated.
  final int? oldestDayMs;

  /// Consecutive days with at least one download, ending today (or
  /// yesterday when nothing was downloaded yet today). Zero when the
  /// streak already broke.
  final int downloadStreakDays;

  double get videoShare => totalBytes > 0 ? videoBytes / totalBytes : 0;
  double get audioShare => totalBytes > 0 ? audioBytes / totalBytes : 0;
}

/// Builds [InsightStats] from [entries]. [now] is injectable for tests.
InsightStats buildInsights(List<HistoryEntry> entries, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  // Normalize to UTC calendar days so daylight-saving transitions (23/25 hour
  // local days) cannot shift a download into the wrong bucket.
  final todayUtc = DateTime.utc(reference.year, reference.month, reference.day);

  int videoCount = 0;
  int audioCount = 0;
  int favoriteCount = 0;
  int videoBytes = 0;
  int audioBytes = 0;
  int todayCount = 0;
  int weekCount = 0;
  int monthCount = 0;
  final dayBuckets = List<int>.filled(7, 0);
  final dayBuckets30 = List<int>.filled(30, 0);
  int? oldestDayMs;

  for (final entry in entries) {
    final size = entry.sizeBytes ?? 0;
    if (entry.kind == HistoryKind.audio) {
      audioCount++;
      audioBytes += size;
    } else {
      videoCount++;
      videoBytes += size;
    }
    if (entry.favorite) favoriteCount++;

    final dateMs = entry.dateMs;
    if (dateMs > 0) {
      if (oldestDayMs == null || dateMs < oldestDayMs) oldestDayMs = dateMs;
      final date = DateTime.fromMillisecondsSinceEpoch(dateMs);
      final dayUtc = DateTime.utc(date.year, date.month, date.day);
      final daysAgo = todayUtc.difference(dayUtc).inDays;
      if (daysAgo == 0) todayCount++;
      if (daysAgo >= 0 && daysAgo < 7) weekCount++;
      if (daysAgo >= 0 && daysAgo < 30) monthCount++;
      if (daysAgo >= 0 && daysAgo < 7) {
        dayBuckets[6 - daysAgo]++;
      }
      if (daysAgo >= 0 && daysAgo < 30) {
        dayBuckets30[29 - daysAgo]++;
      }
    }
  }

  final largest = [...entries]
    ..sort((a, b) => (b.sizeBytes ?? 0).compareTo(a.sizeBytes ?? 0));

  final activeDays = <String>{};
  for (final entry in entries) {
    if (entry.dateMs <= 0) continue;
    final date = DateTime.fromMillisecondsSinceEpoch(entry.dateMs);
    activeDays.add(
      DateTime.utc(date.year, date.month, date.day).toIso8601String(),
    );
  }
  var streak = 0;
  var cursor = todayUtc;
  // The streak may end yesterday: today has no download yet but the run
  // is still alive until the day passes.
  bool hasDay(DateTime day) => activeDays.contains(day.toIso8601String());
  if (!hasDay(cursor)) cursor = cursor.subtract(const Duration(days: 1));
  while (hasDay(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  return InsightStats(
    totalCount: entries.length,
    videoCount: videoCount,
    audioCount: audioCount,
    favoriteCount: favoriteCount,
    totalBytes: videoBytes + audioBytes,
    videoBytes: videoBytes,
    audioBytes: audioBytes,
    todayCount: todayCount,
    weekCount: weekCount,
    monthCount: monthCount,
    last7Days: dayBuckets,
    last30Days: dayBuckets30,
    largest: largest.take(5).toList(),
    oldestDayMs: oldestDayMs,
    downloadStreakDays: streak,
  );
}

/// Download totals for the last seven days and the seven before that,
/// derived from the 30-day series (oldest first). Shorter series yield
/// partial or zero windows instead of throwing.
({int current, int previous}) weekOverWeek(List<int> last30Days) {
  final n = last30Days.length;
  int window(int start, int end) {
    var total = 0;
    for (var i = start < 0 ? 0 : start; i < end && i < n; i++) {
      total += last30Days[i];
    }
    return total;
  }

  return (current: window(n - 7, n), previous: window(n - 14, n - 7));
}

/// Filters history by text query, kind, favorites, collection, and age.
/// [query] matches title, URL, and uploader case-insensitively, like the
/// Finished search always has. [addedWithinDays] keeps entries dated at
/// most that many days ago; undated entries are dropped when a period
/// filter is active because their age is unknown.
List<HistoryEntry> filterHistoryEntries(
  List<HistoryEntry> entries, {
  String query = '',
  HistoryKind? kind,
  bool favoritesOnly = false,
  String collection = '',
  int? addedWithinDays,
  int? nowMs,
}) {
  final q = query.trim().toLowerCase();
  final cutoff = addedWithinDays == null
      ? null
      : (nowMs ?? DateTime.now().millisecondsSinceEpoch) -
            addedWithinDays * Duration.millisecondsPerDay;
  return [
    for (final entry in entries)
      if (kind == null || entry.kind == kind)
        if (!favoritesOnly || entry.favorite)
          if (collection.isEmpty || entry.collection == collection)
            if (cutoff == null || (entry.dateMs > 0 && entry.dateMs >= cutoff))
              if (q.isEmpty ||
                  entry.title.toLowerCase().contains(q) ||
                  entry.url.toLowerCase().contains(q) ||
                  (entry.uploader ?? '').toLowerCase().contains(q))
                entry,
  ];
}

/// Distinct non-empty collection names, sorted case-insensitively.
List<String> collectionsOf(List<HistoryEntry> entries) {
  final names = <String>{};
  for (final entry in entries) {
    if (entry.collection.isNotEmpty) names.add(entry.collection);
  }
  return names.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

/// Per-collection counts and sizes, largest first. Uncollected entries
/// are excluded.
List<({String name, int count, int bytes})> collectionBreakdown(
  List<HistoryEntry> entries,
) {
  final byName = <String, ({int count, int bytes})>{};
  for (final entry in entries) {
    if (entry.collection.isEmpty) continue;
    final current = byName[entry.collection] ?? (count: 0, bytes: 0);
    byName[entry.collection] = (
      count: current.count + 1,
      bytes: current.bytes + (entry.sizeBytes ?? 0),
    );
  }
  final rows = [
    for (final entry in byName.entries)
      (name: entry.key, count: entry.value.count, bytes: entry.value.bytes),
  ]..sort((a, b) => b.bytes.compareTo(a.bytes));
  return rows;
}

/// Per-site counts and sizes from entry URLs, largest download volume
/// first. Entries without a parseable host are excluded.
List<({String host, int count, int bytes})> siteBreakdown(
  List<HistoryEntry> entries,
) {
  final byHost = <String, ({int count, int bytes})>{};
  for (final entry in entries) {
    final host = Uri.tryParse(entry.url)?.host ?? '';
    if (host.isEmpty) continue;
    final current = byHost[host] ?? (count: 0, bytes: 0);
    byHost[host] = (
      count: current.count + 1,
      bytes: current.bytes + (entry.sizeBytes ?? 0),
    );
  }
  final rows = [
    for (final entry in byHost.entries)
      (host: entry.key, count: entry.value.count, bytes: entry.value.bytes),
  ]..sort((a, b) => b.bytes.compareTo(a.bytes));
  return rows;
}

/// Entries whose local file no longer exists on disk, according to the
/// injected [exists] check. Content URIs and empty paths are skipped:
/// their presence cannot be judged with a plain file check.
List<HistoryEntry> missingFileEntries(
  List<HistoryEntry> entries,
  bool Function(HistoryEntry entry) exists,
) {
  return [
    for (final entry in entries)
      if (entry.filePath.isNotEmpty &&
          !entry.filePath.startsWith('content://') &&
          !exists(entry))
        entry,
  ];
}

/// Entries dated before [cutoffMs]. Undated entries are never stale.
List<HistoryEntry> staleEntries(List<HistoryEntry> entries, int cutoffMs) {
  return [
    for (final entry in entries)
      if (entry.dateMs > 0 && entry.dateMs < cutoffMs) entry,
  ];
}

/// Summary of a per-day activity series (oldest first): total downloads,
/// days with at least one download, and the busiest day. On a tie the
/// earliest busiest day wins, so the result is stable for a given series.
/// An empty or all-zero series yields a busiestIndex of -1.
typedef ActivitySummary = ({
  int total,
  int activeDays,
  int busiestIndex,
  int busiestCount,
});

ActivitySummary summarizeActivity(List<int> days) {
  var total = 0;
  var activeDays = 0;
  var busiestIndex = -1;
  var busiestCount = 0;
  for (var i = 0; i < days.length; i++) {
    final count = days[i];
    total += count;
    if (count > 0) {
      activeDays++;
      if (count > busiestCount) {
        busiestCount = count;
        busiestIndex = i;
      }
    }
  }
  return (
    total: total,
    activeDays: activeDays,
    busiestIndex: busiestIndex,
    busiestCount: busiestCount,
  );
}
