import 'dart:convert';

/// Caps a file-name component: at most [maxChars] characters and [maxBytes]
/// UTF-8 bytes, never splitting a character. A Japanese or Chinese title can
/// be three bytes per character, so a character cap alone can still exceed
/// the 255-byte limit of common filesystems.
String capFilenameComponent(
  String value, {
  int maxChars = 120,
  int maxBytes = 200,
}) {
  if (value.length <= maxChars && utf8.encode(value).length <= maxBytes) {
    return value;
  }
  final buffer = StringBuffer();
  var bytes = 0;
  var chars = 0;
  for (final rune in value.runes) {
    final piece = String.fromCharCode(rune);
    final size = utf8.encode(piece).length;
    if (chars + 1 > maxChars || bytes + size > maxBytes) break;
    buffer.write(piece);
    bytes += size;
    chars++;
  }
  return buffer.toString().trimRight();
}

/// Escapes a literal base name for use inside a yt-dlp output template.
/// yt-dlp reads `%` as a field marker, so a title like "100% live" would
/// otherwise break the template.
String escapeOutputTemplate(String value) => value.replaceAll('%', '%%');

const List<String> subtitleExtensions = ['.srt', '.vtt', '.ass', '.ssa', '.sub'];

/// Whether [path] looks like a subtitle file.
bool isSubtitlePath(String path) {
  final lower = path.toLowerCase();
  return subtitleExtensions.any(lower.endsWith);
}

/// Drops subtitle sidecars that belong to another saved output, so a .srt
/// written next to a video does not become its own history row. The file
/// stays on disk and is managed through the video's sidecar actions.
/// Subtitle-only outputs (no media path in the list) are kept.
List<String> withoutSubtitleSidecars(List<String> paths) {
  final mediaStems = [
    for (final path in paths)
      if (!isSubtitlePath(path)) path.replaceAll(RegExp(r'\.[^.]+$'), ''),
  ];
  return [
    for (final path in paths)
      if (!isSubtitlePath(path) ||
          !mediaStems.any((stem) => path.startsWith('$stem.')))
        path,
  ];
}

/// Picks a base name that is neither taken on disk nor reserved in memory,
/// and records the choice in [reserved].
///
/// [taken] holds existing file names (extension included). Two parallel
/// downloads with the same title have no files on disk yet, so the in-memory
/// reservation is what keeps them from both claiming "Title".
String pickUniqueBase(
  String base, {
  required Set<String> taken,
  required Set<String> reserved,
}) {
  bool used(String candidate) =>
      reserved.contains(candidate) ||
      taken.any((name) => name.startsWith('$candidate.'));
  if (!used(base)) {
    reserved.add(base);
    return base;
  }
  for (var i = 1; i < 1000; i++) {
    final candidate = '$base($i)';
    if (!used(candidate)) {
      reserved.add(candidate);
      return candidate;
    }
  }
  final fallback = '$base(${DateTime.now().microsecondsSinceEpoch})';
  reserved.add(fallback);
  return fallback;
}
