import 'dart:convert';

import 'engine.dart';
import 'models.dart';

final RegExp _percent = RegExp(r'(\d{1,3}(?:\.\d+)?)%');
final RegExp _speed = RegExp(r'at\s+([\d.]+)\s*([KMGT]?i?B)/s');
final RegExp _eta = RegExp(r'ETA\s+(\d+:\d{2}(?::\d{2})?)');
final RegExp _destination = RegExp(
  r'Destination:\s*(.+)$',
  caseSensitive: false,
);
// yt-dlp prints this (and exits 0) when the file already exists, for
// example when re-downloading a playlist. Without it the task ends with
// "no output" even though the file is right there.
final RegExp _alreadyDownloaded = RegExp(
  r'^\[download\]\s+(.+?)\s+has already been downloaded',
  caseSensitive: false,
);
final RegExp _merging = RegExp(r'Merging formats into\s+"(.+)"');
final RegExp _playlistItem = RegExp(
  r'Downloading (?:item|video)\s+(\d+)\s+of\s+(\d+)',
  caseSensitive: false,
);
final RegExp _totalSize = RegExp(r'of\s+(?:~\s*)?([\d.]+)\s*([KMGT]?i?B)');

int _unitToBytes(String unit) {
  switch (unit.toUpperCase()) {
    case 'B':
      return 1;
    case 'KB':
      return 1000;
    case 'KIB':
      return 1024;
    case 'MB':
      return 1000 * 1000;
    case 'MIB':
      return 1024 * 1024;
    case 'GB':
      return 1000 * 1000 * 1000;
    case 'GIB':
      return 1024 * 1024 * 1024;
    default:
      return 1024;
  }
}

double? _parseEta(String raw) {
  final parts = raw.split(':').map((p) => int.tryParse(p) ?? 0).toList();
  if (parts.length == 2) return parts[0] * 60 + parts[1].toDouble();
  if (parts.length == 3) {
    return parts[0] * 3600 + parts[1] * 60 + parts[2].toDouble();
  }
  return null;
}

/// Parses one line of yt-dlp stdout into an [EngineProgress] event.
/// Returns null when the line carries no usable signal.
EngineProgress? parseYtdlpLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;

  // yt-dlp emits both "ERROR: ..." and "[site] ERROR: ...". Match either,
  // but not unrelated words such as "ERRORS in ...".
  final errorMatch = RegExp(r'(?:^|\]\s*)ERROR:\s*').firstMatch(trimmed);
  if (errorMatch != null) {
    return EngineProgress(error: trimmed.substring(errorMatch.end));
  }

  if (trimmed.startsWith('[Merger]')) {
    final merged = _merging.firstMatch(trimmed);
    if (merged != null) {
      return EngineProgress(stage: 'merge', outputPath: merged.group(1));
    }
    if (trimmed.contains('Merge failed')) {
      return EngineProgress(
        stage: 'merge',
        error: trimmed.replaceFirst('[Merger] ', ''),
      );
    }
  }

  final playlist = _playlistItem.firstMatch(trimmed);
  if (playlist != null) {
    return EngineProgress(
      stage: 'playlist',
      playlistIndex: int.tryParse(playlist.group(1)!),
      playlistCount: int.tryParse(playlist.group(2)!),
    );
  }

  final destination = _destination.firstMatch(trimmed);
  if (destination != null) {
    return EngineProgress(
      stage: trimmed.contains('[ExtractAudio]')
          ? 'extractAudio'
          : trimmed.contains('[Merger]') || trimmed.contains('[ffmpeg]')
          ? 'merge'
          : 'download',
      outputPath: destination.group(1)!.trim(),
    );
  }

  final already = _alreadyDownloaded.firstMatch(trimmed);
  if (already != null) {
    return EngineProgress(
      stage: 'download',
      outputPath: already.group(1)!.trim(),
    );
  }

  final merging = _merging.firstMatch(trimmed);
  if (merging != null) {
    return EngineProgress(stage: 'merge', outputPath: merging.group(1));
  }
  if (trimmed.contains('[download]') && trimmed.contains('%')) {
    final percent = _percent.firstMatch(trimmed);
    final size = _totalSize.firstMatch(trimmed);
    final speed = _speed.firstMatch(trimmed);
    final eta = _eta.firstMatch(trimmed);
    int? totalBytes;
    if (size != null) {
      final value = double.tryParse(size.group(1) ?? '');
      if (value != null) {
        totalBytes = (value * _unitToBytes(size.group(2) ?? '')).round();
      }
    }
    double? fraction;
    if (percent != null) {
      final value = double.tryParse(percent.group(1) ?? '');
      if (value != null) fraction = value / 100.0;
    }
    double? speedBytes;
    if (speed != null) {
      final value = double.tryParse(speed.group(1) ?? '');
      if (value != null) {
        speedBytes = value * _unitToBytes(speed.group(2) ?? '');
      }
    }
    return EngineProgress(
      stage: 'download',
      fraction: fraction,
      totalBytes: totalBytes,
      downloadedBytes: (fraction != null && totalBytes != null)
          ? (fraction * totalBytes).round()
          : null,
      speedBytesPerSecond: speedBytes,
      etaSeconds: eta != null ? _parseEta(eta.group(1)!) : null,
    );
  }

  if (trimmed.contains('[download]') &&
      trimmed.toLowerCase().contains('destination')) {
    return EngineProgress(stage: 'download');
  }

  return null;
}

/// Tags the single best video and the single best audio format as recommended.
/// Video rank keys: height, ext=mp4, vcodec starting with `avc`, aac.
/// Audio rank keys: abr/br, ext=m4a/aac. One tag per class.
void _tagRecommended(List<YtdlpFormat> formats) {
  int bestVideoScore = -1;
  int bestVideo = -1;
  int bestAudioScore = -1;
  int bestAudio = -1;

  int videoScore(YtdlpFormat f) {
    if (f.vcodec == null || f.vcodec == 'none' || f.vcodec == 'images') {
      return -1;
    }
    var score = (f.height ?? 0) * 1000;
    if (f.ext == 'mp4') score += 200;
    if (f.vcodec!.startsWith('avc') || f.vcodec == 'h264') score += 150;
    if (f.acodec == 'none') {
      score += 50; // prefer video only over audio-only muxed
    }
    return score;
  }

  int audioScore(YtdlpFormat f) {
    final isAudioOnly =
        f.acodec != null && f.acodec != 'none' && f.vcodec == 'none';
    if (!isAudioOnly) return -1;
    var score = ((f.abr ?? 0).round()) * 10;
    if (f.ext == 'm4a' || f.ext == 'aac') score += 200;
    return score;
  }

  for (var i = 0; i < formats.length; i++) {
    final f = formats[i];
    final v = videoScore(f);
    if (v > bestVideoScore) {
      bestVideoScore = v;
      bestVideo = i;
    }
    final a = audioScore(f);
    if (a > bestAudioScore) {
      bestAudioScore = a;
      bestAudio = i;
    }
  }
  if (bestVideo >= 0) {
    formats[bestVideo] = formats[bestVideo].copyWith(recommended: true);
  }
  if (bestAudio >= 0) {
    formats[bestAudio] = formats[bestAudio].copyWith(recommended: true);
  }
}

/// Parses yt-dlp's `--dump-single-json` output into a [MediaProbe].
/// Throws [FormatException] when the payload is not usable.
MediaProbe parseProbeJson(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('yt-dlp returned a non-object payload');
  }

  final isPlaylist =
      decoded['_type'] == 'playlist' || decoded['entries'] is List;

  final entries = <PlaylistEntry>[];
  final rawEntries = decoded['entries'];
  if (rawEntries is List) {
    for (var i = 0; i < rawEntries.length; i++) {
      final e = rawEntries[i];
      if (e is! Map<String, dynamic>) continue;
      final duration = e['duration'];
      entries.add(
        PlaylistEntry(
          index: i + 1,
          id: (e['id'] ?? e['url'] ?? '${i + 1}').toString(),
          title: (e['title'] ?? 'Untitled').toString(),
          url: e['url']?.toString() ?? e['webpage_url']?.toString(),
          duration: duration is num && duration.isFinite
              ? Duration(seconds: duration.clamp(0, 315360000).round())
              : null,
        ),
      );
    }
  }

  final formats = <YtdlpFormat>[];
  final rawFormats = decoded['formats'];
  if (rawFormats is List) {
    for (final item in rawFormats) {
      if (item is! Map<String, dynamic>) continue;
      formats.add(
        YtdlpFormat(
          id: (item['format_id'] ?? '').toString(),
          note: (item['format_note'] ?? item['format_id'] ?? '').toString(),
          ext: (item['ext'] ?? '').toString(),
          resolution:
              item['resolution']?.toString() ??
              (item['vcodec'] == 'none' ? 'audio only' : null),
          filesize:
              (item['filesize'] as num?)?.toInt() ??
              (item['filesize_approx'] as num?)?.toInt(),
          vcodec: item['vcodec']?.toString(),
          acodec: item['acodec']?.toString(),
          abr: (item['abr'] as num?)?.toDouble(),
          vbr: (item['vbr'] as num?)?.toDouble(),
          height: (item['height'] as num?)?.toInt(),
          fps: (item['fps'] as num?)?.toDouble(),
        ),
      );
    }
    _tagRecommended(formats);
  }

  final duration = decoded['duration'];
  final thumb = decoded['thumbnail'];
  final thumbnails = decoded['thumbnails'];
  String? thumbnail = thumb is String ? thumb : null;
  if (thumbnail == null && thumbnails is List && thumbnails.isNotEmpty) {
    final last = thumbnails.last;
    if (last is Map<String, dynamic> && last['url'] is String) {
      thumbnail = last['url'] as String;
    }
  }

  // Subtitle languages the source offers (manual subs first-class; the
  // probe payload lists them under "subtitles", auto subs separately).
  final subtitleLangs = <String>[];
  final rawSubs = decoded['subtitles'];
  if (rawSubs is Map<String, dynamic>) {
    for (final key in rawSubs.keys) {
      if (key.isNotEmpty && !subtitleLangs.contains(key)) {
        subtitleLangs.add(key);
      }
    }
  }
  final rawAutoSubs = decoded['automatic_captions'];
  if (rawAutoSubs is Map<String, dynamic>) {
    for (final key in rawAutoSubs.keys) {
      if (key.isNotEmpty && !subtitleLangs.contains(key)) {
        subtitleLangs.add(key);
      }
    }
  }

  return MediaProbe(
    title: (decoded['title'] ?? decoded['playlist'] ?? 'Untitled').toString(),
    webpageUrl: (decoded['webpage_url'] ?? decoded['original_url'] ?? '')
        .toString(),
    isPlaylist: isPlaylist,
    uploader: decoded['uploader']?.toString() ?? decoded['channel']?.toString(),
    thumbnail: thumbnail,
    duration: duration is num && duration.isFinite
        ? Duration(seconds: duration.clamp(0, 315360000).round())
        : null,
    entries: entries,
    formats: formats,
    subtitleLangs: subtitleLangs,
  );
}

/// Parses the Android engine's subtitle track list (a JSON array of
/// {index, language, codec, title} objects from FFmpegKit's
/// MediaInformation). Total by design: bad payloads yield an empty
/// list, matching the desktop probe behavior.
List<EmbeddedSubtitleTrack> parseEmbeddedSubtitleTracks(String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } catch (_) {
    return const [];
  }
  if (decoded is! List) return const [];
  final tracks = <EmbeddedSubtitleTrack>[];
  for (final item in decoded) {
    if (item is! Map<String, dynamic>) continue;
    final index = item['index'];
    if (index is! int || index < 0) continue;
    tracks.add(
      EmbeddedSubtitleTrack(
        index: index,
        language: item['language']?.toString().trim() ?? '',
        codec: item['codec']?.toString() ?? '',
        codecName: item['title']?.toString().trim() ?? '',
      ),
    );
  }
  tracks.sort((a, b) => a.index.compareTo(b.index));
  return tracks;
}

/// Parses `ffprobe -show_streams -of json` output into the subtitle
/// streams it contains. Pure and total: malformed payloads, missing
/// fields, and non-subtitle streams are skipped, never thrown. The
/// result is sorted by stream index so menu order is stable.
List<EmbeddedSubtitleTrack> parseFfprobeSubtitleTracks(String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } catch (_) {
    return const [];
  }
  if (decoded is! Map<String, dynamic>) return const [];
  final rawStreams = decoded['streams'];
  if (rawStreams is! List) return const [];
  final tracks = <EmbeddedSubtitleTrack>[];
  for (final item in rawStreams) {
    if (item is! Map<String, dynamic>) continue;
    if (item['codec_type']?.toString() != 'subtitle') continue;
    final index = item['index'];
    if (index is! int) continue;
    String tag(String key) {
      final tags = item['tags'];
      if (tags is Map<String, dynamic>) {
        final value = tags[key];
        if (value != null) return value.toString().trim();
      }
      return '';
    }

    tracks.add(
      EmbeddedSubtitleTrack(
        index: index,
        language: tag('language'),
        codec: item['codec_name']?.toString() ?? '',
        codecName: tag('title'),
      ),
    );
  }
  tracks.sort((a, b) => a.index.compareTo(b.index));
  return tracks;
}
