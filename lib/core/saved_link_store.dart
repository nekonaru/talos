import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'ids.dart';
import 'secure_file.dart';

/// A URL the user wants to keep for later. Stores the whole pasted text so a
/// saved batch keeps all of its links, not just the first one.
class SavedLink {
  const SavedLink({
    required this.id,
    required this.text,
    required this.dateMs,
    this.tag = '',
  });

  factory SavedLink.fromJson(Map<String, dynamic> json) {
    return SavedLink(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      dateMs: (json['dateMs'] as num?)?.toInt() ?? 0,
      tag: json['tag'] as String? ?? '',
    );
  }

  final String id;
  final String text;
  final int dateMs;
  final String tag;

  SavedLink withTag(String value) =>
      SavedLink(id: id, text: text, dateMs: dateMs, tag: value);

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'dateMs': dateMs,
    'tag': tag,
  };
}

/// Persisted list of links saved from the Home screen. Kept separate from
/// history: a saved link has not been downloaded yet.
class SavedLinkStore extends ChangeNotifier {
  SavedLinkStore._(this._entries, this._file);

  static const int maxEntries = 100;

  List<SavedLink> _entries;
  final File _file;

  List<SavedLink> get entries => List.unmodifiable(_entries);

  static Future<SavedLinkStore> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File(
      '${support.path}${Platform.pathSeparator}saved_links.json',
    );
    List<SavedLink> entries = [];
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is List) {
          entries = decoded
              .whereType<Map<String, dynamic>>()
              .map((item) {
                try {
                  return SavedLink.fromJson(item);
                } catch (_) {
                  return null;
                }
              })
              .whereType<SavedLink>()
              .where((link) => link.id.isNotEmpty && link.text.isNotEmpty)
              .toList();
          entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
        }
      }
    } catch (_) {
      entries = [];
    }
    return SavedLinkStore._(entries, file);
  }

  bool contains(String text) =>
      _entries.any((link) => link.text.trim() == text.trim());

  /// Strictly increasing timestamp for new links. Two adds inside the
  /// same millisecond would otherwise tie on dateMs, and the load-time
  /// date sort could then flip their order after a restart.
  int _nextDateMs() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_entries.isEmpty) return now;
    final newest = _entries.first.dateMs;
    return now > newest ? now : newest + 1;
  }

  Future<void> add(String text) async {
    final value = text.trim();
    if (value.isEmpty || contains(value)) return;
    _entries.insert(
      0,
      SavedLink(
        id: newLocalId(),
        text: value,
        dateMs: _nextDateMs(),
      ),
    );
    if (_entries.length > maxEntries) {
      _entries = _entries.sublist(0, maxEntries);
    }
    notifyListeners();
    await _persist();
  }

  /// Adds several links at once, skipping invalid and duplicate rows. The
  /// store cap is enforced so a pasted list cannot grow without bound.
  Future<int> addMany(Iterable<String> texts) async {
    var added = 0;
    for (final text in texts) {
      final value = text.trim();
      if (value.isEmpty || contains(value)) continue;
      _entries.insert(
        0,
        SavedLink(
          id: newLocalId(),
          text: value,
          dateMs: _nextDateMs(),
        ),
      );
      added++;
    }
    if (added == 0) return 0;
    if (_entries.length > maxEntries) {
      _entries = _entries.sublist(0, maxEntries);
    }
    notifyListeners();
    await _persist();
    return added;
  }

  Future<void> update(String id, String text, {String? tag}) async {
    final value = text.trim();
    if (value.isEmpty) return;
    final index = _entries.indexWhere((link) => link.id == id);
    if (index < 0) return;
    // Keep the id and original date. A duplicate of another saved row is not
    // created here, so editing preserves the user's list order.
    _entries[index] = SavedLink(
      id: id,
      text: value,
      dateMs: _entries[index].dateMs,
      tag: tag ?? _entries[index].tag,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _entries.removeWhere((link) => link.id == id);
    notifyListeners();
    await _persist();
  }

  /// Puts back a link removed a moment ago (undo), keeping its original
  /// id, tag and date so the list looks exactly as it did before.
  Future<void> restore(SavedLink link) async {
    if (link.id.isEmpty || _entries.any((item) => item.id == link.id)) return;
    _entries.add(link);
    _entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    if (_entries.length > maxEntries) {
      _entries = _entries.sublist(0, maxEntries);
    }
    notifyListeners();
    await _persist();
  }

  /// Moves one link [delta] positions in the saved order (newest first).
  /// Out-of-range moves are clamped to a no-op at the ends.
  ///
  /// The list order is the persisted order, but [load] re-sorts by date,
  /// so each step swaps the two links' dates as well: date order and
  /// list order then stay identical and a manual reorder survives a
  /// restart instead of being sorted away.
  Future<void> move(String id, int delta) async {
    var current = _entries.indexWhere((link) => link.id == id);
    if (current < 0 || delta == 0) return;
    final step = delta.sign;
    var remaining = delta.abs();
    var changed = false;
    while (remaining > 0) {
      final target = current + step;
      if (target < 0 || target >= _entries.length) break;
      final a = _entries[current];
      final b = _entries[target];
      _entries[current] = SavedLink(
        id: b.id,
        text: b.text,
        dateMs: a.dateMs,
        tag: b.tag,
      );
      _entries[target] = SavedLink(
        id: a.id,
        text: a.text,
        dateMs: b.dateMs,
        tag: a.tag,
      );
      current = target;
      remaining--;
      changed = true;
    }
    if (!changed) return;
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _entries.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> replaceAll(Iterable<SavedLink> entries) async {
    _entries = entries
        .where((link) => link.id.isNotEmpty && link.text.isNotEmpty)
        .toList();
    if (_entries.length > maxEntries) {
      _entries = _entries.sublist(0, maxEntries);
    }
    _entries.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(
        _file,
        jsonEncode([for (final link in _entries) link.toJson()]),
      );
    } catch (_) {
      // Non-fatal: the list just will not survive a restart.
    }
  }
}
