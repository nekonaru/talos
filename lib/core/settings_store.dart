import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';
import 'theme.dart';

/// Test-friendly shape for settings. Everything persists to one JSON file
/// in the application support directory.
class TalosSettings {
  TalosSettings({
    this.themeMode = 'system',
    this.accent = 'bronze',
    this.downloadFolder,
    this.downloadFolderSAF = '',
    this.filenameTemplate = '%(title)s.%(ext)s',
    this.defaultMaxHeight = 720,
    this.defaultAudioFormat = 'mp3',
    this.defaultAudioBitrate = '192',
    this.proxy = '',
    this.rateLimit = '',
    this.useAria2 = false,
    this.concurrentFragments = 4,
    this.embedSubtitles = true,
    this.embedMetadata = true,
    this.ffmpegPath = '',
    this.sponsorBlockEnabled = false,
    this.sponsorBlockCategories = 'sponsor',
    this.cookiesPath = '',
    this.subtitleLanguage = 'en',
    this.privateMode = false,
    this.restrictFilenames = false,
    this.downloadArchive = false,
    this.cropArtwork = false,
    this.subtitleFormat = '',
    this.clipStartSeconds,
    this.clipEndSeconds,
    this.forceIpv4 = false,
    this.remuxContainer = '',
    this.maxFilesize = '',
    this.userAgent = '',
    this.formatSort = '',
    this.autoUpdateEngine = false,
    this.videoFolder,
    this.audioFolder,
    this.engineChannel = 'stable',
    this.autoRetryAttempts = 1,
    this.downloadNotification = true,
    this.downloadSubtitles = true,
    this.autoSubtitle = false,
    this.keepSubtitles = false,
    this.customCommandDirectory,
    this.historyRetentionDays = 0,
    this.wifiOnly = false,
    this.customHeaders = '',
    this.queuePaused = false,
    this.quietHoursEnabled = false,
    this.quietStartHour = 22,
    this.quietEndHour = 6,
    this.batterySaverEnabled = false,
    this.batteryThreshold = 20,
    this.folderRules = '',
    this.retryBackoff = 'linear',
    this.stallTimeoutMinutes = 0,
    this.autoOpen = false,
    this.autoShare = false,
    this.autoFavorite = false,
    this.autoCleanTemp = false,
    this.lastSeenVersion = '',
    this.chargingOnly = false,
    this.setupChecklistDone = false,
    this.compactCards = false,
    this.hapticsEnabled = true,
    this.minFreeSpaceMb = 0,
    this.textScalePercent = 100,
    this.autoDeleteFilesAfterDays = 0,
    this.finishedGridView = false,
    this.localeOverride = 'system',
    this.reduceMotion = false,
    this.amoledTheme = false,
    this.autoBackup = false,
    this.minimizeToTray = false,
    this.queueConcurrency = 1,
  });

  factory TalosSettings.fromJson(Map<String, dynamic> json) {
    // Persisted values may come from an older build, a backup from another
    // platform or a hand-edited file. Every field is read defensively so one
    // wrong type cannot discard all the others.
    String? str(String key) {
      final value = json[key];
      return value is String ? value : null;
    }

    int? number(String key) {
      final value = json[key];
      return value is num ? value.toInt() : null;
    }

    bool boolean(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    // Normalize fixed-choice fields so a stale value can never crash a
    // DropdownButton with "value not in items".
    String choice(String? value, List<String> allowed, String fallback) =>
        value != null && allowed.contains(value) ? value : fallback;
    int intChoice(int? value, List<int> allowed, int fallback) =>
        value != null && allowed.contains(value) ? value : fallback;
    return TalosSettings(
      themeMode: choice(str('themeMode'), const [
        'system',
        'light',
        'dark',
      ], 'system'),
      accent: choice(str('accent'), [
        for (final accent in TalosAccent.values) accent.name,
      ], 'bronze'),
      downloadFolder: str('downloadFolder'),
      downloadFolderSAF: str('downloadFolderSAF') ?? '',
      filenameTemplate: str('filenameTemplate') ?? '%(title)s.%(ext)s',
      defaultMaxHeight: intChoice(number('defaultMaxHeight'), const [
        0,
        2160,
        1440,
        1080,
        720,
        480,
        360,
      ], 720),
      defaultAudioFormat: choice(str('defaultAudioFormat'), const [
        'mp3',
        'm4a',
        'opus',
        'flac',
        'best',
      ], 'mp3'),
      defaultAudioBitrate: choice(str('defaultAudioBitrate'), const [
        '128',
        '192',
        '256',
        '320',
      ], '192'),
      proxy: str('proxy') ?? '',
      rateLimit: str('rateLimit') ?? '',
      useAria2: boolean('useAria2', false),
      concurrentFragments: intChoice(number('concurrentFragments'), const [
        1,
        2,
        4,
        8,
        16,
      ], 4),
      embedSubtitles: boolean('embedSubtitles', true),
      embedMetadata: boolean('embedMetadata', true),
      ffmpegPath: str('ffmpegPath') ?? '',
      sponsorBlockEnabled: boolean('sponsorBlockEnabled', false),
      sponsorBlockCategories: str('sponsorBlockCategories') ?? 'sponsor',
      cookiesPath: str('cookiesPath') ?? '',
      subtitleLanguage: str('subtitleLanguage') ?? 'en',
      privateMode: boolean('privateMode', false),
      restrictFilenames: boolean('restrictFilenames', false),
      downloadArchive: boolean('downloadArchive', false),
      cropArtwork: boolean('cropArtwork', false),
      subtitleFormat: str('subtitleFormat') ?? '',
      clipStartSeconds: number('clipStartSeconds'),
      clipEndSeconds: number('clipEndSeconds'),
      forceIpv4: boolean('forceIpv4', false),
      remuxContainer: choice(str('remuxContainer'), const [
        '',
        'mp4',
        'mkv',
        'webm',
      ], ''),
      maxFilesize: str('maxFilesize') ?? '',
      userAgent: str('userAgent') ?? '',
      formatSort: str('formatSort') ?? '',
      videoFolder: str('videoFolder'),
      audioFolder: str('audioFolder'),
      autoUpdateEngine: boolean('autoUpdateEngine', false),
      engineChannel: choice(str('engineChannel'), const [
        'stable',
        'nightly',
      ], 'stable'),
      autoRetryAttempts: intChoice(number('autoRetryAttempts'), const [
        0,
        1,
        2,
        3,
      ], 1),
      downloadNotification: boolean('downloadNotification', true),
      downloadSubtitles: boolean('downloadSubtitles', true),
      autoSubtitle: boolean('autoSubtitle', false),
      keepSubtitles: boolean('keepSubtitles', false),
      customCommandDirectory: str('customCommandDirectory'),
      historyRetentionDays: intChoice(number('historyRetentionDays'), const [
        0,
        7,
        30,
        90,
      ], 0),
      wifiOnly: boolean('wifiOnly', false),
      customHeaders: str('customHeaders') ?? '',
      queuePaused: boolean('queuePaused', false),
      quietHoursEnabled: boolean('quietHoursEnabled', false),
      quietStartHour: intChoice(
        number('quietStartHour'),
        List<int>.generate(24, (i) => i),
        22,
      ),
      quietEndHour: intChoice(
        number('quietEndHour'),
        List<int>.generate(24, (i) => i),
        6,
      ),
      batterySaverEnabled: boolean('batterySaverEnabled', false),
      batteryThreshold: intChoice(number('batteryThreshold'), const [
        5,
        10,
        20,
        30,
      ], 20),
      folderRules: str('folderRules') ?? '',
      retryBackoff: choice(str('retryBackoff'), const [
        'linear',
        'exponential',
      ], 'linear'),
      stallTimeoutMinutes: intChoice(number('stallTimeoutMinutes'), const [
        0,
        2,
        5,
        10,
        30,
      ], 0),
      autoOpen: boolean('autoOpen', false),
      autoShare: boolean('autoShare', false),
      autoFavorite: boolean('autoFavorite', false),
      autoCleanTemp: boolean('autoCleanTemp', false),
      lastSeenVersion: str('lastSeenVersion') ?? '',
      chargingOnly: boolean('chargingOnly', false),
      setupChecklistDone: boolean('setupChecklistDone', false),
      compactCards: boolean('compactCards', false),
      hapticsEnabled: boolean('hapticsEnabled', true),
      minFreeSpaceMb: intChoice(number('minFreeSpaceMb'), const [
        0,
        500,
        1000,
        5000,
      ], 0),
      textScalePercent: intChoice(number('textScalePercent'), const [
        100,
        110,
        125,
        150,
      ], 100),
      autoDeleteFilesAfterDays: intChoice(
        number('autoDeleteFilesAfterDays'),
        const [0, 30, 90, 365],
        0,
      ),
      finishedGridView: boolean('finishedGridView', false),
      localeOverride: choice(str('localeOverride'), const [
        'system',
        'en',
        'id',
      ], 'system'),
      reduceMotion: boolean('reduceMotion', false),
      amoledTheme: boolean('amoledTheme', false),
      autoBackup: boolean('autoBackup', false),
      minimizeToTray: boolean('minimizeToTray', false),
      queueConcurrency: intChoice(number('queueConcurrency'), const [
        1,
        2,
        3,
      ], 1),
    );
  }

  String themeMode;
  String accent;
  String? downloadFolder;
  String downloadFolderSAF;
  String filenameTemplate;
  int defaultMaxHeight;
  String defaultAudioFormat;
  String defaultAudioBitrate;
  String proxy;
  String rateLimit;
  bool useAria2;
  int concurrentFragments;
  bool embedSubtitles;
  bool embedMetadata;
  String ffmpegPath;
  bool sponsorBlockEnabled;
  String sponsorBlockCategories;
  String cookiesPath;
  String subtitleLanguage;
  bool privateMode;
  bool restrictFilenames;
  bool downloadArchive;
  bool cropArtwork;
  String subtitleFormat;
  int? clipStartSeconds;
  int? clipEndSeconds;
  bool forceIpv4;
  String remuxContainer;
  String maxFilesize;
  String userAgent;
  String formatSort;
  String? videoFolder;
  String? audioFolder;
  bool autoUpdateEngine;
  String engineChannel;
  int autoRetryAttempts;
  bool downloadNotification;
  bool downloadSubtitles;
  bool autoSubtitle;
  bool keepSubtitles;
  String? customCommandDirectory;
  int historyRetentionDays;
  bool wifiOnly;
  String customHeaders;
  bool queuePaused;
  bool quietHoursEnabled;
  int quietStartHour;
  int quietEndHour;
  bool batterySaverEnabled;
  int batteryThreshold;
  String folderRules;
  String retryBackoff;
  int stallTimeoutMinutes;
  bool autoOpen;
  bool autoShare;
  bool autoFavorite;
  bool autoCleanTemp;
  String lastSeenVersion;
  bool chargingOnly;
  bool setupChecklistDone;
  bool compactCards;
  bool hapticsEnabled;
  int minFreeSpaceMb;
  int textScalePercent;

  /// When above zero, finished files (and their history rows) older than
  /// this many days are deleted automatically. Zero keeps everything.
  int autoDeleteFilesAfterDays;
  bool finishedGridView;

  /// In-app language: 'system', 'en', or 'id'. Null locale follows the OS.
  String localeOverride;

  /// In-app reduce-motion switch. When true, Talos animations are disabled
  /// even if the OS allows them.
  bool reduceMotion;

  /// True-black palette for dark mode (AMOLED screens). Ignored in light
  /// mode.
  bool amoledTheme;

  /// Weekly automatic backup of the full JSON backup into the downloads
  /// folder. Off by default.
  bool autoBackup;

  /// Desktop only: closing the window hides it to the tray instead of
  /// quitting. Off by default; enabling creates the tray icon.
  bool minimizeToTray;

  /// How many downloads may run at once on desktop (1 to 3). Android
  /// always runs one at a time because its embedded engine serializes
  /// downloads internally. Default 1 keeps the historical behavior.
  int queueConcurrency;

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode,
    'accent': accent,
    'downloadFolder': downloadFolder,
    'downloadFolderSAF': downloadFolderSAF,
    'filenameTemplate': filenameTemplate,
    'defaultMaxHeight': defaultMaxHeight,
    'defaultAudioFormat': defaultAudioFormat,
    'defaultAudioBitrate': defaultAudioBitrate,
    'proxy': proxy,
    'rateLimit': rateLimit,
    'useAria2': useAria2,
    'concurrentFragments': concurrentFragments,
    'embedSubtitles': embedSubtitles,
    'embedMetadata': embedMetadata,
    'ffmpegPath': ffmpegPath,
    'sponsorBlockEnabled': sponsorBlockEnabled,
    'sponsorBlockCategories': sponsorBlockCategories,
    'cookiesPath': cookiesPath,
    'subtitleLanguage': subtitleLanguage,
    'privateMode': privateMode,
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
    'videoFolder': videoFolder,
    'audioFolder': audioFolder,
    'autoUpdateEngine': autoUpdateEngine,
    'engineChannel': engineChannel,
    'autoRetryAttempts': autoRetryAttempts,
    'downloadNotification': downloadNotification,
    'downloadSubtitles': downloadSubtitles,
    'autoSubtitle': autoSubtitle,
    'keepSubtitles': keepSubtitles,
    'customCommandDirectory': customCommandDirectory,
    'historyRetentionDays': historyRetentionDays,
    'wifiOnly': wifiOnly,
    'customHeaders': customHeaders,
    'queuePaused': queuePaused,
    'quietHoursEnabled': quietHoursEnabled,
    'quietStartHour': quietStartHour,
    'quietEndHour': quietEndHour,
    'batterySaverEnabled': batterySaverEnabled,
    'batteryThreshold': batteryThreshold,
    'folderRules': folderRules,
    'retryBackoff': retryBackoff,
    'stallTimeoutMinutes': stallTimeoutMinutes,
    'autoOpen': autoOpen,
    'autoShare': autoShare,
    'autoFavorite': autoFavorite,
    'autoCleanTemp': autoCleanTemp,
    'lastSeenVersion': lastSeenVersion,
    'chargingOnly': chargingOnly,
    'setupChecklistDone': setupChecklistDone,
    'compactCards': compactCards,
    'hapticsEnabled': hapticsEnabled,
    'minFreeSpaceMb': minFreeSpaceMb,
    'textScalePercent': textScalePercent,
    'autoDeleteFilesAfterDays': autoDeleteFilesAfterDays,
    'finishedGridView': finishedGridView,
    'localeOverride': localeOverride,
    'reduceMotion': reduceMotion,
    'amoledTheme': amoledTheme,
    'autoBackup': autoBackup,
    'minimizeToTray': minimizeToTray,
    'queueConcurrency': queueConcurrency,
  };

  ThemeMode get theme => switch (themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  /// Explicit in-app locale, or null to follow the system language.
  Locale? get locale => switch (localeOverride) {
    'en' => const Locale('en'),
    'id' => const Locale('id'),
    _ => null,
  };

  TalosAccent get accentValue => TalosAccent.values.firstWhere(
    (a) => a.name == accent,
    orElse: () => TalosAccent.bronze,
  );

  TalosSettings copyWith({
    String? themeMode,
    String? accent,
    String? downloadFolder,
    String? downloadFolderSAF,
    bool clearDownloadFolder = false,
    bool clearVideoFolder = false,
    bool clearAudioFolder = false,
    bool clearCustomCommandDirectory = false,
    bool clearClipRange = false,
    bool clearClipStart = false,
    bool clearClipEnd = false,
    String? filenameTemplate,
    int? defaultMaxHeight,
    String? defaultAudioFormat,
    String? defaultAudioBitrate,
    String? proxy,
    String? rateLimit,
    bool? useAria2,
    int? concurrentFragments,
    bool? embedSubtitles,
    bool? embedMetadata,
    String? ffmpegPath,
    bool? sponsorBlockEnabled,
    String? sponsorBlockCategories,
    String? cookiesPath,
    String? subtitleLanguage,
    bool? privateMode,
    bool? restrictFilenames,
    bool? downloadArchive,
    bool? cropArtwork,
    String? subtitleFormat,
    int? clipStartSeconds,
    int? clipEndSeconds,
    bool? forceIpv4,
    String? remuxContainer,
    String? maxFilesize,
    String? userAgent,
    String? formatSort,
    String? videoFolder,
    String? audioFolder,
    bool? autoUpdateEngine,
    String? engineChannel,
    int? autoRetryAttempts,
    bool? downloadNotification,
    bool? downloadSubtitles,
    bool? autoSubtitle,
    bool? keepSubtitles,
    String? customCommandDirectory,
    int? historyRetentionDays,
    bool? wifiOnly,
    String? customHeaders,
    bool? queuePaused,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? batterySaverEnabled,
    int? batteryThreshold,
    String? folderRules,
    String? retryBackoff,
    int? stallTimeoutMinutes,
    bool? autoOpen,
    bool? autoShare,
    bool? autoFavorite,
    bool? autoCleanTemp,
    String? lastSeenVersion,
    bool? chargingOnly,
    bool? setupChecklistDone,
    bool? compactCards,
    bool? hapticsEnabled,
    int? minFreeSpaceMb,
    int? textScalePercent,
    int? autoDeleteFilesAfterDays,
    bool? finishedGridView,
    String? localeOverride,
    bool? reduceMotion,
    bool? amoledTheme,
    bool? autoBackup,
    bool? minimizeToTray,
    int? queueConcurrency,
  }) {
    return TalosSettings(
      themeMode: themeMode ?? this.themeMode,
      accent: accent ?? this.accent,
      downloadFolder: clearDownloadFolder
          ? null
          : (downloadFolder ?? this.downloadFolder),
      downloadFolderSAF: downloadFolderSAF ?? this.downloadFolderSAF,
      filenameTemplate: filenameTemplate ?? this.filenameTemplate,
      defaultMaxHeight: defaultMaxHeight ?? this.defaultMaxHeight,
      defaultAudioFormat: defaultAudioFormat ?? this.defaultAudioFormat,
      defaultAudioBitrate: defaultAudioBitrate ?? this.defaultAudioBitrate,
      proxy: proxy ?? this.proxy,
      rateLimit: rateLimit ?? this.rateLimit,
      useAria2: useAria2 ?? this.useAria2,
      concurrentFragments: concurrentFragments ?? this.concurrentFragments,
      embedSubtitles: embedSubtitles ?? this.embedSubtitles,
      embedMetadata: embedMetadata ?? this.embedMetadata,
      ffmpegPath: ffmpegPath ?? this.ffmpegPath,
      sponsorBlockEnabled: sponsorBlockEnabled ?? this.sponsorBlockEnabled,
      sponsorBlockCategories:
          sponsorBlockCategories ?? this.sponsorBlockCategories,
      cookiesPath: cookiesPath ?? this.cookiesPath,
      subtitleLanguage: subtitleLanguage ?? this.subtitleLanguage,
      privateMode: privateMode ?? this.privateMode,
      restrictFilenames: restrictFilenames ?? this.restrictFilenames,
      downloadArchive: downloadArchive ?? this.downloadArchive,
      cropArtwork: cropArtwork ?? this.cropArtwork,
      subtitleFormat: subtitleFormat ?? this.subtitleFormat,
      clipStartSeconds: clearClipRange || clearClipStart
          ? null
          : (clipStartSeconds ?? this.clipStartSeconds),
      clipEndSeconds: clearClipRange || clearClipEnd
          ? null
          : (clipEndSeconds ?? this.clipEndSeconds),
      forceIpv4: forceIpv4 ?? this.forceIpv4,
      remuxContainer: remuxContainer ?? this.remuxContainer,
      maxFilesize: maxFilesize ?? this.maxFilesize,
      userAgent: userAgent ?? this.userAgent,
      formatSort: formatSort ?? this.formatSort,
      videoFolder: clearVideoFolder ? null : (videoFolder ?? this.videoFolder),
      audioFolder: clearAudioFolder ? null : (audioFolder ?? this.audioFolder),
      autoUpdateEngine: autoUpdateEngine ?? this.autoUpdateEngine,
      engineChannel: engineChannel ?? this.engineChannel,
      autoRetryAttempts: autoRetryAttempts ?? this.autoRetryAttempts,
      downloadNotification: downloadNotification ?? this.downloadNotification,
      downloadSubtitles: downloadSubtitles ?? this.downloadSubtitles,
      autoSubtitle: autoSubtitle ?? this.autoSubtitle,
      keepSubtitles: keepSubtitles ?? this.keepSubtitles,
      customCommandDirectory: clearCustomCommandDirectory
          ? null
          : (customCommandDirectory ?? this.customCommandDirectory),
      historyRetentionDays: historyRetentionDays ?? this.historyRetentionDays,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      customHeaders: customHeaders ?? this.customHeaders,
      queuePaused: queuePaused ?? this.queuePaused,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      batterySaverEnabled: batterySaverEnabled ?? this.batterySaverEnabled,
      batteryThreshold: batteryThreshold ?? this.batteryThreshold,
      folderRules: folderRules ?? this.folderRules,
      retryBackoff: retryBackoff ?? this.retryBackoff,
      stallTimeoutMinutes: stallTimeoutMinutes ?? this.stallTimeoutMinutes,
      autoOpen: autoOpen ?? this.autoOpen,
      autoShare: autoShare ?? this.autoShare,
      autoFavorite: autoFavorite ?? this.autoFavorite,
      autoCleanTemp: autoCleanTemp ?? this.autoCleanTemp,
      lastSeenVersion: lastSeenVersion ?? this.lastSeenVersion,
      chargingOnly: chargingOnly ?? this.chargingOnly,
      setupChecklistDone: setupChecklistDone ?? this.setupChecklistDone,
      compactCards: compactCards ?? this.compactCards,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      minFreeSpaceMb: minFreeSpaceMb ?? this.minFreeSpaceMb,
      textScalePercent: textScalePercent ?? this.textScalePercent,
      autoDeleteFilesAfterDays:
          autoDeleteFilesAfterDays ?? this.autoDeleteFilesAfterDays,
      finishedGridView: finishedGridView ?? this.finishedGridView,
      localeOverride: localeOverride ?? this.localeOverride,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      amoledTheme: amoledTheme ?? this.amoledTheme,
      autoBackup: autoBackup ?? this.autoBackup,
      minimizeToTray: minimizeToTray ?? this.minimizeToTray,
      queueConcurrency: queueConcurrency ?? this.queueConcurrency,
    );
  }
}

class SettingsStore extends ChangeNotifier {
  SettingsStore._(this._settings, this._file);

  TalosSettings _settings;
  final File _file;

  TalosSettings get value => _settings;

  static Future<SettingsStore> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}settings.json');
    TalosSettings settings = TalosSettings();
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Unexpected settings payload');
        }
        settings = TalosSettings.fromJson(decoded);
      }
    } catch (_) {
      // A corrupt settings file must never block app startup, but it is kept
      // aside so defaults never overwrite the user's data on the next save.
      try {
        final bad = File('${file.path}.bad');
        if (await bad.exists()) await bad.delete();
        await file.rename(bad.path);
      } catch (_) {
        // Keeping the file is best effort.
      }
    }
    return SettingsStore._(settings, file);
  }

  Future<void> update(TalosSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _persist();
  }

  Future<void> mutate(TalosSettings Function(TalosSettings current) change) {
    return update(change(_settings));
  }

  Future<void> _persist() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(
        _file,
        const JsonEncoder.withIndent('  ').convert(_settings.toJson()),
      );
    } catch (_) {
      // Persistence failures are non-fatal; the in-memory value still applies.
    }
  }
}
