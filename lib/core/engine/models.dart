/// Data models exchanged between the UI and the download engine.
library;

class YtdlpFormat {
  YtdlpFormat({
    required this.id,
    required this.note,
    required this.ext,
    this.resolution,
    this.filesize,
    this.vcodec,
    this.acodec,
    this.abr,
    this.vbr,
    this.height,
    this.fps,
    this.recommended = false,
  });

  final String id;
  final String note;
  final String ext;
  final String? resolution;
  final int? filesize;
  final String? vcodec;
  final String? acodec;
  final double? abr;
  final double? vbr;
  final int? height;
  final double? fps;

  /// True for the format selected as the platform's recommended option.
  /// Picked at parse time: highest resolution video, prefer H.264/MP4;
  /// highest-bitrate and prefer AAC/M4A audio.
  final bool recommended;

  YtdlpFormat copyWith({bool? recommended}) => YtdlpFormat(
    id: id,
    note: note,
    ext: ext,
    resolution: resolution,
    filesize: filesize,
    vcodec: vcodec,
    acodec: acodec,
    abr: abr,
    vbr: vbr,
    height: height,
    fps: fps,
    recommended: recommended ?? this.recommended,
  );
}

class PlaylistEntry {
  PlaylistEntry({
    required this.index,
    required this.id,
    required this.title,
    this.url,
    this.duration,
  });

  final int index;
  final String id;
  final String title;
  final String? url;
  final Duration? duration;
}

class MediaProbe {
  MediaProbe({
    required this.title,
    required this.webpageUrl,
    required this.isPlaylist,
    this.uploader,
    this.thumbnail,
    this.duration,
    this.entries = const [],
    this.formats = const [],
    this.subtitleLangs = const [],
  });

  final String title;
  final String webpageUrl;
  final bool isPlaylist;
  final String? uploader;
  final String? thumbnail;
  final Duration? duration;
  final List<PlaylistEntry> entries;
  final List<YtdlpFormat> formats;

  /// Subtitle language codes the source actually offers, from the probe.
  /// Empty when the source has no subtitles (or the probe is old).
  final List<String> subtitleLangs;
}

/// Transport options shared by probing and downloading. A site that needs
/// cookies or extra headers to list formats must not fail at the probe
/// stage while the download itself would work, so both paths use the same
/// values from Settings.
class ProbeTransport {
  const ProbeTransport({
    this.proxy = '',
    this.cookiesPath = '',
    this.userAgent = '',
    this.customHeaders = '',
    this.forceIpv4 = false,
  });

  final String proxy;
  final String cookiesPath;
  final String userAgent;

  /// Extra HTTP headers, one per line, as the download path sends them.
  final String customHeaders;
  final bool forceIpv4;
}

class DownloadRequest {
  DownloadRequest({
    required this.url,
    required this.videoMode,
    required this.outputDir,
    this.maxHeight,
    this.audioFormat = 'mp3',
    this.audioBitrate = '192',
    this.embedSubtitles = true,
    this.embedMetadata = true,
    this.filenameTemplate = '%(title)s.%(ext)s',
    this.proxy = '',
    this.rateLimit = '',
    this.useAria2 = false,
    this.concurrentFragments = 4,
    this.playlistItems,
    this.playlistOrder,
    this.includePlaylist = true,
    this.ffmpegPath = '',
    this.sponsorBlockCategories = '',
    this.cookiesPath = '',
    this.subtitleLanguage = '',
    this.formatSelector = '',
    this.restrictFilenames = false,
    this.downloadArchive = '',
    this.cropArtwork = false,
    this.subtitleFormat = '',
    this.clipStartSeconds,
    this.clipEndSeconds,
    this.forceIpv4 = false,
    this.remuxContainer = '',
    this.maxFilesize = '',
    this.userAgent = '',
    this.formatSort = '',
    this.downloadSubtitles = true,
    this.autoSubtitle = false,
    this.keepSubtitles = false,
    this.outputFilename,
    this.customHeaders = '',
    this.scheduledAtMs,
  });

  final String url;
  final bool videoMode;
  final String outputDir;

  /// Null or 0 means "best available".
  final int? maxHeight;
  final String audioFormat;
  final String audioBitrate;
  final bool embedSubtitles;
  final bool embedMetadata;
  final String filenameTemplate;
  final String proxy;
  final String rateLimit;
  final bool useAria2;
  final int concurrentFragments;

  /// yt-dlp --playlist-items style selection, for example "1-3,7".
  /// Null means "everything in the playlist".
  final String? playlistItems;

  /// "reverse" or "shuffle" to change the download order of the selected
  /// entries. Null or "normal" keeps the playlist order. The index list is a
  /// filter, so the order must be applied by yt-dlp, not by reordering it.
  final String? playlistOrder;
  final bool includePlaylist;

  /// Empty means "detect ffmpeg from PATH".
  final String ffmpegPath;

  /// Comma-separated SponsorBlock categories to strip, for example "sponsor,selfpromo". Empty disables.
  final String sponsorBlockCategories;

  /// Path to a Netscape-format cookies file. Empty disables.
  final String cookiesPath;

  /// Subtitle language code such as en or id. Empty means default.
  final String subtitleLanguage;

  /// A yt-dlp format selector such as `137+140` or `bestaudio`. Empty means default.
  final String formatSelector;

  /// Restrict filenames to ASCII and basic safety.
  final bool restrictFilenames;

  /// Uses a yt-dlp archive file to avoid re-downloading already-fetched items.
  final String downloadArchive;

  /// Crops square artwork for audio cover embed.
  final bool cropArtwork;

  /// Subtitle conversion target format code, for example `srt` or `ass`. Empty keeps source.
  final String subtitleFormat;

  /// Download only the section between two times, in seconds. Both null means the whole video.
  final int? clipStartSeconds;
  final int? clipEndSeconds;

  /// Force IPv4 instead of letting the OS pick.
  final bool forceIpv4;

  /// Remux output container, for example `mp4`, `mkv` or `webm`. Empty means no remux.
  final String remuxContainer;

  /// Maximum file size, for example `50M`. Empty or `0` disables.
  final String maxFilesize;

  /// Custom HTTP User-Agent. Empty means default.
  final String userAgent;

  /// yt-dlp format sort string, for example `ext,res`. Empty means default order.
  final String formatSort;

  /// Whether to download and embed subtitles.
  final bool downloadSubtitles;

  /// Also fetch auto-generated subtitles when no official sub exists.
  final bool autoSubtitle;

  /// Keep subtitle sidecar files on disk after embedding.
  final bool keepSubtitles;

  /// When non-null and non-empty, overrides [filenameTemplate] so the user
  /// can rename the output file before download. Either a full file name
  /// with its extension (for example "My Video.mp4"), or a name template
  /// that keeps yt-dlp's extension placeholder (for example
  /// "Title(1).%(ext)s"), which the app uses to force unique names for
  /// repeated downloads of the same media.
  final String? outputFilename;

  /// Newline-separated HTTP headers in `Name: value` form, passed to yt-dlp
  /// with --add-headers. Useful for sites that require a Referer.
  final String customHeaders;

  /// Wall-clock time in milliseconds before this task may start. Null means
  /// start as soon as the queue reaches it.
  final int? scheduledAtMs;

  DownloadRequest copyWith({
    String? outputFilename,
    bool clearOutputFilename = false,
    String? outputDir,
    String? ffmpegPath,
    String? filenameTemplate,
    int? scheduledAtMs,
    bool clearSchedule = false,
  }) => DownloadRequest(
    url: url,
    videoMode: videoMode,
    outputDir: outputDir ?? this.outputDir,
    maxHeight: maxHeight,
    audioFormat: audioFormat,
    audioBitrate: audioBitrate,
    embedSubtitles: embedSubtitles,
    embedMetadata: embedMetadata,
    filenameTemplate: filenameTemplate ?? this.filenameTemplate,
    proxy: proxy,
    rateLimit: rateLimit,
    useAria2: useAria2,
    concurrentFragments: concurrentFragments,
    playlistItems: playlistItems,
    playlistOrder: playlistOrder,
    includePlaylist: includePlaylist,
    ffmpegPath: ffmpegPath ?? this.ffmpegPath,
    sponsorBlockCategories: sponsorBlockCategories,
    cookiesPath: cookiesPath,
    subtitleLanguage: subtitleLanguage,
    formatSelector: formatSelector,
    restrictFilenames: restrictFilenames,
    downloadArchive: downloadArchive,
    cropArtwork: cropArtwork,
    subtitleFormat: subtitleFormat,
    clipStartSeconds: clipStartSeconds,
    clipEndSeconds: clipEndSeconds,
    forceIpv4: forceIpv4,
    remuxContainer: remuxContainer,
    maxFilesize: maxFilesize,
    userAgent: userAgent,
    formatSort: formatSort,
    downloadSubtitles: downloadSubtitles,
    autoSubtitle: autoSubtitle,
    keepSubtitles: keepSubtitles,
    outputFilename: clearOutputFilename
        ? null
        : (outputFilename ?? this.outputFilename),
    customHeaders: customHeaders,
    scheduledAtMs: clearSchedule ? null : (scheduledAtMs ?? this.scheduledAtMs),
  );

  Map<String, dynamic> toJson() => {
    'url': url,
    'videoMode': videoMode,
    'outputDir': outputDir,
    'maxHeight': maxHeight,
    'audioFormat': audioFormat,
    'audioBitrate': audioBitrate,
    'embedSubtitles': embedSubtitles,
    'embedMetadata': embedMetadata,
    'filenameTemplate': filenameTemplate,
    'proxy': proxy,
    'rateLimit': rateLimit,
    'useAria2': useAria2,
    'concurrentFragments': concurrentFragments,
    'playlistItems': playlistItems,
    'playlistOrder': playlistOrder,
    'includePlaylist': includePlaylist,
    'ffmpegPath': ffmpegPath,
    'sponsorBlockCategories': sponsorBlockCategories,
    'cookiesPath': cookiesPath,
    'subtitleLanguage': subtitleLanguage,
    'formatSelector': formatSelector,
    'restrictFilenames': restrictFilenames,
    'downloadArchive': downloadArchive,
    'cropArtwork': cropArtwork,
    'subtitleFormat': subtitleFormat,
    'clipStartSeconds': clipStartSeconds,
    'clipEndSeconds': clipEndSeconds,
    'forceIpv4': forceIpv4,
    'remuxContainer': remuxContainer,
    'maxFilesize': maxFilesize,
    'userAgent': userAgent,
    'formatSort': formatSort,
    'downloadSubtitles': downloadSubtitles,
    'autoSubtitle': autoSubtitle,
    'keepSubtitles': keepSubtitles,
    'outputFilename': outputFilename,
    'customHeaders': customHeaders,
    'scheduledAtMs': scheduledAtMs,
  };

  /// Decodes a queued request. A persisted value can come from an older build
  /// or a hand-edited file, so every field falls back to a safe default.
  factory DownloadRequest.fromJson(Map<String, dynamic> json) {
    final url = json['url'] as String?;
    final outputDir = json['outputDir'] as String?;
    if (url == null || url.isEmpty || outputDir == null || outputDir.isEmpty) {
      throw const FormatException(
        'Queued download has no URL or output directory',
      );
    }
    int? integer(String key) => (json[key] as num?)?.toInt();
    String text(String key, String fallback) =>
        (json[key] as String?) ?? fallback;
    bool flag(String key, bool fallback) => json[key] as bool? ?? fallback;
    return DownloadRequest(
      url: url,
      videoMode: flag('videoMode', true),
      outputDir: outputDir,
      maxHeight: integer('maxHeight'),
      audioFormat: text('audioFormat', 'mp3'),
      audioBitrate: text('audioBitrate', '192'),
      embedSubtitles: flag('embedSubtitles', true),
      embedMetadata: flag('embedMetadata', true),
      filenameTemplate: text('filenameTemplate', '%(title)s.%(ext)s'),
      proxy: text('proxy', ''),
      rateLimit: text('rateLimit', ''),
      useAria2: flag('useAria2', false),
      concurrentFragments: integer('concurrentFragments') ?? 4,
      playlistItems: json['playlistItems'] as String?,
      playlistOrder: json['playlistOrder'] as String?,
      includePlaylist: flag('includePlaylist', true),
      ffmpegPath: text('ffmpegPath', ''),
      sponsorBlockCategories: text('sponsorBlockCategories', ''),
      cookiesPath: text('cookiesPath', ''),
      subtitleLanguage: text('subtitleLanguage', ''),
      formatSelector: text('formatSelector', ''),
      restrictFilenames: flag('restrictFilenames', false),
      downloadArchive: text('downloadArchive', ''),
      cropArtwork: flag('cropArtwork', false),
      subtitleFormat: text('subtitleFormat', ''),
      clipStartSeconds: integer('clipStartSeconds'),
      clipEndSeconds: integer('clipEndSeconds'),
      forceIpv4: flag('forceIpv4', false),
      remuxContainer: text('remuxContainer', ''),
      maxFilesize: text('maxFilesize', ''),
      userAgent: text('userAgent', ''),
      formatSort: text('formatSort', ''),
      downloadSubtitles: flag('downloadSubtitles', true),
      autoSubtitle: flag('autoSubtitle', false),
      keepSubtitles: flag('keepSubtitles', false),
      outputFilename: json['outputFilename'] as String?,
      customHeaders: text('customHeaders', ''),
      scheduledAtMs: integer('scheduledAtMs'),
    );
  }
}

enum TaskStatus { queued, running, paused, completed, failed, cancelled }

class EngineProgress {
  EngineProgress({
    this.fraction,
    this.stage,
    this.downloadedBytes,
    this.totalBytes,
    this.speedBytesPerSecond,
    this.etaSeconds,
    this.outputPath,
    this.error,
    this.playlistIndex,
    this.playlistCount,
  });

  final double? fraction;
  final String? stage;
  final int? downloadedBytes;
  final int? totalBytes;
  final double? speedBytesPerSecond;
  final double? etaSeconds;
  final String? outputPath;
  final String? error;
  final int? playlistIndex;
  final int? playlistCount;
}

class EngineStatus {
  EngineStatus({
    required this.ready,
    required this.version,
    required this.ffmpegPath,
    required this.managed,
  });

  final bool ready;
  final String? version;
  final String? ffmpegPath;

  /// True when the app downloaded its own copy of yt-dlp.
  final bool managed;
}
