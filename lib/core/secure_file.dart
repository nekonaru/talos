import 'dart:io';

/// Best effort: restrict a file to owner read/write on unix-like systems by
/// shelling out to chmod. No-op on Windows and never throws.
Future<void> restrictFileToOwner(File file) async {
  if (Platform.isWindows) return;
  try {
    final result = await Process.run('chmod', ['600', file.path]);
    if (result.exitCode != 0) {
      // Not fatal: the file is in a user-owned app directory.
    }
  } catch (_) {
    // chmod may not exist; failing here must not break the app.
  }
}

int _tempCounter = 0;
final Map<String, Future<void>> _writeChains = {};

/// Writes [contents] to [target] atomically: a temporary file in the same
/// directory is written, flushed and restricted, then renamed over [target].
/// A crash mid-write never leaves a half-written JSON file behind, and the
/// previous file stays intact if the replace fails.
///
/// Writes to the same path are serialized, so an older payload can never
/// finish after a newer one. Never throws.
Future<void> writeFileAtomic(File target, String contents) {
  final previous = _writeChains[target.path] ?? Future<void>.value();
  final next = previous.then((_) => _writeFileAtomic(target, contents));
  _writeChains[target.path] = next;
  next.whenComplete(() {
    if (identical(_writeChains[target.path], next)) {
      _writeChains.remove(target.path);
    }
  });
  return next;
}

Future<void> _writeFileAtomic(File target, String contents) async {
  // Timestamp plus a process-wide counter: the clock alone can repeat on
  // coarse platform timers.
  final nonce =
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_tempCounter++}';
  final tmp = File('${target.path}.$nonce.tmp');
  try {
    await tmp.writeAsString(contents, flush: true);
    // Restrict the temp file before it becomes the real one, so there is no
    // window where a crash leaves the final path group-readable.
    await restrictFileToOwner(tmp);
    // File.rename replaces an existing target on every supported platform,
    // including Windows.
    await tmp.rename(target.path);
    return;
  } catch (_) {
    // Keep the previous file: a failed replace is better than a partial one.
  }
  try {
    if (await tmp.exists()) await tmp.delete();
  } catch (_) {}
}
