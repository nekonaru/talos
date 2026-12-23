import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

/// Temp files yt-dlp and the desktop downloader create next to a
/// destination while writing it.
List<String> partialSiblingsOf(String destination) => [
  '$destination.part',
  '$destination.ytdl',
  '$destination.download',
  '$destination.temp',
];

/// Remembers which temp files Talos itself created inside user folders
/// (Downloads and friends), so cleanup never deletes a browser's .part
/// file that happens to use the same suffix. Persisted in the app support
/// directory and pruned when a task ends.
class PartialManifest {
  PartialManifest._(this._file, this._paths);

  final File _file;
  final Set<String> _paths;

  Set<String> get paths => Set.unmodifiable(_paths);

  static Future<PartialManifest> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File(
      '${support.path}${Platform.pathSeparator}talos_partials.json',
    );
    final paths = <String>{};
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is List) {
          for (final item in decoded) {
            if (item is String && item.isNotEmpty) paths.add(item);
          }
        }
      }
    } catch (_) {
      // An unreadable manifest starts empty: cleanup then errs on the
      // side of keeping files, which is the safe direction.
    }
    return PartialManifest._(file, paths);
  }

  Future<void> add(Iterable<String> paths) async {
    var changed = false;
    for (final path in paths) {
      if (_paths.add(path)) changed = true;
    }
    if (changed) await _save();
  }

  Future<void> remove(Iterable<String> paths) async {
    var changed = false;
    for (final path in paths) {
      if (_paths.remove(path)) changed = true;
    }
    if (changed) await _save();
  }

  Future<void> _save() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(_file, jsonEncode(_paths.toList()..sort()));
    } catch (_) {
      // Best effort: a lost manifest only makes cleanup more conservative.
    }
  }
}
