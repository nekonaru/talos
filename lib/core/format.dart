// Small formatting helpers shared across screens.

String formatBytes(int? bytes) {
  if (bytes == null) return '';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final fixed = value >= 100
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$fixed ${units[unit]}';
}

String formatSpeed(double? bytesPerSecond) {
  if (bytesPerSecond == null ||
      !bytesPerSecond.isFinite ||
      bytesPerSecond <= 0) {
    return '';
  }
  // Clamp before rounding: round() throws when the value overflows int64.
  final clamped = bytesPerSecond.clamp(0, 1e15).toDouble();
  return '${formatBytes(clamped.round())}/s';
}

String formatEta(double? seconds) {
  if (seconds == null || seconds.isNaN || seconds.isInfinite) return '';
  // Clamp before rounding: round() throws when the value overflows int64.
  final total = seconds.clamp(0, 1e15).round();
  if (total < 60) return '${total}s';
  final minutes = total ~/ 60;
  final remainder = total % 60;
  if (minutes < 60) {
    return '${minutes}m ${remainder.toString().padLeft(2, '0')}s';
  }
  final hours = minutes ~/ 60;
  return '${hours}h ${(minutes % 60).toString().padLeft(2, '0')}m';
}

/// Removes punctuation that a URL regex can swallow, for example the closing
/// parenthesis in "(https://example.com/a)" or a trailing sentence period.
String trimUrlPunctuation(String value) {
  var url = value;
  const trailing = '.,;:!?\'"';
  while (url.isNotEmpty) {
    final last = url[url.length - 1];
    if (trailing.contains(last)) {
      url = url.substring(0, url.length - 1);
    } else if ((last == ')' && !url.contains('(')) ||
        (last == ']' && !url.contains('[')) ||
        (last == '}' && !url.contains('{'))) {
      url = url.substring(0, url.length - 1);
    } else {
      break;
    }
  }
  return url;
}

String formatDuration(Duration? duration) {
  if (duration == null) return '';
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$minutes:$ss';
}

String formatDate(int dateMs) {
  // Undated rows (old data, CSV rows without a date) must not render as
  // 01.01.1970 in lists that join this value with other segments.
  if (dateMs <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(dateMs);
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  return '$dd.$mm.${date.year}';
}
