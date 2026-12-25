import 'package:flutter_test/flutter_test.dart';
import 'package:talos/core/engine/command_builder.dart';
import 'package:talos/core/engine/desktop_engine.dart';
import 'package:talos/core/engine/models.dart';
import 'package:talos/core/engine/progress_parser.dart';

void main() {
  group('parseYtdlpLine', () {
    test('parses an already-downloaded line as its output path', () {
      final event = parseYtdlpLine(
        r'[download] C:\videos\clip.mp4 has already been downloaded',
      );
      expect(event?.outputPath, r'C:\videos\clip.mp4');
      final spaced = parseYtdlpLine(
        '[download] /home/me/my video.mp4 has already been downloaded',
      );
      expect(spaced?.outputPath, '/home/me/my video.mp4');
    });

    test('parses a download progress line', () {
      final event = parseYtdlpLine(
        '[download]   4.2% of   12.34MiB at    1.20MiB/s ETA 00:12',
      );
      expect(event, isNotNull);
      expect(event!.stage, 'download');
      expect(event.fraction, closeTo(0.042, 1e-6));
      expect(event.totalBytes, (12.34 * 1024 * 1024).round());
      expect(event.speedBytesPerSecond, closeTo(1.20 * 1024 * 1024, 1e3));
      expect(event.etaSeconds, 12);
    });

    test('parses hours in ETA', () {
      final event = parseYtdlpLine(
        '[download]  10.0% of 100MiB at 512KiB/s ETA 01:00:00',
      );
      expect(event!.etaSeconds, 3600);
    });

    test('parses a three digit hour ETA', () {
      final event = parseYtdlpLine(
        '[download]  10.0% of 100MiB at 512KiB/s ETA 100:05:00',
      );
      expect(event!.etaSeconds, 100 * 3600 + 5 * 60);
    });

    test('parses destination line', () {
      final event = parseYtdlpLine('[download] Destination: /tmp/file.mp4');
      expect(event!.stage, 'download');
      expect(event.outputPath, '/tmp/file.mp4');
    });

    test('parses extract audio destination', () {
      final event = parseYtdlpLine('[ExtractAudio] Destination: track.mp3');
      expect(event!.stage, 'extractAudio');
      expect(event.outputPath, 'track.mp3');
    });

    test('parses merger line', () {
      final event = parseYtdlpLine('[Merger] Merging formats into "video.mkv"');
      expect(event!.stage, 'merge');
      expect(event.outputPath, 'video.mkv');
    });

    test('parses merger failure as an error', () {
      final event = parseYtdlpLine('[Merger] Merge failed (exit 1)');
      expect(event!.stage, 'merge');
      expect(event.error, 'Merge failed (exit 1)');
      expect(event.outputPath, isNull);
    });

    test('parses playlist progress', () {
      final event = parseYtdlpLine('[download] Downloading item 3 of 10');
      expect(event!.stage, 'playlist');
      expect(event.playlistIndex, 3);
      expect(event.playlistCount, 10);
    });

    test('captures errors', () {
      final event = parseYtdlpLine('ERROR: Video unavailable');
      expect(event!.error, 'Video unavailable');
    });

    test('ignores noise', () {
      expect(parseYtdlpLine('[info] abc: Downloading webpage'), isNull);
      expect(parseYtdlpLine(''), isNull);
    });
  });

  group('parseProbeJson', () {
    test('parses a single video', () {
      final probe = parseProbeJson('''
{
  "id": "abc123",
  "title": "Test video",
  "webpage_url": "https://example.invalid/watch?v=abc123",
  "uploader": "someone",
  "duration": 125.4,
  "thumbnail": "https://example.invalid/thumb.jpg"
}
''');
      expect(probe.title, 'Test video');
      expect(probe.isPlaylist, isFalse);
      expect(probe.uploader, 'someone');
      expect(probe.duration, const Duration(seconds: 125));
      expect(probe.thumbnail, 'https://example.invalid/thumb.jpg');
    });

    test('parses a playlist with entries', () {
      final probe = parseProbeJson('''
{
  "_type": "playlist",
  "title": "My list",
  "entries": [
    {"id": "1", "title": "First", "url": "https://example.invalid/1", "duration": 60},
    {"id": "2", "title": "Second", "url": "https://example.invalid/2"}
  ]
}
''');
      expect(probe.isPlaylist, isTrue);
      expect(probe.entries, hasLength(2));
      expect(probe.entries.first.title, 'First');
      expect(probe.entries.first.duration, const Duration(seconds: 60));
      expect(probe.entries[1].duration, isNull);
    });

    test('rejects garbage', () {
      expect(() => parseProbeJson('not json'), throwsFormatException);
      expect(() => parseProbeJson('[]'), throwsFormatException);
    });

    test('clamps a huge duration instead of throwing', () {
      final probe = parseProbeJson('{"title":"x","duration":1e300}');
      expect(probe.duration, isNotNull);
      final playlist = parseProbeJson('{"_type":"playlist","entries":[{"duration":1e300}]}');
      expect(playlist.entries.single.duration, isNotNull);
    });
  });

  group('downloadArgs', () {
    DownloadRequest request({bool video = true, int? maxHeight, String? items}) => DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: video,
          outputDir: '/downloads',
          maxHeight: maxHeight,
          playlistItems: items,
        );

    test('video with height cap', () {
      final args = CommandBuilder.downloadArgs(request(maxHeight: 720), ffmpegAvailable: true);
      expect(args, containsAllInOrder(['-f', 'bv*[height<=720]+ba/b[height<=720]/b']));
      expect(args, contains('--write-subs'));
      expect(args.last, 'https://example.invalid/watch?v=x');
    });

    test('forces UTF-8 output so non-ASCII titles survive', () {
      final args = CommandBuilder.downloadArgs(
        request(),
        ffmpegAvailable: true,
      );
      expect(args, containsAllInOrder(['--encoding', 'utf-8']));
      expect(
        CommandBuilder.probeArgs('https://example.invalid/x'),
        containsAllInOrder(['--encoding', 'utf-8']),
      );
    });

    test('points yt-dlp at the resolved ffmpeg binary', () {
      final withFfmpeg = DownloadRequest(
        url: 'https://example.invalid/v',
        videoMode: true,
        outputDir: '/downloads',
        ffmpegPath: '/tools/ffmpeg',
      );
      final args = CommandBuilder.downloadArgs(
        withFfmpeg,
        ffmpegAvailable: true,
      );
      expect(args, containsAllInOrder(['--ffmpeg-location', '/tools/ffmpeg']));
      final without = CommandBuilder.downloadArgs(
        withFfmpeg,
        ffmpegAvailable: false,
      );
      expect(without, isNot(contains('--ffmpeg-location')));
    });

    test('audio mode', () {
      final args = CommandBuilder.downloadArgs(request(video: false), ffmpegAvailable: true);
      expect(args, containsAllInOrder(['-x', '--audio-format', 'mp3']));
      expect(args, contains('--embed-thumbnail'));
    });

    test('subtitles without ffmpeg still write, no embed', () {
      final args = CommandBuilder.downloadArgs(request(maxHeight: 1080), ffmpegAvailable: false);
      expect(args, contains('--write-subs'));
      expect(args, isNot(contains('--embed-subs')));
      expect(args, containsAllInOrder(['-f', 'bv*[height<=1080]+ba/b[height<=1080]/b']));
    });

    test('audio without ffmpeg keeps original stream', () {
      final args = CommandBuilder.downloadArgs(request(video: false), ffmpegAvailable: false);
      expect(args, isNot(contains('-x')));
      expect(args, isNot(contains('--embed-metadata')));
      expect(args, containsAllInOrder(['-f', 'ba/bestaudio/b']));
    });

    test('embedded video mode picks DASH streams for in-app merge', () {
      final args = CommandBuilder.downloadArgs(request(maxHeight: 720), ffmpegAvailable: false);
      expect(args, isNot(contains('--extractor-args')));
      expect(args, containsAllInOrder(['-f', 'bv*[height<=720]+ba/b[height<=720]/b']));
    });

    test('embedded audio mode keeps the default client', () {
      final args = CommandBuilder.downloadArgs(request(video: false), ffmpegAvailable: false);
      expect(args, isNot(contains('--extractor-args')));
    });

    test('ffmpeg video mode keeps the default client', () {
      final args = CommandBuilder.downloadArgs(request(maxHeight: 720), ffmpegAvailable: true);
      expect(args, isNot(contains('--extractor-args')));
    });

    test('custom output filename overrides the template', () {
      final args = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: true,
          outputDir: '/downloads',
          outputFilename: 'My Video.mp4',
        ),
        ffmpegAvailable: true,
      );
      expect(args, containsAllInOrder(['-o', 'My Video.mp4']));
      expect(args, isNot(contains('%(title)s.%(ext)s')));
    });

    test('blank custom output filename falls back to the template', () {
      final args = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: true,
          outputDir: '/downloads',
          outputFilename: '   ',
        ),
        ffmpegAvailable: true,
      );
      expect(args[args.indexOf('-o') + 1], '%(title)s.%(ext)s');
    });

    test('playlist selection', () {
      final args = CommandBuilder.downloadArgs(request(items: '1-3,7'), ffmpegAvailable: false);
      expect(args, containsAllInOrder(['--playlist-items', '1-3,7']));
    });

    test('playlist order uses yt-dlp flags, not list order', () {
      final reversed = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/list',
          videoMode: true,
          outputDir: '/downloads',
          playlistItems: '1,2,3',
          playlistOrder: 'reverse',
        ),
        ffmpegAvailable: false,
      );
      expect(reversed, contains('--playlist-reverse'));
      expect(reversed, isNot(contains('--playlist-random')));
      final shuffled = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/list',
          videoMode: true,
          outputDir: '/downloads',
          playlistOrder: 'shuffle',
        ),
        ffmpegAvailable: false,
      );
      expect(shuffled, contains('--playlist-random'));
      final normal = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/list',
          videoMode: true,
          outputDir: '/downloads',
        ),
        ffmpegAvailable: false,
      );
      expect(normal, isNot(contains('--playlist-reverse')));
      expect(normal, isNot(contains('--playlist-random')));
    });

    test('subtitles carry the configured language', () {
      final args = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: true,
          outputDir: '/downloads',
          subtitleLanguage: 'id',
        ),
        ffmpegAvailable: true,
      );
      expect(args, allOf(contains('--write-subs'), containsAllInOrder(['--sub-langs', 'id'])));
    });

    test('sponsorblock and cookies are passed through', () {
      final args = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: false,
          outputDir: '/downloads',
          sponsorBlockCategories: 'sponsor,selfpromo',
          cookiesPath: '/tmp/cookies.txt',
        ),
        ffmpegAvailable: true,
      );
      expect(args, containsAllInOrder(['--sponsorblock-remove', 'sponsor,selfpromo']));
      expect(args, containsAllInOrder(['--cookies', '/tmp/cookies.txt']));
    });

    test('new flags are emitted when set', () {
      final args = CommandBuilder.downloadArgs(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=x',
          videoMode: true,
          outputDir: '/downloads',
          formatSelector: '137+140',
          restrictFilenames: true,
          downloadArchive: '/tmp/archive.txt',
          cropArtwork: true,
          subtitleFormat: 'ass',
          clipStartSeconds: 10,
          clipEndSeconds: 20,
          forceIpv4: true,
          remuxContainer: 'mp4',
        ),
        ffmpegAvailable: true,
      );
      expect(args, allOf([
        containsAllInOrder(['-f', '137+140']),
        contains('--restrict-filenames'),
        containsAllInOrder(['--download-archive', '/tmp/archive.txt']),
        containsAllInOrder(['--ppa', "FFmpeg:-c:v mjpeg -vf crop='min(ih,iw)':'min(ih,iw)'"]),
        containsAllInOrder(['--convert-subs', 'ass']),
        containsAllInOrder(['--download-sections', '*10-20']),
        contains('-4'),
        containsAllInOrder(['--remux-video', 'mp4']),
      ]));
    });
  });

  group('keptPlaylistOutputs', () {
    test('keeps only existing outputs of a playlist', () {
      final exists = {'/tmp/a.mp4', '/tmp/b.mp4'}.contains;
      expect(
        keptPlaylistOutputs(true, ['/tmp/a.mp4', '/tmp/gone.mp4', '/tmp/b.mp4'], exists),
        ['/tmp/a.mp4', '/tmp/b.mp4'],
      );
      // A single failed item stays a failure.
      expect(keptPlaylistOutputs(false, ['/tmp/a.mp4'], exists), isEmpty);
      expect(keptPlaylistOutputs(true, ['/tmp/gone.mp4'], exists), isEmpty);
      expect(keptPlaylistOutputs(true, const [], exists), isEmpty);
    });
  });

  group('versionFlagFor', () {
    test('ffmpeg and ffprobe need the single-dash form', () {
      expect(DesktopEngine.versionFlagFor('ffmpeg'), '-version');
      expect(DesktopEngine.versionFlagFor(r'C:\tools\ffmpeg.exe'), '-version');
      expect(DesktopEngine.versionFlagFor('/usr/bin/ffprobe'), '-version');
      expect(DesktopEngine.versionFlagFor('yt-dlp'), '--version');
      expect(DesktopEngine.versionFlagFor('/x/yt-dlp_linux'), '--version');
      expect(DesktopEngine.versionFlagFor('aria2c'), '--version');
    });
  });

  group('pinned engine', () {
    test('every asset the app can pick has a pinned hash', () {
      // engineAsset() is platform dependent, so check the map directly:
      // a missing entry would fail only at install time otherwise.
      expect(DesktopEngine.pinnedEngineSha256, isNotEmpty);
      for (final hash in DesktopEngine.pinnedEngineSha256.values) {
        expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
      }
      expect(DesktopEngine.pinnedEngineVersion, matches(RegExp(r'^\d{4}\.\d{2}\.\d{2}$')));
    });

    test('managed FFmpeg is a pinned versioned build, not rolling latest', () {
      expect(DesktopEngine.pinnedFfmpegSha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(DesktopEngine.pinnedFfmpegVersion, matches(RegExp(r'^\d+\.\d+(\.\d+)?$')));
      // The URL must name the pinned version, so an upstream "latest"
      // publish cannot change what gets downloaded under a pinned hash.
      expect(DesktopEngine.pinnedFfmpegUrl,
          contains('ffmpeg-${DesktopEngine.pinnedFfmpegVersion}-essentials_build.zip'));
      expect(DesktopEngine.pinnedFfmpegUrl, startsWith('https://www.gyan.dev/'));
    });
  });

  group('secrets via config file', () {
    DownloadRequest secretRequest() => DownloadRequest(
      url: 'https://example.invalid/v',
      videoMode: true,
      outputDir: 'out',
      proxy: 'http://user:pass@127.0.0.1:8080',
      customHeaders: 'Authorization: Bearer secret-token',
    );

    test('config content carries proxy and headers, quoted', () {
      final content = CommandBuilder.secretsConfigContent(
        proxy: 'http://user:pass@127.0.0.1:8080',
        customHeaders: 'Authorization: Bearer secret-token\nX-Test: a "b" c',
      );
      expect(
        content,
        '--proxy "http://user:pass@127.0.0.1:8080"\n'
        '--add-headers "Authorization: Bearer secret-token"\n'
        '--add-headers "X-Test: a \\"b\\" c"\n',
      );
      // Nothing secret means no file at all.
      expect(
        CommandBuilder.secretsConfigContent(proxy: '', customHeaders: ' \n'),
        isNull,
      );
      // A newline inside a value cannot inject extra config lines.
      final sneaky = CommandBuilder.secretsConfigContent(
        proxy: 'http://h:1\n--exec evil',
        customHeaders: '',
      );
      expect(sneaky, isNot(contains('\n--exec')));
    });

    test('with a config path, secrets leave argv entirely', () {
      final args = CommandBuilder.downloadArgs(
        secretRequest(),
        ffmpegAvailable: true,
        secretsConfigPath: '/private/secrets.conf',
      );
      expect(args, containsAll(['--config-locations', '/private/secrets.conf']));
      expect(args, isNot(contains('--proxy')));
      expect(args, isNot(contains('--add-headers')));
      expect(args.join(' '), isNot(contains('pass@')));
      expect(args.join(' '), isNot(contains('secret-token')));

      final probe = CommandBuilder.probeArgs(
        'https://example.invalid/v',
        transport: const ProbeTransport(
          proxy: 'http://user:pass@127.0.0.1:8080',
          customHeaders: 'Authorization: Bearer secret-token',
        ),
        secretsConfigPath: '/private/secrets.conf',
      );
      expect(probe.join(' '), isNot(contains('pass@')));
      expect(probe.join(' '), isNot(contains('secret-token')));
    });

    test('without a config path (Android in-process), argv is unchanged', () {
      final args = CommandBuilder.downloadArgs(
        secretRequest(),
        ffmpegAvailable: true,
      );
      expect(args, isNot(contains('--config-locations')));
      expect(args, containsAll(['--proxy', 'http://user:pass@127.0.0.1:8080']));
      expect(args, contains('Authorization: Bearer secret-token'));
    });
  });

  group('tokenizeArgs', () {
    test('splits plain arguments', () {
      expect(CommandBuilder.tokenizeArgs('-x --audio-format mp3 {url}'),
          ['-x', '--audio-format', 'mp3', '{url}']);
    });

    test('respects quotes', () {
      expect(CommandBuilder.tokenizeArgs('-f "bv*[height<=720]+ba/b[height<=720]" {url}'),
          ['-f', 'bv*[height<=720]+ba/b[height<=720]', '{url}']);
    });

    test('single quotes and escapes', () {
      expect(CommandBuilder.tokenizeArgs("--proxy 'a b' -N 4"), ['--proxy', 'a b', '-N', '4']);
      expect(CommandBuilder.tokenizeArgs('a\\ b'), ['a b']);
    });

    test('url substitution', () {
      final args = CommandBuilder.customCommandArgs('-x {url} --no-mtime', 'https://example.invalid/a b');
      expect(args.first, '-x');
      expect(args[1], 'https://example.invalid/a b');
      expect(args.last, '--no-mtime');
    });

    test('dash-leading url is placed after an end-of-options marker', () {
      final args = CommandBuilder.customCommandArgs('-x {url}', '--config-location');
      expect(args, ['-x', '--', '--config-location']);
      // The marker is added once, not per substituted token.
      final twice = CommandBuilder.customCommandArgs('{url} {url}', '-dashed');
      expect(twice.where((arg) => arg == '--'), hasLength(1));
      // An existing marker is not duplicated.
      final existing = CommandBuilder.customCommandArgs('-- {url}', '-dashed');
      expect(existing.where((arg) => arg == '--'), hasLength(1));
    });
  });
}
