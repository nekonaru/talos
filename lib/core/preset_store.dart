import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

/// A reusable set of download options. Deliberately limited to the choices
/// exposed on the Configure screen; folder, proxy and archive stay global in
/// Settings so a preset cannot silently override them.
class DownloadPreset {
  const DownloadPreset({
    required this.id,
    required this.name,
    required this.videoMode,
    required this.maxHeight,
    required this.audioFormat,
    required this.audioBitrate,
    required this.embedSubtitles,
    required this.embedMetadata,
    this.formatSelector,
    this.sitePattern = '',
  });

  factory DownloadPreset.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String?;
    if (name == null || name.trim().isEmpty) {
      throw const FormatException('preset name');
    }
    // A restored or hand-edited preset may hold values the dropdowns do not
    // offer, which would trip their assert. Coerce to the known choices.
    const heights = [0, 2160, 1440, 1080, 720, 480, 360];
    const audioFormats = ['mp3', 'm4a', 'opus', 'flac', 'best'];
    const audioBitrates = ['128', '192', '256', '320'];
    final height = (json['maxHeight'] as num?)?.toInt() ?? 720;
    final format = json['audioFormat'] as String? ?? 'mp3';
    final bitrate = json['audioBitrate'] as String? ?? '192';
    return DownloadPreset(
      id: json['id'] as String? ?? '',
      name: name,
      videoMode: (json['videoMode'] as bool?) ?? true,
      maxHeight: heights.contains(height) ? height : 720,
      audioFormat: audioFormats.contains(format) ? format : 'mp3',
      audioBitrate: audioBitrates.contains(bitrate) ? bitrate : '192',
      embedSubtitles: (json['embedSubtitles'] as bool?) ?? true,
      embedMetadata: (json['embedMetadata'] as bool?) ?? true,
      formatSelector: json['formatSelector'] as String?,
      sitePattern: json['sitePattern'] is String
          ? (json['sitePattern'] as String).trim()
          : '',
    );
  }

  final String id;
  final String name;
  final bool videoMode;
  final int maxHeight;
  final String audioFormat;
  final String audioBitrate;
  final bool embedSubtitles;
  final bool embedMetadata;
  final String? formatSelector;

  /// Optional host pattern (for example "youtube.com"). When set and the
  /// probe URL matches, Configure applies this preset automatically.
  final String sitePattern;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'videoMode': videoMode,
    'maxHeight': maxHeight,
    'audioFormat': audioFormat,
    'audioBitrate': audioBitrate,
    'embedSubtitles': embedSubtitles,
    'embedMetadata': embedMetadata,
    'formatSelector': formatSelector,
    'sitePattern': sitePattern,
  };
}

/// First preset whose [DownloadPreset.sitePattern] matches the host of
/// [url], or null. A pattern matches the host exactly or as a parent
/// domain (suffix after a dot), so "youtube.com" also covers
/// "music.youtube.com" but never "notyoutube.com". Presets without a
/// pattern never match.
DownloadPreset? presetForUrl(List<DownloadPreset> presets, String url) {
  final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
  if (host.isEmpty) return null;
  for (final preset in presets) {
    final pattern = preset.sitePattern.trim().toLowerCase();
    if (pattern.isEmpty) continue;
    if (host == pattern || host.endsWith('.$pattern')) return preset;
  }
  return null;
}

/// Persisted list of named Configure presets.
class PresetStore extends ChangeNotifier {
  PresetStore._(this._entries, this._file);

  static const int maxEntries = 30;

  List<DownloadPreset> _entries;
  final File _file;

  List<DownloadPreset> get entries => List.unmodifiable(_entries);

  static Future<PresetStore> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}presets.json');
    List<DownloadPreset> entries = [];
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is List) {
          entries = decoded
              .whereType<Map<String, dynamic>>()
              .map((item) {
                try {
                  return DownloadPreset.fromJson(item);
                } catch (_) {
                  return null;
                }
              })
              .whereType<DownloadPreset>()
              .where((preset) => preset.id.isNotEmpty)
              .toList();
          entries.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        }
      }
    } catch (_) {
      entries = [];
    }
    return PresetStore._(entries, file);
  }

  Future<void> add(DownloadPreset preset) async {
    // An empty id would be filtered out on the next load.
    if (preset.id.isEmpty) return;
    _entries
      ..removeWhere(
        (item) => item.name.toLowerCase() == preset.name.toLowerCase(),
      )
      ..add(preset);
    _entries.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    if (_entries.length > maxEntries) {
      // Never drop the preset that was just added, even if it sorts last.
      final others = _entries
          .where((item) => !identical(item, preset))
          .toList();
      _entries = [...others.take(maxEntries - 1), preset]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _entries.removeWhere((preset) => preset.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _entries.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> replaceAll(Iterable<DownloadPreset> entries) async {
    _entries = entries.where((preset) => preset.id.isNotEmpty).toList();
    _entries.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    if (_entries.length > maxEntries) {
      _entries = _entries.sublist(0, maxEntries);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(
        _file,
        jsonEncode([for (final preset in _entries) preset.toJson()]),
      );
    } catch (_) {
      // Non-fatal: presets just will not survive a restart.
    }
  }
}
