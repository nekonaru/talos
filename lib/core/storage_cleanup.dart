import 'dart:io';

const List<String> _tempSuffixes = ['.tmp', '.part', '.ytdl', '.download'];

/// Stale temp files in [directory] that are safe to delete.
///
/// [ownedPaths] guards user folders: when it is set, only files whose
/// absolute path is in it are returned, because Talos cannot tell its own
/// partial downloads apart from a browser's by name. When it is null (the
/// app's own support directory) every matching suffix is a candidate.
/// Files newer than [olderThan] are kept: an active task may still own
/// them.
Future<List<File>> findStaleTemporaryFiles(
  Directory directory, {
  Set<String>? ownedPaths,
  Duration olderThan = const Duration(hours: 1),
}) async {
  final cutoff = DateTime.now().subtract(olderThan).millisecondsSinceEpoch;
  final found = <File>[];
  try {
    if (!await directory.exists()) return found;
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last
          : entity.path.split(Platform.pathSeparator).last;
      if (!_tempSuffixes.any(name.endsWith)) continue;
      if (ownedPaths != null && !ownedPaths.contains(entity.absolute.path)) {
        continue;
      }
      try {
        final stat = await entity.stat();
        if (stat.modified.millisecondsSinceEpoch > cutoff) continue;
        found.add(entity);
      } catch (_) {
        // A locked or already removed file is not an error for cleanup.
      }
    }
  } catch (_) {
    // Missing or unreadable directory: nothing to clean.
  }
  return found;
}

/// Deletes the candidates from [findStaleTemporaryFiles] and returns how
/// many files were removed.
Future<int> cleanTemporaryFiles(
  Directory directory, {
  Set<String>? ownedPaths,
  Duration olderThan = const Duration(hours: 1),
}) async {
  final candidates = await findStaleTemporaryFiles(
    directory,
    ownedPaths: ownedPaths,
    olderThan: olderThan,
  );
  var removed = 0;
  for (final file in candidates) {
    try {
      await file.delete();
      removed++;
    } catch (_) {
      // A locked file stays for the next run.
    }
  }
  return removed;
}
