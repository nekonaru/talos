import 'engine/models.dart';

/// Builds a simple M3U playlist from selected entries. Missing per-entry URLs
/// fall back to the playlist page URL, which yt-dlp can still resolve by index.
String buildM3u(MediaProbe probe, Iterable<int> indices) {
  final buffer = StringBuffer('#EXTM3U\n');
  final byIndex = {for (final entry in probe.entries) entry.index: entry};
  for (final index in indices) {
    final entry = byIndex[index];
    if (entry == null) continue;
    final seconds = entry.duration?.inSeconds ?? -1;
    buffer
      ..writeln('#EXTINF:$seconds,${entry.title.replaceAll('\n', ' ')}')
      ..writeln(entry.url ?? probe.webpageUrl);
  }
  return buffer.toString();
}
