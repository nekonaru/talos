// Manual format picker for Talos. Lets the user choose a specific video
// and/or audio stream id from the formats reported by yt-dlp.
import 'package:flutter/material.dart';

import '../core/engine/models.dart';
import '../core/format.dart';
import '../gen/app_localizations.dart';
import '../widgets/section_label.dart';

class FormatSelectionScreen extends StatefulWidget {
  const FormatSelectionScreen({super.key, required this.probe, this.initialSelector});

  final MediaProbe probe;
  final String? initialSelector;

  @override
  State<FormatSelectionScreen> createState() => _FormatSelectionScreenState();
}

class _FormatSelectionScreenState extends State<FormatSelectionScreen> {
  String? _videoId;
  String? _audioId;
  // A muxed stream carries both, so it is selected on its own.
  String? _muxedId;

  /// A stored selector such as `bv*[height<=720]+ba` is not made of plain
  /// format ids. Keep it verbatim until the user deliberately picks a stream.
  bool _keepInitial = false;

  List<YtdlpFormat> get _videoFormats {
    // Video-only streams pair with an audio-only stream. Muxed formats have
    // their own audio and must not be combined with a separate audio id.
    final list = widget.probe.formats
        .where((f) => f.vcodec != 'none' && f.vcodec != 'images' && f.acodec == 'none' && f.ext.isNotEmpty)
        .toList();
    list.sort((a, b) {
      if (a.recommended != b.recommended) return a.recommended ? -1 : 1;
      return (b.height ?? 0).compareTo(a.height ?? 0);
    });
    return list;
  }

  List<YtdlpFormat> get _audioFormats {
    // Only audio-only streams belong here. Muxed formats (both codecs
    // present) would produce an invalid selector when combined with a video
    // id, and would download a video stream when picked alone.
    final list = widget.probe.formats
        .where((f) => f.acodec != 'none' && f.vcodec == 'none' && f.ext.isNotEmpty)
        .toList();
    list.sort((a, b) {
      if (a.recommended != b.recommended) return a.recommended ? -1 : 1;
      final av = a.abr ?? a.vbr ?? 0;
      final bv = b.abr ?? b.vbr ?? 0;
      return bv.compareTo(av);
    });
    return list;
  }

  /// Formats that already contain video and audio. Some sites only offer
  /// these, and then the manual mode used to be empty.
  List<YtdlpFormat> get _muxedFormats {
    final list = widget.probe.formats
        .where((f) => f.vcodec != 'none' && f.vcodec != 'images' && f.acodec != 'none' && f.ext.isNotEmpty)
        .toList();
    list.sort((a, b) {
      if (a.recommended != b.recommended) return a.recommended ? -1 : 1;
      return (b.height ?? 0).compareTo(a.height ?? 0);
    });
    return list;
  }

  bool get _bestMode =>
      !_keepInitial && _videoId == null && _audioId == null && _muxedId == null;

  String? get _selector {
    if (_keepInitial) return widget.initialSelector;
    if (_bestMode) return null;
    if (_muxedId != null) return _muxedId;
    if (_videoId != null && _audioId != null) return '$_videoId+$_audioId';
    return _videoId ?? _audioId;
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSelector;
    if (initial != null && initial.isNotEmpty) {
      final parts = initial.split('+');
      final vFormats = _videoFormats;
      final aFormats = _audioFormats;
      final mFormats = _muxedFormats;
      for (final p in parts) {
        if (vFormats.any((f) => f.id == p)) _videoId ??= p;
        if (aFormats.any((f) => f.id == p)) _audioId ??= p;
        if (mFormats.any((f) => f.id == p)) _muxedId ??= p;
      }
      // An id that matches no known format is left unselected rather than
      // forced into _videoId, which would build an invalid selector. Keep the
      // original value so reopening the picker does not silently clear it.
      if (_bestMode && initial.isNotEmpty) _keepInitial = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final videoFormats = _videoFormats;
    final audioFormats = _audioFormats;
    final muxedFormats = _muxedFormats;

    return Scaffold(
      appBar: AppBar(title: Text(l.formatSelection)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(widget.probe.title, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          Text(l.formatSelectionHint, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(l.formatAuto), icon: const Icon(Icons.auto_awesome)),
              ButtonSegment(value: false, label: Text(l.formatSelection), icon: const Icon(Icons.tune)),
            ],
            selected: {_bestMode},
            onSelectionChanged: (selection) {
              setState(() {
                _keepInitial = false;
                if (selection.first) {
                  _videoId = null;
                  _audioId = null;
                  _muxedId = null;
                } else {
                  if (videoFormats.isNotEmpty) _videoId ??= videoFormats.first.id;
                  if (audioFormats.isNotEmpty) _audioId ??= audioFormats.first.id;
                  // Muxed-only sites have nothing else to select.
                  if (_videoId == null && _audioId == null && muxedFormats.isNotEmpty) {
                    _muxedId ??= muxedFormats.first.id;
                  }
                }
              });
            },
          ),
          const SizedBox(height: 24),
          SectionLabel(l.filterVideo.toUpperCase()),
          for (final format in videoFormats)
            Semantics(
              checked: _videoId == format.id,
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                onTap: () => setState(() {
                  _keepInitial = false;
                  _muxedId = null;
                  _videoId = format.id;
                }),
                leading: Icon(_videoId == format.id ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: theme.colorScheme.primary, size: 20),
                title: Text(format.recommended ? '★ ${l.recommended} · ${format.resolution ?? format.note}  (${format.ext.toUpperCase()})' : '${format.resolution ?? format.note}  (${format.ext.toUpperCase()})'),
                subtitle: Text([
                  format.filesize != null ? formatBytes(format.filesize!) : l.unknownSize,
                  if (format.vcodec != null) format.vcodec!,
                  if (format.fps != null) '${format.fps} fps',
                ].join('  ·  '), style: theme.textTheme.bodySmall),
                dense: true,
              ),
            ),
          // Some sites only offer streams that already contain both tracks.
          if (videoFormats.isEmpty && muxedFormats.isNotEmpty)
            for (final format in muxedFormats)
              Semantics(
                checked: _muxedId == format.id,
                inMutuallyExclusiveGroup: true,
                child: ListTile(
                  onTap: () => setState(() {
                    _keepInitial = false;
                    _videoId = null;
                    _audioId = null;
                    _muxedId = format.id;
                  }),
                  leading: Icon(_muxedId == format.id ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: theme.colorScheme.primary, size: 20),
                  title: Text(format.recommended
                      ? '★ ${l.recommended} · ${format.resolution ?? format.note}  (${format.ext.toUpperCase()})'
                      : '${format.resolution ?? format.note}  (${format.ext.toUpperCase()})'),
                  subtitle: Text([
                    format.filesize != null ? formatBytes(format.filesize!) : l.unknownSize,
                    if (format.vcodec != null) format.vcodec!,
                    if (format.acodec != null) format.acodec!,
                  ].join('  ·  '), style: theme.textTheme.bodySmall),
                  dense: true,
                ),
              ),
          if (videoFormats.isEmpty && muxedFormats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l.noVideoFormats, style: theme.textTheme.bodyMedium),
            ),
          SectionLabel(l.filterAudio.toUpperCase()),
          for (final format in audioFormats)
            Semantics(
              checked: _audioId == format.id,
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                onTap: () => setState(() {
                  _keepInitial = false;
                  _muxedId = null;
                  _audioId = format.id;
                }),
                leading: Icon(_audioId == format.id ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: theme.colorScheme.primary, size: 20),
                title: Text(format.recommended ? '★ ${l.recommended} · ${format.resolution ?? format.note}  (${format.ext.toUpperCase()})' : '${format.resolution ?? format.note}  (${format.ext.toUpperCase()})'),
                subtitle: Text([
                  format.filesize != null ? formatBytes(format.filesize!) : l.unknownSize,
                  if (format.acodec != null) format.acodec!,
                  if (format.abr != null) '${format.abr!.toStringAsFixed(0)} kbps',
                ].join('  ·  '), style: theme.textTheme.bodySmall),
                dense: true,
              ),
            ),
          if (audioFormats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l.noAudioFormats, style: theme.textTheme.bodyMedium),
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              // An empty string means Auto; null means the sheet was
              // dismissed, so the caller can tell the two apart.
              onPressed: () => Navigator.of(context).pop(_selector ?? ''),
              icon: const Icon(Icons.check_rounded),
              label: Text(l.download),
            ),
          ),
        ],
      ),
    );
  }
}
