import 'models.dart';

/// Builds yt-dlp argument lists. Pure Dart, no I/O, fully unit tested.
class CommandBuilder {
  const CommandBuilder._();

  /// Non-empty custom header lines, trimmed.
  static List<String> headerLines(String customHeaders) => [
    for (final header in customHeaders.split(RegExp(r'\r?\n')))
      if (header.trim().isNotEmpty) header.trim(),
  ];

  /// One yt-dlp config-file value, double-quoted. Newlines become spaces so
  /// a value can never inject extra config lines, and backslash/quote are
  /// escaped for the config parser's shlex-style reading.
  static String _quoteConfigValue(String value) {
    final clean = value.replaceAll(RegExp(r'[\r\n]'), ' ').trim();
    final escaped = clean.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
    return '"$escaped"';
  }

  /// Config-file content carrying the proxy and custom headers, or null when
  /// there is nothing secret to carry. On desktop the engine writes this to
  /// a short-lived private file and passes --config-locations, so passwords
  /// and tokens never appear in the yt-dlp process command line, where other
  /// local processes can read them. Android runs yt-dlp in-process, so its
  /// command line is never exposed that way and it keeps plain argv.
  static String? secretsConfigContent({
    required String proxy,
    required String customHeaders,
  }) {
    final lines = <String>[];
    if (proxy.trim().isNotEmpty) {
      lines.add('--proxy ${_quoteConfigValue(proxy)}');
    }
    for (final header in headerLines(customHeaders)) {
      lines.add('--add-headers ${_quoteConfigValue(header)}');
    }
    return lines.isEmpty ? null : '${lines.join('\n')}\n';
  }

  /// Probe arguments. [transport] mirrors what a download would use, so a
  /// login-gated site can be inspected before anything is queued.
  static List<String> probeArgs(
    String url, {
    ProbeTransport transport = const ProbeTransport(),
    String? secretsConfigPath,
  }) {
    final viaConfig = secretsConfigPath != null;
    return [
      '--dump-single-json',
      '--flat-playlist',
      '--skip-download',
      '--no-warnings',
      // One encoding on every platform, so a Japanese title does not arrive
      // as mojibake from the Windows console code page.
      '--encoding',
      'utf-8',
      if (viaConfig) ...['--config-locations', secretsConfigPath],
      if (!viaConfig && transport.proxy.isNotEmpty) ...[
        '--proxy',
        transport.proxy,
      ],
      if (transport.cookiesPath.isNotEmpty) ...[
        '--cookies',
        transport.cookiesPath,
      ],
      if (transport.userAgent.isNotEmpty) ...[
        '--user-agent',
        transport.userAgent,
      ],
      if (!viaConfig)
        for (final header in headerLines(transport.customHeaders))
          ...['--add-headers', header],
      if (transport.forceIpv4) '-4',
      '--',
      url,
    ];
  }

  static List<String> downloadArgs(
    DownloadRequest request, {
    required bool ffmpegAvailable,
    String? secretsConfigPath,
  }) {
    final viaConfig = secretsConfigPath != null;
    final args = <String>[
      if (viaConfig) ...['--config-locations', secretsConfigPath],
      '--newline',
      '--no-warnings',
      // Force UTF-8 output: on Windows, piped stdout otherwise uses the
      // console code page and non-ASCII titles arrive mangled.
      '--encoding',
      'utf-8',
    ];

    if (request.includePlaylist) {
      args.add('--yes-playlist');
      if (request.playlistItems != null && request.playlistItems!.isNotEmpty) {
        args.addAll(['--playlist-items', request.playlistItems!]);
      }
      // --playlist-items is a filter, so the order needs its own flags.
      if (request.playlistOrder == 'reverse') args.add('--playlist-reverse');
      if (request.playlistOrder == 'shuffle') args.add('--playlist-random');
    } else {
      args.add('--no-playlist');
    }

    if (request.videoMode) {
      final height = request.maxHeight;
      if (request.formatSelector.isNotEmpty) {
        args.addAll(['-f', request.formatSelector]);
      } else if (ffmpegAvailable) {
        if (height != null && height > 0) {
          args.addAll(['-f', 'bv*[height<=$height]+ba/b[height<=$height]/b']);
        } else {
          args.addAll(['-f', 'bv*+ba/b']);
        }
      } else {
        // Embedded Android has no ffmpeg binary on PATH; streams are merged
        // by the bundled FFmpegKit after download instead.
        if (height != null && height > 0) {
          args.addAll(['-f', 'bv*[height<=$height]+ba/b[height<=$height]/b']);
        } else {
          args.addAll(['-f', 'bv*+ba/b']);
        }
      }
      if (request.downloadSubtitles) {
        args.addAll(['--write-subs']);
        if (ffmpegAvailable && request.embedSubtitles) args.add('--embed-subs');
        if (request.autoSubtitle) args.add('--write-auto-subs');
        if (request.keepSubtitles) args.add('--keep-subs');
        if (request.subtitleLanguage.isNotEmpty) {
          args.addAll(['--sub-langs', request.subtitleLanguage]);
        }
        // Subtitle conversion needs ffmpeg, which is not spawnable on mobile.
        if (ffmpegAvailable && request.subtitleFormat.isNotEmpty) {
          args.addAll(['--convert-subs', request.subtitleFormat]);
        }
      }
    } else {
      if (request.formatSelector.isNotEmpty) {
        args.addAll(['-f', request.formatSelector]);
      } else if (ffmpegAvailable) {
        args.addAll(['-x', '--audio-format', request.audioFormat]);
        if (request.audioBitrate.isNotEmpty) {
          args.addAll(['--audio-quality', '${request.audioBitrate}K']);
        }
      } else {
        // Audio conversion needs ffmpeg; grab the best audio stream as-is.
        args.addAll(['-f', 'ba/bestaudio/b']);
      }
    }

    if (request.embedMetadata && ffmpegAvailable) {
      args.addAll(['--embed-metadata', '--embed-thumbnail']);
      if (request.cropArtwork) {
        args.addAll(['--ppa', "FFmpeg:-c:v mjpeg -vf crop='min(ih,iw)':'min(ih,iw)'"]);
      }
    }

    if (request.maxFilesize.isNotEmpty && request.maxFilesize != '0') {
      args.addAll(['--max-filesize', request.maxFilesize]);
    }
    if (request.userAgent.isNotEmpty) {
      args.addAll(['--user-agent', request.userAgent]);
    }
    if (!viaConfig) {
      for (final header in headerLines(request.customHeaders)) {
        args.addAll(['--add-headers', header]);
      }
    }
    if (request.formatSort.isNotEmpty) {
      args.addAll(['-S', request.formatSort]);
    }
    if (request.restrictFilenames) args.add('--restrict-filenames');
    if (request.downloadArchive.isNotEmpty) args.addAll(['--download-archive', request.downloadArchive]);
    if (request.forceIpv4) args.add('-4');
    // yt-dlp finds FFmpeg on PATH by itself; this points it at the exact
    // binary the manager resolved (configured or app-managed).
    if (ffmpegAvailable && request.ffmpegPath.isNotEmpty) {
      args.addAll(['--ffmpeg-location', request.ffmpegPath]);
    }
    if (request.remuxContainer.isNotEmpty) args.addAll(['--remux-video', request.remuxContainer]);
    // yt-dlp requires the "*start-end" form. Missing bounds use 0 and inf so
    // a single-sided clip never produces an invalid selector. Needs ffmpeg.
    if (ffmpegAvailable && (request.clipStartSeconds != null || request.clipEndSeconds != null)) {
      final start = request.clipStartSeconds ?? 0;
      final end = request.clipEndSeconds;
      final section = end == null ? '*$start-inf' : '*$start-$end';
      args.addAll(['--download-sections', section]);
    }

    if (!viaConfig && request.proxy.isNotEmpty) {
      args.addAll(['--proxy', request.proxy]);
    }
    if (request.rateLimit.isNotEmpty) args.addAll(['--limit-rate', request.rateLimit]);
    if (request.cookiesPath.isNotEmpty) args.addAll(['--cookies', request.cookiesPath]);
    // SponsorBlock chapter removal re-encodes with ffmpeg on some outputs.
    if (ffmpegAvailable && request.sponsorBlockCategories.isNotEmpty) {
      args.addAll(['--sponsorblock-remove', request.sponsorBlockCategories]);
    }
    if (request.concurrentFragments > 1) {
      args.addAll(['-N', '${request.concurrentFragments}']);
    }
    if (request.useAria2) args.addAll(['--downloader', 'aria2c']);

    args.addAll(['-P', request.outputDir]);
    final custom = request.outputFilename?.trim();
    args.addAll(['-o', custom != null && custom.isNotEmpty ? custom : request.filenameTemplate]);
    // Force the rest to be parsed as URLs, never as options. A saved or shared
    // link beginning with a dash must not inject yt-dlp flags.
    args.add('--');
    args.add(request.url);
    return args;
  }

  /// Splits a user command template into arguments, honoring single and
  /// double quotes. Backslash escapes the next character.
  static List<String> tokenizeArgs(String input) {
    final tokens = <String>[];
    final current = StringBuffer();
    String? quote;
    var hasContent = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch == '\\' && i + 1 < input.length) {
        final next = input[i + 1];
        // Only quote and whitespace characters need escaping. A backslash in a
        // Windows path such as C:\Users\me must stay literal, otherwise custom
        // commands silently lose their cookie or config file path.
        final needsEscape = quote != "'" &&
            (next == '"' || next == "'" || next == '\\' || next.trim().isEmpty);
        if (needsEscape) {
          current.write(next);
          hasContent = true;
          i++;
          continue;
        }
      }
      if (quote != null) {
        if (ch == quote) {
          quote = null;
        } else {
          current.write(ch);
        }
        continue;
      }
      if (ch == '"' || ch == "'") {
        quote = ch;
        hasContent = true;
        continue;
      }
      if (ch.trim().isEmpty) {
        if (hasContent || current.isNotEmpty) {
          tokens.add(current.toString());
          current.clear();
          hasContent = false;
        }
        continue;
      }
      current.write(ch);
      hasContent = true;
    }
    if (hasContent || current.isNotEmpty) tokens.add(current.toString());
    return tokens;
  }

  /// Substitutes the {url} token in a command template and tokenizes.
  /// Substitution happens inside each token, so URLs containing spaces
  /// never split into multiple arguments.
  static List<String> customCommandArgs(String template, String url) {
    final result = <String>[];
    var guarded = false;
    var markerSeen = false;
    for (final token in tokenizeArgs(template)) {
      if (token == '--') markerSeen = true;
      final substituted = token.replaceAll('{url}', url);
      // A URL that starts with a dash must not be parsed as an option, but
      // never add a second end-of-options marker.
      // Only a token that begins with the URL can turn it into an option. A
      // token such as --referer={url} is already a flag, and the marker there
      // would turn every later flag into a URL.
      if (!guarded && !markerSeen && token.startsWith('{url}') && substituted.startsWith('-')) {
        result.add('--');
        guarded = true;
      }
      result.add(substituted);
    }
    return result;
  }
}
