import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

enum HistoryKind { video, audio }

/// Normalizes a collection name: trimmed, internal whitespace collapsed,
/// capped at 40 characters so filter chips stay readable.
String normalizeCollectionName(String collection) {
  final normalized = collection.trim().replaceAll(RegExp(r'\s+'), ' ');
  return normalized.length > 40
      ? normalized.substring(0, 40).trim()
      : normalized;
}

/// Shared hero tag linking a history card thumbnail to the player artwork,
/// so opening a finished download animates the thumbnail into place.
///
/// The optional [source] keeps tags unique when several screens show the
/// same entry at once (Home recent list and Downloads Finished both live
/// in the shell's IndexedStack; identical tags there make Flutter throw
/// "multiple heroes share the same tag" and can fly the wrong widget).
String historyHeroTag(String entryId, {String? source}) => source == null
    ? 'history-player-$entryId'
    : 'history-player-$source-$entryId';

class HistoryEntry {
  HistoryEntry({
    required this.id,
    required this.title,
    required this.url,
    required this.filePath,
    required this.kind,
    required this.dateMs,
    this.uploader,
    this.sizeBytes,
    this.thumbnailUrl,
    this.favorite = false,
    this.collection = '',
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String) {
      throw const FormatException('History entry is missing an id');
    }
    return HistoryEntry(
      id: id,
      title: json['title'] as String? ?? 'Unknown title',
      url: json['url'] as String? ?? '',
      filePath: json['filePath'] as String? ?? '',
      kind: HistoryKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => HistoryKind.video,
      ),
      dateMs: (json['dateMs'] as num?)?.toInt() ?? 0,
      uploader: json['uploader'] as String?,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt(),
      thumbnailUrl: json['thumbnailUrl'] as String?,
      favorite: (json['favorite'] as bool?) ?? false,
      collection: json['collection'] is String
          ? json['collection'] as String
          : '',
    );
  }

  final String id;
  final String title;
  final String url;
  String filePath;
  final HistoryKind kind;
  final int dateMs;
  final String? uploader;
  final int? sizeBytes;
  final String? thumbnailUrl;
  bool favorite;

  /// User-assigned collection name (for example "Music" or "Workshops").
  /// Empty means uncollected. Older history files have no such key and
  /// parse as empty.
  String collection;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'filePath': filePath,
    'kind': kind.name,
    'dateMs': dateMs,
    'uploader': uploader,
    'sizeBytes': sizeBytes,
    'thumbnailUrl': thumbnailUrl,
    'favorite': favorite,
    'collection': collection,
  };

  /// Decodes one entry, returning null for a malformed record. Used when
  /// loading so a single bad row cannot discard the rest of the history.
  static HistoryEntry? tryFromJson(Map<String, dynamic> json) {
    try {
      return HistoryEntry.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}

/// Builds a standalone HTML page from history entries. All user text is
/// escaped before being placed in the document.
String buildHistoryHtml(Iterable<HistoryEntry> entries) {
  String escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  final rows = entries
      .map((entry) {
        final size = entry.sizeBytes == null
            ? ''
            : formatSizeForHtml(entry.sizeBytes!);
        return '<tr><td>${escape(entry.title)}</td><td>${escape(entry.kind.name)}</td>'
            '<td>$size</td><td>${escape(entry.filePath)}</td></tr>';
      })
      .join('\n');
  return '<!doctype html><html><head><meta charset="utf-8">'
      '<title>Talos history</title></head><body>'
      '<h1>Talos history</h1><table border="1" cellpadding="4">'
      '<tr><th>Title</th><th>Type</th><th>Size</th><th>Path</th></tr>'
      '$rows</table></body></html>';
}

String formatSizeForHtml(int bytes) {
  if (bytes <= 0) return '0 B';
  final units = ['B', 'KB', 'MB', 'GB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}

/// Splits a CSV document into records. Quoted cells may contain commas,
/// doubled quotes and line breaks, which are kept as data.
List<List<String>> parseCsvRecords(String csv) {
  final records = <List<String>>[];
  var cells = <String>[];
  final buffer = StringBuffer();
  var quoted = false;
  var i = 0;
  while (i < csv.length) {
    final char = csv[i];
    if (quoted) {
      if (char == '"') {
        if (i + 1 < csv.length && csv[i + 1] == '"') {
          buffer.write('"');
          i += 2;
          continue;
        }
        quoted = false;
      } else {
        buffer.write(char);
      }
      i++;
      continue;
    }
    if (char == '"') {
      // A quote is only special at the start of a field; inside one it is a
      // literal character.
      if (buffer.isEmpty) {
        quoted = true;
      } else {
        buffer.write(char);
      }
    } else if (char == ',') {
      cells.add(buffer.toString());
      buffer.clear();
    } else if (char == '\n' || char == '\r') {
      if (char == '\r' && i + 1 < csv.length && csv[i + 1] == '\n') i++;
      cells.add(buffer.toString());
      buffer.clear();
      records.add(cells);
      cells = <String>[];
    } else {
      buffer.write(char);
    }
    i++;
  }
  if (buffer.isNotEmpty || cells.isNotEmpty) {
    cells.add(buffer.toString());
    records.add(cells);
  }
  return records;
}

/// Parses a CSV produced by [HistoryStore.exportCsv], or any CSV with the
/// same columns in any order. A header row is detected by name; without one
/// the exported column order is assumed. Rows missing a title and a URL are
/// skipped, and every imported row gets its own generated id.
List<HistoryEntry> historyFromCsv(String csv) {
  final records = parseCsvRecords(csv.replaceFirst('\uFEFF', ''))
      .where((row) => row.any((cell) => cell.trim().isNotEmpty))
      .toList();
  if (records.isEmpty) return const [];

  final header = records.first
      .map((cell) => cell.trim().toLowerCase())
      .toList();
  final hasHeader = header.contains('title') && header.contains('url');
  int column(String name, int fallback) {
    if (!hasHeader) return fallback;
    final index = header.indexOf(name);
    return index;
  }

  final titleAt = column('title', 0);
  final urlAt = column('url', 1);
  final kindAt = column('kind', 2);
  final pathAt = column('filepath', 3);
  final sizeAt = column('sizebytes', 4);
  final dateAt = column('datems', 5);
  final favoriteAt = column('favorite', 6);
  final collectionAt = column('collection', 7);

  final base = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  final rows = hasHeader ? records.skip(1) : records;
  final result = <HistoryEntry>[];
  var index = 0;
  for (final cells in rows) {
    String cell(int at) => at >= 0 && at < cells.length ? cells[at] : '';
    try {
      final title = cell(titleAt).trim();
      final url = cell(urlAt).trim();
      if (title.isEmpty && url.isEmpty) continue;
      result.add(
        HistoryEntry(
          id: '$base-${index++}',
          title: title.isEmpty ? url : title,
          url: url,
          kind: cell(kindAt) == 'audio' ? HistoryKind.audio : HistoryKind.video,
          filePath: cell(pathAt),
          sizeBytes: int.tryParse(cell(sizeAt)),
          dateMs: int.tryParse(cell(dateAt)) ?? 0,
          favorite: cell(favoriteAt) == '1',
          collection: cell(collectionAt),
        ),
      );
    } catch (_) {
      // Skip one malformed row.
    }
  }
  return result;
}

/// Groups finished downloads by their parent folder and sums size and count.
/// Sorted by total size descending.
List<({String folder, int count, int bytes})> folderBreakdown(
  Iterable<HistoryEntry> entries,
) {
  final groups = <String, ({int count, int bytes})>{};
  for (final entry in entries) {
    final separator = math.max(
      entry.filePath.lastIndexOf(Platform.pathSeparator),
      entry.filePath.lastIndexOf('/'),
    );
    // Keep the root separator for root-level files, and group paths without
    // any folder part as unknown instead of one bucket per file.
    final folder = separator >= 0
        ? entry.filePath.substring(0, separator == 0 ? 1 : separator)
        : '';
    final current = groups[folder] ?? (count: 0, bytes: 0);
    groups[folder] = (
      count: current.count + 1,
      bytes: current.bytes + (entry.sizeBytes ?? 0),
    );
  }
  final result = [
    for (final MapEntry(key: folder, value: stats) in groups.entries)
      (folder: folder, count: stats.count, bytes: stats.bytes),
  ];
  result.sort((a, b) => b.bytes.compareTo(a.bytes));
  return result;
}

/// Returns older rows that share a URL, or a title when no URL is stored.
/// The newest row of each group is kept.
List<HistoryEntry> duplicateHistoryEntries(
  Iterable<HistoryEntry> entries, {
  bool keepNewest = true,
}) {
  final sorted = entries.toList()
    ..sort(
      (a, b) => keepNewest
          ? b.dateMs.compareTo(a.dateMs)
          : a.dateMs.compareTo(b.dateMs),
    );
  final seen = <String>{};
  final duplicates = <HistoryEntry>[];
  for (final entry in sorted) {
    // The same URL can legitimately produce both a video and an audio file,
    // so the kind is part of the identity.
    final key = entry.url.isNotEmpty
        ? 'url:${entry.url.trim()}|${entry.kind.name}'
        : 'title:${entry.title.trim().toLowerCase()}|${entry.kind.name}';
    if (!seen.add(key)) duplicates.add(entry);
  }
  return duplicates;
}

/// Returns a new list of [entries] ordered by [sort].
///
/// Supported values: newest, oldest, largest, smallest, title. Unknown values
/// fall back to newest first. Entries without a size are treated as zero.
List<HistoryEntry> sortedHistory(Iterable<HistoryEntry> entries, String sort) {
  final list = entries.toList();
  switch (sort) {
    case 'oldest':
      list.sort((a, b) => a.dateMs.compareTo(b.dateMs));
    case 'largest':
      list.sort((a, b) => (b.sizeBytes ?? 0).compareTo(a.sizeBytes ?? 0));
    case 'smallest':
      list.sort((a, b) => (a.sizeBytes ?? 0).compareTo(b.sizeBytes ?? 0));
    case 'title':
      list.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    case 'newest':
    default:
      list.sort((a, b) => b.dateMs.compareTo(a.dateMs));
  }
  return list;
}

/// Append-only style log of finished downloads, newest first.
class HistoryStore extends ChangeNotifier {
  HistoryStore._(this._entries, this._file);

  static const int _maxEntries = 300;

  List<HistoryEntry> _entries;
  final File _file;

  /// Bumped on every mutation so screens can cache derived lists cheaply.
  int revision = 0;

  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  static Future<HistoryStore> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}history.json');
    List<HistoryEntry> entries = [];
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is List) {
          entries = decoded
              .whereType<Map<String, dynamic>>()
              .map(HistoryEntry.tryFromJson)
              .whereType<HistoryEntry>()
              .toList();
          entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
        }
      }
    } catch (_) {
      entries = [];
      // Keep the unreadable file for recovery instead of overwriting it with
      // an empty history on the next save.
      try {
        final bad = File('${file.path}.bad');
        if (await bad.exists()) await bad.delete();
        await file.rename(bad.path);
      } catch (_) {
        // Quarantine is best effort.
      }
    }
    return HistoryStore._(entries, file);
  }

  Future<void> add(HistoryEntry entry) async {
    _entries.insert(0, entry);
    if (_entries.length > _maxEntries) {
      _entries = _entries.sublist(0, _maxEntries);
    }
    revision++;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleFavorite(String id) async {
    for (final entry in _entries) {
      if (entry.id == id) {
        entry.favorite = !entry.favorite;
        break;
      }
    }
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Assigns (or clears, with empty text) the collection of one entry.
  Future<void> setCollection(String id, String collection) async {
    final capped = normalizeCollectionName(collection);
    for (final entry in _entries) {
      if (entry.id == id) {
        entry.collection = capped;
        break;
      }
    }
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Assigns a collection to many entries in a single persisted write.
  /// Returns how many entries actually matched.
  Future<int> setCollectionMany(Iterable<String> ids, String collection) async {
    final capped = normalizeCollectionName(collection);
    final idSet = ids.toSet();
    var changed = 0;
    for (final entry in _entries) {
      if (idSet.contains(entry.id)) {
        entry.collection = capped;
        changed++;
      }
    }
    if (changed == 0) return 0;
    revision++;
    notifyListeners();
    await _persist();
    return changed;
  }

  Future<void> addMany(Iterable<HistoryEntry> entries) async {
    final incoming = entries.toList();
    if (incoming.isEmpty) return;
    _entries.insertAll(0, incoming);
    _entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    if (_entries.length > _maxEntries) {
      _entries = _entries.sublist(0, _maxEntries);
    }
    revision++;
    notifyListeners();
    await _persist();
  }

  Future<void> updateFilePath(String id, String path) async {
    for (final entry in _entries) {
      if (entry.id == id) {
        entry.filePath = path;
        break;
      }
    }
    // Screens cache derived views (folder breakdown) by revision.
    revision++;
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _entries.removeWhere((e) => e.id == id);
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Puts back an entry removed a moment ago (undo). Keeps the sorted
  /// order instead of forcing the entry to the top like [add] does.
  Future<void> restore(HistoryEntry entry) async {
    if (_entries.any((e) => e.id == entry.id)) {
      return;
    }
    _entries.add(entry);
    _entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    if (_entries.length > _maxEntries) {
      _entries = _entries.sublist(0, _maxEntries);
    }
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Removes every entry whose id is in [ids]. Unknown ids are ignored.
  Future<void> removeMany(Iterable<String> ids) async {
    final set = ids.toSet();
    if (set.isEmpty) return;
    _entries.removeWhere((e) => set.contains(e.id));
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Exports the current history as CSV with a header row. Values containing
  /// commas, quotes or newlines are quoted and escaped.
  String exportCsv() {
    String cell(String value) {
      final needsQuotes =
          value.contains(',') ||
          value.contains('"') ||
          value.contains('\n') ||
          value.contains('\r');
      return needsQuotes ? '"${value.replaceAll('"', '""')}"' : value;
    }

    final buffer = StringBuffer(
      'title,url,kind,filePath,sizeBytes,dateMs,favorite,collection\n',
    );
    for (final entry in _entries) {
      buffer
        ..write(cell(entry.title))
        ..write(',')
        ..write(cell(entry.url))
        ..write(',')
        ..write(cell(entry.kind.name))
        ..write(',')
        ..write(cell(entry.filePath))
        ..write(',')
        ..write(entry.sizeBytes ?? '')
        ..write(',')
        ..write(entry.dateMs)
        ..write(',')
        ..write(entry.favorite ? '1' : '0')
        ..write(',')
        ..write(cell(entry.collection))
        ..write('\n');
    }
    return buffer.toString();
  }

  /// Drops history rows older than [cutoffMs]. Files on disk are never
  /// deleted here; the user can remove them from Insights explicitly.
  Future<void> pruneBefore(int cutoffMs) async {
    final before = _entries.length;
    _entries.removeWhere(
      (entry) => entry.dateMs > 0 && entry.dateMs < cutoffMs,
    );
    if (_entries.length == before) return;
    revision++;
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _entries.clear();
    revision++;
    notifyListeners();
    await _persist();
  }

  /// Replaces the whole history in one write. Used by backup restore so a
  /// large library does not trigger one disk write per entry.
  Future<void> replaceAll(Iterable<HistoryEntry> entries) async {
    _entries = entries.toList();
    if (_entries.length > _maxEntries) {
      _entries = _entries.sublist(0, _maxEntries);
    }
    _entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    revision++;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(
        _file,
        const JsonEncoder.withIndent('  ')
            .convert([for (final e in _entries) e.toJson()]),
      );
    } catch (_) {
      // Non-fatal: history just will not survive a restart.
    }
  }
}
