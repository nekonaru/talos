import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:talos/app.dart';
import 'package:talos/core/backup.dart';
import 'package:talos/core/command_template_store.dart';
import 'package:talos/core/download_manager.dart';
import 'package:talos/core/engine/desktop_engine.dart';
import 'package:talos/core/file_actions.dart';
import 'package:talos/core/folder_rules.dart';
import 'package:talos/core/engine/command_builder.dart';
import 'package:talos/core/engine/engine.dart';
import 'package:talos/core/engine/models.dart';
import 'package:talos/core/engine/progress_parser.dart';
import 'package:talos/core/app_info.dart';
import 'package:talos/core/command_palette.dart';
import 'package:talos/core/format.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:talos/core/history_store.dart';
import 'package:talos/core/insights.dart';
import 'package:talos/core/playlist_export.dart';
import 'package:talos/core/playlist_filter.dart';
import 'package:talos/core/preset_store.dart';
import 'package:talos/core/quiet_hours.dart';
import 'package:talos/core/queue_store.dart';
import 'package:talos/core/resume_store.dart';
import 'package:talos/core/saved_link_store.dart';
import 'package:talos/core/design_tokens.dart';
import 'package:talos/core/settings_store.dart';
import 'package:talos/core/single_instance.dart';
import 'package:talos/core/theme.dart';
import 'package:talos/screens/shell.dart' show TalosShell;
import 'package:talos/widgets/section_label.dart';
import 'package:talos/screens/home_screen.dart'
    show
        deepLinkTargetUrl,
        extractLinkCandidates,
        linkStackLabel,
        mergeLinkStack;
import 'package:talos/app_scope.dart' show TalosScope;
import 'package:talos/gen/app_localizations.dart';
import 'package:talos/screens/configure_screen.dart';
import 'package:talos/screens/diagnostics_screen.dart';
import 'package:talos/screens/error_message.dart';
import 'package:talos/screens/settings_screen.dart' show SettingsScreen;
import 'package:talos/widgets/motion_widgets.dart';
import 'package:talos/core/motion.dart';
import 'package:talos/screens/intro_screen.dart';
import 'package:talos/screens/player_screen.dart';
import 'package:talos/core/storage_bridge.dart';
import 'package:talos/core/storage_cleanup.dart';

class FakeSession implements TalosDownloadSession {
  FakeSession();

  final StreamController<EngineProgress> _controller =
      StreamController<EngineProgress>();
  final Completer<SessionOutcome> _outcome = Completer<SessionOutcome>();

  @override
  Stream<EngineProgress> get events => _controller.stream;

  @override
  Future<SessionOutcome> get outcome => _outcome.future;

  @override
  Stream<String>? get rawLog => const Stream<String>.empty();

  @override
  Future<void> cancel() async {
    if (!_controller.isClosed) await _controller.close();
    if (!_outcome.isCompleted) {
      _outcome.complete(SessionOutcome(error: 'cancelled'));
    }
  }

  void complete(String outputPath) {
    _controller.add(
      EngineProgress(fraction: 1, stage: 'download', outputPath: outputPath),
    );
    _controller.close();
    _outcome.complete(SessionOutcome(outputPath: outputPath));
  }

  void fail(String error) {
    _controller.close();
    _outcome.complete(SessionOutcome(error: error));
  }
}

class FlakyEngine extends FakeEngine {
  final List<SessionOutcome> outcomes;

  FlakyEngine(this.outcomes);

  final List<FakeSession> sessions = [];
  int _index = 0;

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    final session = FakeSession();
    sessions.add(session);
    final outcome = outcomes[_index++];
    // Schedule completion so the manager can subscribe first.
    Future<void>.microtask(() {
      if (outcome.error != null) {
        session.fail(outcome.error!);
      } else {
        session.complete(outcome.outputPath ?? '/tmp/retry.mp4');
      }
    });
    return session;
  }
}

class BrokenStreamSession extends FakeSession {
  @override
  Stream<EngineProgress> get events =>
      Stream<EngineProgress>.error(StateError('boom'));

  // The base helper awaits a controller close that never completes when the
  // stream was never listened to.
  @override
  Future<void> cancel() async {}
}

class BrokenStreamEngine extends FakeEngine {
  final List<FakeSession> sessions = [];

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    final session = BrokenStreamSession();
    sessions.add(session);
    return session;
  }
}

class FakeEngine implements TalosEngine {
  @override
  Future<EngineStatus> status() async => EngineStatus(
    ready: true,
    version: '2026.10.26',
    ffmpegPath: null,
    managed: true,
  );

  @override
  Future<void> ensureReady({
    void Function(String phase, double fraction)? onPhase,
    bool force = false,
    String channel = 'stable',
  }) async {}

  @override
  Future<MediaProbe> probe(String url, {String proxy = ''}) async => MediaProbe(
    title: 'Example video',
    webpageUrl: url,
    isPlaylist: false,
    uploader: 'Example channel',
    duration: const Duration(minutes: 3, seconds: 20),
  );

  DownloadRequest? lastRequest;
  FakeSession? lastSession;

  @override
  Future<List<EmbeddedSubtitleTrack>> embeddedSubtitleTracks(
    String filePath,
  ) async => const [];

  @override
  Future<bool> extractEmbeddedSubtitle({
    required String mediaPath,
    required int streamIndex,
    required String outputPath,
  }) async => false;

  @override
  TalosDownloadSession download(
    DownloadRequest request, {
    required bool ffmpegAvailable,
  }) {
    lastRequest = request;
    lastSession = FakeSession();
    return lastSession!;
  }

  @override
  Stream<String> runCustomCommand(
    String template,
    String url, {
    String? workingDir,
  }) async* {
    yield 'ok';
  }

  @override
  Future<void> cancelCustomCommand() async {}
}

class FakePathProvider extends PathProviderPlatform {
  FakePathProvider() {
    root = Directory.systemTemp.createTempSync('talos_test').path;
  }

  late final String root;

  String _app(String name) => '$root${Platform.pathSeparator}$name';

  @override
  Future<String?> getApplicationSupportPath() async => _app('support');

  @override
  Future<String?> getApplicationDocumentsPath() async => _app('documents');

  @override
  Future<String?> getApplicationCachePath() async => _app('cache');

  @override
  Future<String?> getDownloadsPath() async => _app('downloads');

  @override
  Future<String?> getTemporaryPath() async => _app('temp');

  @override
  Future<String?> getLibraryPath() async => _app('library');

  @override
  Future<String?> getExternalStoragePath() async => _app('external');

  @override
  Future<List<String>?> getExternalCachePaths() async => [
    _app('externalCache'),
  ];

  @override
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async => [_app('external')];
}

void main() {
  setUp(() {
    // Each test gets its own empty support directory.
    PathProviderPlatform.instance = FakePathProvider();
  });

  setUpAll(() {
    DownloadManager.ffmpegProbeOverride = (_) async => true;
  });

  testWidgets('app boots into home and reaches the downloads tab', (
    tester,
  ) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });

    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    expect(find.text('TALOS'), findsOneWidget);

    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  double luminanceOf(Color color) {
    double channel(int value) {
      final s = value / 255;
      return s <= 0.03928
          ? s / 12.92
          : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel((color.r * 255).round()) +
        0.7152 * channel((color.g * 255).round()) +
        0.0722 * channel((color.b * 255).round());
  }

  double contrastOf(Color a, Color b) {
    final la = luminanceOf(a);
    final lb = luminanceOf(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  test('palette accent and status colors meet WCAG AA', () {
    for (final palette in [
      TalosPalette.dark,
      TalosPalette.light,
      TalosPalette.amoled,
    ]) {
      for (final bg in [
        palette.background,
        palette.surface,
        palette.surfaceRaised,
      ]) {
        expect(contrastOf(palette.ink, bg), greaterThanOrEqualTo(4.5));
        expect(contrastOf(palette.inkMuted, bg), greaterThanOrEqualTo(4.5));
      }
    }
    for (final accent in TalosAccent.values) {
      // Dark-mode accent on dark surfaces, light-mode deep on light ones.
      expect(
        contrastOf(accent.dark, TalosPalette.dark.surface),
        greaterThanOrEqualTo(4.5),
        reason: '${accent.name} dark on dark surface',
      );
      expect(
        contrastOf(accent.deep, TalosPalette.light.surface),
        greaterThanOrEqualTo(4.5),
        reason: '${accent.name} deep on light surface',
      );
      expect(
        contrastOf(accent.deep, TalosPalette.light.surfaceRaised),
        greaterThanOrEqualTo(4.5),
        reason: '${accent.name} deep on light raised',
      );
    }
    for (final brightness in Brightness.values) {
      final palette = brightness == Brightness.dark
          ? TalosPalette.dark
          : TalosPalette.light;
      for (final color in [
        TalosStatusColors.successFor(brightness),
        TalosStatusColors.warningFor(brightness),
        TalosStatusColors.errorFor(brightness),
        TalosStatusColors.infoFor(brightness),
        TalosStatusColors.waitingFor(brightness),
      ]) {
        expect(
          contrastOf(color, palette.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'status on ${brightness.name} surface',
        );
      }
    }
  });

  testWidgets('shell survives 2.0 text scale on every tab', (tester) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    for (final label in ['Downloads', 'Insights', 'Settings', 'Home']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('finished grid survives 2.0 text scale with entries', (
    tester,
  ) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      await manager.settings.mutate((s) => s.copyWith(finishedGridView: true));
      for (var i = 0; i < 4; i++) {
        await manager.history.add(
          HistoryEntry(
            id: 'grid-$i',
            title: 'A very long finished download title that wraps lines',
            url: 'https://example.com/$i',
            filePath: '/tmp/grid-$i.mp4',
            kind: i.isEven ? HistoryKind.video : HistoryKind.audio,
            dateMs: 1700000000000 - i * 1000,
            sizeBytes: 1234567,
            collection: 'ACollectionWithALongName',
          ),
        );
      }
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('player error screen can skip to the next queued item', (
    tester,
  ) async {
    // Empty paths fail the load immediately into the error state, without
    // touching the platform player (which fake-async tests cannot drive).
    HistoryEntry broken(String id, String title) => HistoryEntry(
      id: id,
      title: title,
      url: 'https://example.com/$id',
      filePath: '',
      kind: HistoryKind.video,
      dateMs: 1700000000000,
    );
    final first = broken('err-1', 'First broken');
    final second = broken('err-2', 'Second broken');
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: PlayerScreen(entry: first, queue: [first, second]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.skip_next_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Second broken'), findsOneWidget);
  });

  test('command palette filters by label case-insensitively', () {
    const commands = [
      TalosCommand(id: 'home', label: 'Home'),
      TalosCommand(id: 'downloads', label: 'Downloads'),
      TalosCommand(id: 'insights', label: 'Insights'),
    ];
    expect(filterTalosCommands(commands, ''), commands);
    expect(filterTalosCommands(commands, 'DOWN').map((c) => c.id), [
      'downloads',
    ]);
    expect(filterTalosCommands(commands, 'zzz'), isEmpty);
  });

  testWidgets('Ctrl+K opens the palette and jumps to a tab', (tester) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    // Shortcuts need a focused descendant; the URL field provides it.
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('Search actions'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'down');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Downloads').last);
    await tester.pumpAndSettle();
    // Palette closed and the Downloads tab is showing its empty state.
    expect(find.text('Search actions'), findsNothing);
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('settings search filters the quick jump chips', (tester) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'appear');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Appearance'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Engine'), findsNothing);
  });

  testWidgets('tapping a task card opens its detail dialog', (tester) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
      await manager.importQueue([
        QueuedDownload(
          id: 'detail-1',
          title: 'Detail probe video',
          url: 'https://example.com/detail',
          kind: HistoryKind.video,
          request: DownloadRequest(
            url: 'https://example.com/detail',
            videoMode: true,
            outputDir: 'out',
          ),
        ),
      ]);
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail probe video'));
    await tester.pumpAndSettle();
    // Dialog shows the same title plus a Close action.
    expect(find.text('Close'), findsWidgets);
    await tester.runAsync(() async => manager.resetAll());
  });

  testWidgets('stagger item renders instantly when animate is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TalosStaggerItem(
          index: 3,
          animate: false,
          child: Text('settled'),
        ),
      ),
    );
    // No entrance tween at all: lists pass animate=false on recycle so
    // scrolling back into view cannot replay the fade.
    expect(
      find.byWidgetPredicate((w) => w is TweenAnimationBuilder<double>),
      findsNothing,
    );
    expect(find.text('settled'), findsOneWidget);
  });

  testWidgets('stagger item animates in by default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TalosStaggerItem(index: 0, child: Text('entering')),
      ),
    );
    expect(
      find.byWidgetPredicate((w) => w is TweenAnimationBuilder<double>),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, 1);
    expect(find.text('entering'), findsOneWidget);
  });

  testWidgets('intro honors the in-app reduce-motion override', (tester) async {
    // motionOverride is an "enabled" flag: false forces motion off even
    // though the test platform reports animations allowed. The intro
    // must finish on the fast path, not after entrance plus hold.
    motionOverride = false;
    addTearDown(() => motionOverride = null);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: IntroScreen(onDone: () => done = true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(done, isTrue);
  });

  testWidgets('home search shows an empty state when nothing matches', (
    tester,
  ) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    // Tall surface so the search field inside the Home ListView is built.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    final search = find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          w.decoration?.hintText == 'Search saved links and recent downloads',
    );
    expect(search, findsOneWidget);
    await tester.enterText(search, 'zzz-no-match');
    // The query applies after a 150 ms debounce.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(
      find.text('No matching downloads or saved links'),
      findsOneWidget,
    );
    await tester.runAsync(() async => manager.resetAll());
  });

  testWidgets('section label exposes header semantics', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SectionLabel('Activity'))),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.header == true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('diagnostics shows the session summary counts', (tester) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(
      TalosScope(
        manager: manager,
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: DiagnosticsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SESSION SUMMARY'), findsOneWidget);
    expect(find.text('App version'), findsOneWidget);
    expect(find.text('0 running, 0 queued, 0 paused'), findsOneWidget);
    expect(find.text('Copy summary'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('backup preview parses header facts and rejects bad payloads', () {
    final preview = TalosBackup.previewJson(
      '{"format":"talos-backup","version":1,'
      '"exportedAt":"2026-12-01T10:00:00.000Z","settings":{},'
      '"history":[{},{}],"savedLinks":[{}],"presets":[],'
      '"commands":[{}],"queue":[]}',
    );
    expect(preview, isNotNull);
    expect(preview!.version, 1);
    expect(preview.exportedAt?.year, 2026);
    expect(preview.hasSettings, isTrue);
    expect(preview.history, 2);
    expect(preview.links, 1);
    expect(preview.presets, 0);
    expect(preview.commands, 1);
    expect(preview.queue, 0);
    expect(preview.settingsOnly, isFalse);

    final settingsOnly = TalosBackup.previewJson(
      '{"format":"talos-backup","version":1,"settings":{}}',
    );
    expect(settingsOnly!.settingsOnly, isTrue);
    expect(settingsOnly.exportedAt, isNull);

    expect(TalosBackup.previewJson('not json'), isNull);
    expect(TalosBackup.previewJson('[]'), isNull);
    expect(TalosBackup.previewJson('{"format":"other","version":1}'), isNull);
    expect(
      TalosBackup.previewJson('{"format":"talos-backup","version":99}'),
      isNull,
    );
    expect(TalosBackup.previewJson('{"format":"talos-backup"}'), isNull);
    // A non-list section counts as zero instead of failing the preview.
    final odd = TalosBackup.previewJson(
      '{"format":"talos-backup","version":1,"history":"nope"}',
    );
    expect(odd!.history, 0);
    expect(odd.settingsOnly, isFalse);
  });

  testWidgets('backup import previews content before restoring', (
    tester,
  ) async {
    const payload =
        '{"format":"talos-backup","version":1,'
        '"exportedAt":"2026-12-01T10:00:00.000Z","settings":{},'
        '"history":[{"id":"h1","title":"Restored video",'
        '"url":"https://example.com/r","filePath":"/tmp/r.mp4",'
        '"kind":"video","dateMs":1700000000000}],'
        '"savedLinks":[],"presets":[],"commands":[],"queue":[]}';
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final importTile = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.text('Import backup'),
    );
    await tester.scrollUntilVisible(
      importTile,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(importTile);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), payload);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    // Preview step: export date and section counts before anything applies.
    expect(find.text('Review backup before restoring'), findsOneWidget);
    expect(find.text('Exported on 2026-12-01'), findsOneWidget);
    expect(
      find.text('History: 1, links: 0, presets: 0, commands: 0, queue: 0'),
      findsOneWidget,
    );
    // Cancelling the preview restores nothing.
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backup restored'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async => manager.resetAll());
  });

  testWidgets('configure screen survives 2.0 text scale', (tester) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    late final DownloadManager manager;
    late final MediaProbe probe;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      probe = await FakeEngine().probe('https://example.com/watch');
    });
    await tester.pumpWidget(
      TalosScope(
        manager: manager,
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: ConfigureScreen(probe: probe),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FilledButton), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('player error screen survives 2.0 text scale', (tester) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    final entry = HistoryEntry(
      id: 'scale-1',
      title: 'A long title that wraps at large text sizes',
      url: 'https://example.com/x',
      filePath: '',
      kind: HistoryKind.video,
      dateMs: 1700000000000,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: PlayerScreen(entry: entry),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open with system player'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduce motion setting disables animations', (tester) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      await manager.settings.mutate((s) => s.copyWith(reduceMotion: true));
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    final shell = tester.element(find.byType(TalosShell));
    expect(MediaQuery.of(shell).disableAnimations, isTrue);
  });

  testWidgets('private mode skips history', (tester) async {
    final engine = FakeEngine();
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      await manager.settings.mutate((s) => s.copyWith(privateMode: true));
    });

    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'https://example.invalid/watch?v=abc',
    );
    await tester.pump();
    await tester.tap(find.text('Fetch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    // Filename resolution is async so a large output folder cannot block the
    // UI isolate. Pump the test binding so that I/O can complete.
    for (var i = 0; i < 100 && engine.lastSession == null; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(engine.lastSession, isNotNull);
    await tester.runAsync(() async {
      engine.lastSession!.complete('/tmp/example.mp4');
      for (var i = 0; i < 50 && manager.tasks.isNotEmpty; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump();

    // The task must really have finished: an empty history alone would also
    // hold if it were still running or had failed.
    expect(manager.tasks, isEmpty);
    expect(manager.history.entries, isEmpty);
  });

  testWidgets('fetch configures and enqueues a download', (tester) async {
    final engine = FakeEngine();
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
    });

    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'https://example.invalid/watch?v=abc',
    );
    await tester.pump();
    await tester.tap(find.text('Fetch'));
    await tester.pumpAndSettle();

    expect(find.text('Example video'), findsOneWidget);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    // Filename resolution is async so a large output folder cannot block the
    // UI isolate. Pump the test binding so that I/O can complete.
    for (var i = 0; i < 100 && engine.lastSession == null; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(engine.lastSession, isNotNull);
    await tester.runAsync(() async {
      engine.lastSession!.complete('/tmp/example.mp4');
      for (var i = 0; i < 50 && manager.history.entries.isEmpty; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump();

    expect(manager.history.entries, hasLength(1));
    expect(manager.history.entries.first.title, 'Example video');
  });

  testWidgets('custom output filename dedupes against the existing file', (
    tester,
  ) async {
    final engine = FakeEngine();
    final outDir = Directory.systemTemp.createTempSync('talos_out');
    File('${outDir.path}${Platform.pathSeparator}clip.mp4')
        .writeAsStringSync('already here');
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/a',
          videoMode: true,
          outputDir: outDir.path,
          outputFilename: 'clip.mp4',
        ),
        title: 'Clip',
        kind: HistoryKind.video,
      );
      for (var i = 0; i < 100 && engine.lastRequest == null; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
    });

    expect(engine.lastRequest, isNotNull);
    expect(engine.lastRequest!.outputFilename, 'clip(1).mp4');
  });

  testWidgets('repeated download of the same video gets a fresh unique name', (
    tester,
  ) async {
    final engine = FakeEngine();
    final outDir = Directory.systemTemp.createTempSync('talos_dup');
    File('${outDir.path}${Platform.pathSeparator}Example video.mp4')
        .writeAsStringSync('first download');
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/a',
          videoMode: true,
          outputDir: outDir.path,
          includePlaylist: false,
        ),
        title: 'Example video',
        kind: HistoryKind.video,
      );
      for (var i = 0; i < 100 && engine.lastRequest == null; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
    });

    expect(engine.lastRequest, isNotNull);
    expect(engine.lastRequest!.outputFilename, 'Example video(1).%(ext)s');
  });

  testWidgets('first download of a video uses the plain title template', (
    tester,
  ) async {
    final engine = FakeEngine();
    final outDir = Directory.systemTemp.createTempSync('talos_first');
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/b',
          videoMode: true,
          outputDir: outDir.path,
          includePlaylist: false,
        ),
        title: 'Fresh clip',
        kind: HistoryKind.video,
      );
      for (var i = 0; i < 100 && engine.lastRequest == null; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
    });

    expect(engine.lastRequest, isNotNull);
    expect(engine.lastRequest!.outputFilename, 'Fresh clip.%(ext)s');
  });

  testWidgets('retry targets the configured per-type folder', (tester) async {
    final engine = FakeEngine();
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      // Keep the task from starting, then stop it: retry only applies to a
      // task that is no longer running.
      await manager.settings.mutate(
        (s) => s.copyWith(
          videoFolder: 'vfolder',
          audioFolder: 'afolder',
          queuePaused: true,
        ),
      );
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/a',
          videoMode: false,
          outputDir: 'ignored',
        ),
        title: 'Example audio',
        kind: HistoryKind.audio,
      );
      final task = manager.tasks.single;
      await manager.cancel(task);
      await manager.retry(task);
    });

    final retried = manager.tasks.first;
    expect(retried.request.outputDir, 'afolder');
  });

  HistoryEntry entry(
    String id, {
    required int dateMs,
    int? sizeBytes,
    String title = 'Item',
    HistoryKind kind = HistoryKind.video,
    bool favorite = false,
  }) {
    return HistoryEntry(
      id: id,
      title: title,
      url: 'https://example.invalid/$id',
      filePath: '/tmp/$id.mp4',
      kind: kind,
      dateMs: dateMs,
      sizeBytes: sizeBytes,
      favorite: favorite,
    );
  }

  test('sortedHistory orders by newest and oldest', () {
    final entries = [
      entry('a', dateMs: 100),
      entry('b', dateMs: 300),
      entry('c', dateMs: 200),
    ];
    expect(sortedHistory(entries, 'newest').map((e) => e.id).toList(), [
      'b',
      'c',
      'a',
    ]);
    expect(sortedHistory(entries, 'oldest').map((e) => e.id).toList(), [
      'a',
      'c',
      'b',
    ]);
  });

  test('sortedHistory handles sizes, titles and an unknown sort', () {
    final entries = [
      entry('a', dateMs: 100, sizeBytes: 500, title: 'beta'),
      entry('b', dateMs: 300, sizeBytes: null, title: 'Alpha'),
      entry('c', dateMs: 200, sizeBytes: 1000, title: 'charlie'),
    ];
    expect(sortedHistory(entries, 'largest').map((e) => e.id).toList(), [
      'c',
      'a',
      'b',
    ]);
    expect(sortedHistory(entries, 'smallest').map((e) => e.id).toList(), [
      'b',
      'a',
      'c',
    ]);
    expect(sortedHistory(entries, 'title').map((e) => e.id).toList(), [
      'b',
      'a',
      'c',
    ]);
    expect(sortedHistory(entries, 'bogus').map((e) => e.id).toList(), [
      'b',
      'c',
      'a',
    ]);
  });

  test(
    'filterHistoryEntries combines query kind favorite period collection',
    () {
      final now = DateTime(2026, 12, 11).millisecondsSinceEpoch;
      final day = const Duration(days: 1).inMilliseconds;
      final entries = [
        entry('a', dateMs: now - day, title: 'Cat video')
          ..collection = 'Animals',
        entry(
          'b',
          dateMs: now - 3 * day,
          title: 'Dog song',
          kind: HistoryKind.audio,
          favorite: true,
        )..collection = 'Animals',
        entry('c', dateMs: now - 40 * day, title: 'Old cat')
          ..collection = 'Archive',
        entry('d', dateMs: 0, title: 'Undated cat'),
      ];
      List<String> ids(List<HistoryEntry> rows) =>
          rows.map((e) => e.id).toList();
      expect(ids(filterHistoryEntries(entries, query: 'cat', nowMs: now)), [
        'a',
        'c',
        'd',
      ]);
      expect(
        ids(filterHistoryEntries(entries, kind: HistoryKind.audio, nowMs: now)),
        ['b'],
      );
      expect(
        ids(filterHistoryEntries(entries, favoritesOnly: true, nowMs: now)),
        ['b'],
      );
      expect(
        ids(filterHistoryEntries(entries, addedWithinDays: 7, nowMs: now)),
        ['a', 'b'],
      );
      expect(
        ids(filterHistoryEntries(entries, collection: 'Animals', nowMs: now)),
        ['a', 'b'],
      );
      expect(collectionsOf(entries), ['Animals', 'Archive']);
    },
  );

  test('download streak counts consecutive days ending today or yesterday', () {
    final now = DateTime(2026, 12, 11, 15);
    int dayMs(int daysAgo) =>
        now.subtract(Duration(days: daysAgo)).millisecondsSinceEpoch;
    final entries = [
      entry('a', dateMs: dayMs(0)),
      entry('b', dateMs: dayMs(1)),
      entry('c', dateMs: dayMs(2)),
      entry('d', dateMs: dayMs(5)),
    ];
    expect(buildInsights(entries, now: now).downloadStreakDays, 3);
    // Nothing today yet: the streak ending yesterday still counts.
    final yesterdayOnly = [
      entry('a', dateMs: dayMs(1)),
      entry('b', dateMs: dayMs(2)),
    ];
    expect(buildInsights(yesterdayOnly, now: now).downloadStreakDays, 2);
    // A gap two days ago breaks it.
    final broken = [entry('a', dateMs: dayMs(0)), entry('b', dateMs: dayMs(3))];
    expect(buildInsights(broken, now: now).downloadStreakDays, 1);
    expect(buildInsights([], now: now).downloadStreakDays, 0);
  });

  test('missing and stale helpers only judge local dated files', () {
    final entries = [
      entry('a', dateMs: 100),
      entry('b', dateMs: 100)..filePath = 'content://media/b',
      entry('c', dateMs: 100)..filePath = '',
      entry('d', dateMs: 100),
    ];
    final missing = missingFileEntries(entries, (e) => e.id != 'a');
    expect(missing.map((e) => e.id).toList(), ['a']);
    expect(staleEntries(entries, 200).map((e) => e.id).toList(), [
      'a',
      'b',
      'c',
      'd',
    ]);
    expect(staleEntries(entries, 100), isEmpty);
  });

  test('last30Days buckets count the last thirty days oldest first', () {
    final now = DateTime(2026, 12, 11, 15);
    int dayMs(int daysAgo) =>
        now.subtract(Duration(days: daysAgo)).millisecondsSinceEpoch;
    final stats = buildInsights([
      entry('a', dateMs: dayMs(0)),
      entry('b', dateMs: dayMs(0)),
      entry('c', dateMs: dayMs(29)),
      entry('d', dateMs: dayMs(30)),
      entry('e', dateMs: dayMs(45)),
    ], now: now);
    expect(stats.last30Days, hasLength(30));
    expect(stats.last30Days.last, 2);
    expect(stats.last30Days.first, 1);
    expect(stats.last30Days.fold<int>(0, (a, b) => a + b), 3);
  });

  test('summarizeActivity totals days and finds the busiest day', () {
    final summary = summarizeActivity([0, 3, 1, 3, 0, 2]);
    expect(summary.total, 9);
    expect(summary.activeDays, 4);
    // Earliest day wins ties, so the first 3-download day is busiest.
    expect(summary.busiestIndex, 1);
    expect(summary.busiestCount, 3);
    final empty = summarizeActivity([]);
    expect(empty.total, 0);
    expect(empty.busiestIndex, -1);
    final zeros = summarizeActivity([0, 0, 0]);
    expect(zeros.activeDays, 0);
    expect(zeros.busiestIndex, -1);
    expect(zeros.busiestCount, 0);
  });

  test('weekOverWeek compares the last seven days to the prior seven', () {
    final days = List<int>.filled(30, 0);
    days[29] = 2; // today
    days[23] = 1; // 6 days ago
    days[22] = 3; // 7 days ago, the previous week
    final week = weekOverWeek(days);
    expect(week.current, 3);
    expect(week.previous, 3);
    // A short series clamps the previous window instead of throwing.
    expect(weekOverWeek(List<int>.filled(10, 1)), (current: 7, previous: 3));
    expect(weekOverWeek(const []), (current: 0, previous: 0));
  });

  test('diagnostics summary text carries version and queue counts', () async {
    final l = await AppLocalizations.delegate.load(const Locale('en'));
    final text = buildDiagnosticsSummary(
      l,
      engineReady: true,
      engineVersion: '2026.10.26',
      ffmpegPath: '/usr/bin/ffmpeg',
      historyTotal: 42,
      running: 1,
      queued: 2,
      paused: 0,
      queuePaused: false,
      wifiOnly: true,
    );
    expect(
      text,
      contains('Talos ${TalosInfo.appVersion} (${TalosInfo.buildNumber})'),
    );
    expect(text, contains('Engine status: Engine is ready'));
    expect(text, contains('yt-dlp version: 2026.10.26'));
    expect(text, contains('FFmpeg: /usr/bin/ffmpeg'));
    expect(text, contains('Finished downloads: 42'));
    expect(text, contains('1 running, 2 queued, 0 paused'));
    expect(text, contains('Download on WiFi only: On'));
    final missing = buildDiagnosticsSummary(
      l,
      engineReady: false,
      engineVersion: null,
      ffmpegPath: null,
      historyTotal: 0,
      running: 0,
      queued: 0,
      paused: 0,
      queuePaused: true,
      wifiOnly: false,
    );
    expect(missing, contains('yt-dlp version: -'));
    expect(missing, contains('FFmpeg: -'));
  });

  test(
    'localizeEngineError maps common failures and passes unknown through',
    () async {
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      String? map(String text) => localizeEngineError(l, text);
      expect(map('stalled'), contains('stopped by the watchdog'));
      expect(map('ERROR: HTTP Error 429: Too Many Requests'), contains('429'));
      expect(
        map('ERROR: Unsupported URL: https://example.com/x'),
        contains('not a supported'),
      );
      expect(
        map('Requested format is not available'),
        contains('No downloadable format'),
      );
      expect(
        map('urlopen error [Errno 104] Connection reset by peer'),
        contains('Network problem'),
      );
      expect(map('HTTP Error 410: Gone'), contains('video is unavailable'));
      // Pre-existing mappings keep working after the refactor.
      expect(map('HTTP Error 403: Forbidden'), contains('403'));
      expect(map('This video is unavailable'), contains('unavailable'));
      expect(map('ERROR: Private video'), contains('private'));
      expect(map('some totally unknown failure'), isNull);
    },
  );

  testWidgets('failed task card shows unrecognized errors unchanged', (
    tester,
  ) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: BrokenStreamEngine());
      await manager.settings.mutate((s) => s.copyWith(autoRetryAttempts: 0));
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/broken',
          videoMode: true,
          outputDir: 'out',
        ),
        title: 'Broken card video',
        kind: HistoryKind.video,
      );
      for (var i = 0; i < 300; i++) {
        if (manager.tasks.isNotEmpty &&
            manager.tasks.first.status == TaskStatus.failed) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(manager.tasks.first.status, TaskStatus.failed);
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    expect(find.textContaining('event stream'), findsWidgets);
    await tester.runAsync(() async => manager.resetAll());
  });

  test('site breakdown groups by host largest first', () {
    HistoryEntry at(String id, String url, int size) => HistoryEntry(
      id: id,
      title: id,
      url: url,
      filePath: '/tmp/$id.mp4',
      kind: HistoryKind.video,
      dateMs: 100,
      sizeBytes: size,
    );
    final rows = siteBreakdown([
      at('a', 'https://www.youtube.com/watch?v=1', 300),
      at('b', 'https://www.youtube.com/watch?v=2', 200),
      at('c', 'https://vimeo.com/123', 900),
      at('d', 'not a url', 5000),
    ]);
    expect(rows.map((r) => r.host).toList(), ['vimeo.com', 'www.youtube.com']);
    expect(rows.last.count, 2);
    expect(rows.last.bytes, 500);
  });

  test('saved link move swaps order and persists', () async {
    final store = await SavedLinkStore.load();
    await store.add('https://example.com/first');
    await store.add('https://example.com/second');
    await store.add('https://example.com/third');
    // Newest first: third, second, first.
    final third = store.entries.firstWhere((l) => l.text.endsWith('third'));
    await store.move(third.id, 1);
    expect(store.entries.map((l) => l.text).toList(), [
      'https://example.com/second',
      'https://example.com/third',
      'https://example.com/first',
    ]);
    final reloaded = await SavedLinkStore.load();
    expect(reloaded.entries.map((l) => l.text).toList(), [
      'https://example.com/second',
      'https://example.com/third',
      'https://example.com/first',
    ]);
    // Moving past either end is a no-op.
    await store.move(reloaded.entries.first.id, -1);
    expect(store.entries.first.text, 'https://example.com/second');
  });

  test('settings only export carries settings without history', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate(
      (s) => s.copyWith(proxy: 'http://127.0.0.1:9000'),
    );
    final json = TalosBackup.exportSettingsOnlyJson(manager);
    expect(json, contains('"format": "talos-backup"'));
    expect(json, contains('http://127.0.0.1:9000'));
    expect(json, isNot(contains('"history"')));
  });

  test('collection breakdown counts bytes and skips uncollected', () {
    final entries = [
      entry('a', dateMs: 1, sizeBytes: 100)..collection = 'Music',
      entry('b', dateMs: 2, sizeBytes: 300)..collection = 'Music',
      entry('c', dateMs: 3, sizeBytes: 50)..collection = 'Clips',
      entry('d', dateMs: 4, sizeBytes: 999),
    ];
    final rows = collectionBreakdown(entries);
    expect(rows, hasLength(2));
    expect(rows.first.name, 'Music');
    expect(rows.first.count, 2);
    expect(rows.first.bytes, 400);
    expect(rows.last.name, 'Clips');
  });

  test('setCollectionMany applies once and persists', () async {
    final store = await HistoryStore.load();
    await store.add(entry('m1', dateMs: 100));
    await store.add(entry('m2', dateMs: 200));
    await store.add(entry('m3', dateMs: 300));
    final changed = await store.setCollectionMany([
      'm1',
      'm3',
      'missing',
    ], '  Bulk   Picks ');
    expect(changed, 2);
    final reloaded = await HistoryStore.load();
    expect(
      reloaded.entries.firstWhere((e) => e.id == 'm1').collection,
      'Bulk Picks',
    );
    expect(
      reloaded.entries.firstWhere((e) => e.id == 'm3').collection,
      'Bulk Picks',
    );
    expect(reloaded.entries.firstWhere((e) => e.id == 'm2').collection, '');
    expect(await store.setCollectionMany([], 'x'), 0);
  });

  test('collection persists and normalizes on set', () async {
    final store = await HistoryStore.load();
    final item = entry('col1', dateMs: 100)..collection = 'Workshops';
    await store.add(item);
    await store.setCollection('col1', '  My   Music  ');
    final reloaded = (await HistoryStore.load()).entries.single;
    expect(reloaded.collection, 'My Music');
    await store.setCollection('col1', 'x' * 60);
    final capped = (await HistoryStore.load()).entries.single;
    expect(capped.collection.length, 40);
    await store.setCollection('col1', '');
    expect((await HistoryStore.load()).entries.single.collection, '');
  });

  test('new settings parse defensively and round trip', () {
    final parsed = TalosSettings.fromJson({
      'autoDeleteFilesAfterDays': 90,
      'finishedGridView': true,
    });
    expect(parsed.autoDeleteFilesAfterDays, 90);
    expect(parsed.finishedGridView, isTrue);
    final bad = TalosSettings.fromJson({
      'autoDeleteFilesAfterDays': 'soon',
      'finishedGridView': 'grid',
    });
    expect(bad.autoDeleteFilesAfterDays, 0);
    expect(bad.finishedGridView, isFalse);
    final copied = parsed.copyWith(finishedGridView: false);
    expect(copied.finishedGridView, isFalse);
    expect(copied.autoDeleteFilesAfterDays, 90);
    expect(
      TalosSettings.fromJson(copied.toJson()).autoDeleteFilesAfterDays,
      90,
    );
  });

  test('removeMany removes only matching ids and persists', () async {
    final store = await HistoryStore.load();
    await store.add(entry('a', dateMs: 1));
    await store.add(entry('b', dateMs: 2));
    await store.add(entry('c', dateMs: 3));
    await store.removeMany(['a', 'c', 'missing']);
    expect(store.entries.map((e) => e.id).toList(), ['b']);
    final reloaded = await HistoryStore.load();
    expect(reloaded.entries.map((e) => e.id).toList(), ['b']);
    await store.removeMany([]);
    expect(store.entries, hasLength(1));
  });

  test('history restore puts an entry back in date order for undo', () async {
    final store = await HistoryStore.load();
    final restored = entry('b', dateMs: 200);
    await store.add(entry('a', dateMs: 100));
    await store.add(entry('c', dateMs: 300));
    await store.restore(restored);
    expect(store.entries.map((e) => e.id).toList(), ['c', 'b', 'a']);
    // Restoring twice must not duplicate the row.
    await store.restore(restored);
    expect(store.entries, hasLength(3));
    final reloaded = await HistoryStore.load();
    expect(reloaded.entries.map((e) => e.id).toList(), ['c', 'b', 'a']);
  });

  test('history hero tag is stable per entry', () {
    expect(historyHeroTag('x'), historyHeroTag('x'));
    expect(historyHeroTag('x'), isNot(historyHeroTag('y')));
    // Same entry on two visible tabs must not collide (shell bug fix).
    expect(
      historyHeroTag('x', source: 'home'),
      isNot(historyHeroTag('x', source: 'downloads')),
    );
    expect(historyHeroTag('x'), 'history-player-x');
  });

  test('formatDate is empty for undated entries', () {
    expect(formatDate(0), '');
    expect(formatDate(-5), '');
    expect(formatDate(1700000000000), isNotEmpty);
  });

  test('csv export round trips the collection column', () async {
    final store = await HistoryStore.load();
    final item = entry('csv1', dateMs: 100)..collection = 'Workshops';
    await store.add(item);
    final csv = store.exportCsv();
    expect(csv.split('\n').first, contains('collection'));
    final restored = historyFromCsv(csv);
    expect(
      restored.firstWhere((e) => e.title == item.title).collection,
      'Workshops',
    );
    // An old header without the column still parses (collection empty).
    const oldCsv =
        'title,url,kind,filePath,sizeBytes,dateMs,favorite\n'
        'Old,https://example.com/o,video,/tmp/o.mp4,10,100,0\n';
    expect(historyFromCsv(oldCsv).single.collection, '');
  });

  test('player queue indexes stop at both ends', () {
    expect(nextQueueIndex(0, 3), 1);
    expect(nextQueueIndex(2, 3), isNull);
    expect(nextQueueIndex(0, 1), isNull);
    expect(previousQueueIndex(2, 3), 1);
    expect(previousQueueIndex(0, 3), isNull);
  });

  test('volume drag raises volume upward and clamps', () {
    expect(volumeForVerticalDrag(0.5, -100), closeTo(1.0, 0.001));
    expect(volumeForVerticalDrag(0.5, 100), closeTo(0.0, 0.001));
    expect(volumeForVerticalDrag(0.5, -500), 1.0);
    expect(volumeForVerticalDrag(0.5, 500), 0.0);
    expect(volumeForVerticalDrag(0.8, 0), closeTo(0.8, 0.001));
  });

  test('forward message round trips only with the right token', () {
    final encoded = encodeForwardMessage('secret', 'https://example.com/x');
    expect(encoded.endsWith('\n'), isTrue);
    expect(decodeForwardMessage(encoded, 'secret'), 'https://example.com/x');
    expect(decodeForwardMessage(encoded, 'wrong'), isNull);
    expect(decodeForwardMessage('not json', 'secret'), isNull);
    expect(
      decodeForwardMessage('{"token":"secret","link":"  "}', 'secret'),
      isNull,
    );
    expect(decodeForwardMessage('{"token":"secret"}', 'secret'), isNull);
    expect(decodeForwardMessage('[]', 'secret'), isNull);
    // The token must be a string: a JSON number or list never matches.
    expect(decodeForwardMessage('{"token":123,"link":"x"}', '123'), isNull);
  });

  test('constantTimeEquals compares the whole string', () {
    expect(constantTimeEquals('secret', 'secret'), isTrue);
    expect(constantTimeEquals('', ''), isTrue);
    expect(constantTimeEquals('secret', 'secreT'), isFalse);
    expect(constantTimeEquals('secret', 'secret-longer'), isFalse);
    expect(constantTimeEquals('abc', 'abd'), isFalse);
    expect(constantTimeEquals('abc', 'ab'), isFalse);
  });

  test('binary download guard stops oversized responses', () {
    const limit = DesktopEngine.maxBinaryDownloadBytes;
    expect(DesktopEngine.binaryDownloadExceeds(0, null, limit), isFalse);
    expect(DesktopEngine.binaryDownloadExceeds(0, limit, limit), isFalse);
    expect(DesktopEngine.binaryDownloadExceeds(0, limit + 1, limit), isTrue);
    expect(DesktopEngine.binaryDownloadExceeds(limit, null, limit), isFalse);
    expect(
      DesktopEngine.binaryDownloadExceeds(limit + 1, null, limit),
      isTrue,
    );
  });

  test('endpoint file parse rejects nonsense', () {
    expect(
      SingleInstanceEndpoint.tryParse('{"port": 1234, "token": "abc"}')?.port,
      1234,
    );
    expect(SingleInstanceEndpoint.tryParse('garbage'), isNull);
    expect(
      SingleInstanceEndpoint.tryParse('{"port": 0, "token": "a"}'),
      isNull,
    );
    expect(
      SingleInstanceEndpoint.tryParse('{"port": 99999, "token": "a"}'),
      isNull,
    );
    expect(SingleInstanceEndpoint.tryParse('{"port": 12}'), isNull);
    expect(
      SingleInstanceEndpoint.tryParse('{"port": 12, "token": ""}'),
      isNull,
    );
  });

  test('single instance forwards a link over a real socket', () async {
    final primary = await TalosSingleInstance.tryBecomePrimary();
    expect(primary, isNotNull);
    String? received;
    final done = Completer<void>();
    primary!.onLink = (link) {
      received = link;
      if (!done.isCompleted) done.complete();
    };
    try {
      final endpoint = await TalosSingleInstance.readEndpoint();
      expect(endpoint, isNotNull);
      expect(
        await TalosSingleInstance.forwardLink(
          endpoint!,
          'https://example.com/warm',
        ),
        isTrue,
      );
      await done.future.timeout(const Duration(seconds: 5));
      expect(received, 'https://example.com/warm');
      // A wrong token must be ignored by the primary.
      received = null;
      await TalosSingleInstance.forwardLink(
        SingleInstanceEndpoint(port: endpoint.port, token: 'forged'),
        'https://example.com/evil',
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(received, isNull);
    } finally {
      await primary.close();
    }
  });

  test('media bridge is a no-op without a platform channel', () async {
    expect(
      await TalosStorageBridge.setMediaState(
        title: 'Test',
        playing: true,
        positionMs: 1000,
        durationMs: 60000,
      ),
      isFalse,
    );
    expect(await TalosStorageBridge.hideMediaSession(), isFalse);
  });

  test('probe payload exposes subtitle languages', () {
    final probe = parseProbeJson('''
{
  "title": "Demo",
  "webpage_url": "https://example.com/demo",
  "subtitles": {"en": [{"ext": "vtt"}], "id": [{"ext": "vtt"}]},
  "automatic_captions": {"en": [{"ext": "vtt"}], "de": [{"ext": "vtt"}]}
}
''');
    expect(probe.subtitleLangs, ['en', 'id', 'de']);
    final none = parseProbeJson(
      '{"title": "Quiet", "webpage_url": "https://example.com/q"}',
    );
    expect(none.subtitleLangs, isEmpty);
  });

  test('settings folders default-video and audio are independent', () {
    final settings = TalosSettings(videoFolder: '/v', audioFolder: '/a');
    expect(settings.videoFolder, '/v');
    expect(settings.audioFolder, '/a');
    expect(settings.downloadFolder, isNull);
    final roundTrip = TalosSettings.fromJson(settings.toJson());
    expect(roundTrip.videoFolder, '/v');
    expect(roundTrip.audioFolder, '/a');
    // A stale downloadFolderSAF never leaks into the per-type folders.
    final withSaf = TalosSettings.fromJson({
      'downloadFolderSAF': 'content://tree/x',
    });
    expect(withSaf.videoFolder, isNull);
    expect(withSaf.audioFolder, isNull);
  });

  test('READMEs stay in parity and carry no literal escapes', () {
    final en = File('README.md').readAsStringSync();
    final id = File('README.id.md').readAsStringSync();
    List<String> headings(String body) =>
        body.split('\n').where((l) => l.startsWith('## ')).toList();
    List<String> featureRows(String body) =>
        body.split('\n').where((l) => l.startsWith('| **')).toList();
    expect(headings(id), hasLength(headings(en).length));
    expect(featureRows(id), hasLength(featureRows(en).length));
    for (final body in [en, id]) {
      expect(body, isNot(contains(r'\n|')));
      expect(body, isNot(contains('Talos-v0.104.0-')));
    }
    expect(en, contains('Talos-v${TalosInfo.appVersion}-windows-x64.zip'));
    expect(id, contains('Talos-v${TalosInfo.appVersion}-windows-x64.zip'));
    expect(en, contains('Talos-v${TalosInfo.appVersion}-macos.zip'));
  });

  test('release notes file exists for the current version', () {
    final notes = File('release-notes-v${TalosInfo.appVersion}.md');
    expect(notes.existsSync(), isTrue);
    final body = notes.readAsStringSync();
    expect(body, contains('# English'));
    expect(body, contains('# Bahasa Indonesia'));
    expect(body, contains('## Install / Update'));
    expect(body, contains('## Instalasi / Update'));
    // macOS is honestly unsigned, and no release may claim otherwise.
    expect(body.toLowerCase(), contains('unsigned'));
    expect(body.toLowerCase(), isNot(contains('signed and notarized')));
  });

  test('presetForUrl matches exact and parent hosts only', () {
    DownloadPreset preset(String id, String pattern) => DownloadPreset(
      id: id,
      name: id,
      videoMode: true,
      maxHeight: 720,
      audioFormat: 'mp3',
      audioBitrate: '192',
      embedSubtitles: true,
      embedMetadata: true,
      sitePattern: pattern,
    );
    final presets = [
      preset('plain', ''),
      preset('yt', 'youtube.com'),
      preset('vm', 'vimeo.com'),
    ];
    expect(presetForUrl(presets, 'https://youtube.com/watch?v=1')?.id, 'yt');
    expect(presetForUrl(presets, 'https://music.youtube.com/x')?.id, 'yt');
    expect(presetForUrl(presets, 'https://notyoutube.com/x'), isNull);
    expect(presetForUrl(presets, 'https://example.com/x'), isNull);
    expect(presetForUrl(presets, 'not a url'), isNull);
    // Round trip keeps the pattern.
    final restored = DownloadPreset.fromJson(presets[1].toJson());
    expect(restored.sitePattern, 'youtube.com');
  });

  test('subtitle sidecar matching is same stem srt or vtt', () {
    expect(isSubtitleSidecarFor('Movie.srt', 'Movie.mp4'), isTrue);
    expect(isSubtitleSidecarFor('movie.VTT', 'Movie.MP4'), isTrue);
    expect(isSubtitleSidecarFor('Movie.en.srt', 'Movie.mp4'), isFalse);
    expect(isSubtitleSidecarFor('Other.srt', 'Movie.mp4'), isFalse);
    expect(isSubtitleSidecarFor('Movie.mp4', 'Movie.mp4'), isFalse);
    expect(isSubtitleSidecarFor('Movie.srt', 'Movie'), isFalse);
  });

  test('scrub target maps drag linearly and clamps to bounds', () {
    const start = Duration(seconds: 30);
    const duration = Duration(seconds: 120);
    // Half the width to the right = half the duration forward, clamped
    // at the end; dragging back past zero clamps at the start.
    expect(scrubTarget(start, 200, 400, duration), const Duration(seconds: 90));
    expect(scrubTarget(start, -400, 400, duration), Duration.zero);
    expect(scrubTarget(start, 4000, 400, duration), duration);
    expect(scrubTarget(start, 100, 0, duration), start);
    expect(scrubTarget(start, 100, 400, Duration.zero), start);
  });

  test('caption tracks parse stem and stem.lang, sorted plain first', () {
    final tracks = captionTracksFor('Movie.mp4', [
      'Movie.en.srt',
      'Movie.id.vtt',
      'Movie.srt',
      'Other.en.srt',
      'Movie.en.extra.srt',
      'Movie.txt',
      '/some/dir/Movie.de.srt',
    ]);
    expect(tracks.map((t) => t.language).toList(), ['', 'de', 'en', 'id']);
    expect(tracks.first.fileName, 'Movie.srt');
    expect(tracks[1].path, '/some/dir/Movie.de.srt');
    expect(tracks[2].isVtt, isFalse);
    expect(tracks[3].isVtt, isTrue);
    // The old single-track matcher still agrees on the plain name.
    expect(isSubtitleSidecarFor('Movie.srt', 'Movie.mp4'), isTrue);
  });

  test('ffprobe parser keeps subtitle streams sorted by index', () {
    final tracks = parseFfprobeSubtitleTracks('''
{"streams":[
  {"index": 2, "codec_type": "subtitle", "codec_name": "mov_text",
   "tags": {"language": "ind", "title": "Bahasa"}},
  {"index": 0, "codec_type": "video", "codec_name": "h264"},
  {"index": 3, "codec_type": "subtitle", "codec_name": "subrip",
   "tags": {"language": "eng"}},
  {"index": 1, "codec_type": "audio", "codec_name": "aac"}
]}
''');
    expect(tracks.map((t) => t.index).toList(), [2, 3]);
    expect(tracks.first.language, 'ind');
    expect(tracks.first.codec, 'mov_text');
    expect(tracks.first.codecName, 'Bahasa');
    expect(parseFfprobeSubtitleTracks('not json'), isEmpty);
    expect(parseFfprobeSubtitleTracks('{}'), isEmpty);
    expect(parseFfprobeSubtitleTracks('{"streams": "nope"}'), isEmpty);
  });

  test('android track list parser is total on bad payloads', () {
    final tracks = parseEmbeddedSubtitleTracks(
      '[{"index": 4, "language": "jpn", "codec": "ass", "title": "JP"},'
      '{"index": -1, "language": "x"}, {"nope": true}]',
    );
    expect(tracks, hasLength(1));
    expect(tracks.single.index, 4);
    expect(tracks.single.language, 'jpn');
    expect(parseEmbeddedSubtitleTracks('oops'), isEmpty);
    expect(parseEmbeddedSubtitleTracks('{}'), isEmpty);
  });

  test('pickCaptionTrack prefers the global subtitle language', () {
    final tracks = captionTracksFor('Movie.mp4', [
      'Movie.srt',
      'Movie.en.srt',
      'Movie.id.srt',
    ]);
    expect(pickCaptionTrack(tracks, preferredLanguage: 'id')?.language, 'id');
    expect(pickCaptionTrack(tracks, preferredLanguage: 'EN')?.language, 'en');
    expect(pickCaptionTrack(tracks, preferredLanguage: 'fr')?.language, '');
    expect(pickCaptionTrack(const [], preferredLanguage: 'en'), isNull);
  });

  test('caption overlay needs enable, track, and text', () {
    expect(
      captionVisible(enabled: true, available: true, text: 'Hello'),
      isTrue,
    );
    expect(
      captionVisible(enabled: false, available: true, text: 'Hello'),
      isFalse,
    );
    expect(
      captionVisible(enabled: true, available: false, text: 'Hello'),
      isFalse,
    );
    expect(captionVisible(enabled: true, available: true, text: ''), isFalse);
  });

  test('up next offers only once per completion', () {
    expect(
      shouldOfferUpNext(
        isCompleted: true,
        hasNext: true,
        alreadyShowing: false,
        switching: false,
      ),
      isTrue,
    );
    expect(
      shouldOfferUpNext(
        isCompleted: true,
        hasNext: true,
        alreadyShowing: true,
        switching: false,
      ),
      isFalse,
    );
    expect(
      shouldOfferUpNext(
        isCompleted: true,
        hasNext: false,
        alreadyShowing: false,
        switching: false,
      ),
      isFalse,
    );
    expect(
      shouldOfferUpNext(
        isCompleted: false,
        hasNext: true,
        alreadyShowing: false,
        switching: false,
      ),
      isFalse,
    );
  });

  test('small text styles use tabular figures for numeric labels', () {
    final theme = TalosTheme.build(
      brightness: Brightness.dark,
      accent: TalosAccent.bronze,
    );
    for (final style in [
      theme.textTheme.bodySmall,
      theme.textTheme.labelMedium,
      theme.textTheme.labelSmall,
    ]) {
      expect(style?.fontFeatures, contains(FontFeature.tabularFigures()));
    }
  });

  test('sheet and dialog radii come from the design tokens', () {
    final theme = TalosTheme.build(
      brightness: Brightness.light,
      accent: TalosAccent.bronze,
    );
    final sheetShape = theme.bottomSheetTheme.shape;
    expect(sheetShape, isA<RoundedRectangleBorder>());
    expect(
      (sheetShape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.vertical(top: Radius.circular(TalosRadius.sheet)),
    );
    final dialogShape = theme.dialogTheme.shape;
    expect(dialogShape, isA<RoundedRectangleBorder>());
    expect(
      (dialogShape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(TalosRadius.dialog),
    );
  });

  test('auto advance only on completion with a next item', () {
    expect(shouldAutoAdvance(isCompleted: true, hasNext: true), isTrue);
    expect(shouldAutoAdvance(isCompleted: true, hasNext: false), isFalse);
    expect(shouldAutoAdvance(isCompleted: false, hasNext: true), isFalse);
  });

  test('A-B repeat loops only past a valid range end', () {
    const start = Duration(seconds: 10);
    const end = Duration(seconds: 20);
    expect(
      shouldLoopRepeat(
        repeatStart: start,
        repeatEnd: end,
        position: const Duration(seconds: 21),
      ),
      isTrue,
    );
    expect(
      shouldLoopRepeat(
        repeatStart: start,
        repeatEnd: end,
        position: const Duration(seconds: 15),
      ),
      isFalse,
    );
    expect(
      shouldLoopRepeat(
        repeatStart: end,
        repeatEnd: start,
        position: const Duration(seconds: 25),
      ),
      isFalse,
    );
    expect(
      shouldLoopRepeat(
        repeatStart: null,
        repeatEnd: end,
        position: const Duration(seconds: 25),
      ),
      isFalse,
    );
  });

  test('skip target clamps to zero and duration', () {
    expect(
      skipTarget(
        const Duration(seconds: 5),
        const Duration(seconds: -10),
        const Duration(seconds: 60),
      ),
      Duration.zero,
    );
    expect(
      skipTarget(
        const Duration(seconds: 55),
        const Duration(seconds: 30),
        const Duration(seconds: 60),
      ),
      const Duration(seconds: 60),
    );
  });

  test('parseUrlList skips comments blanks and duplicates', () {
    final urls = parseUrlList('''
# a comment

https://example.com/a extra words
https://example.com/b
https://example.com/a
ftp://example.com/nope
not-a-url
  https://example.com/c  
''');
    expect(urls, [
      'https://example.com/a',
      'https://example.com/b',
      'https://example.com/c',
    ]);
    expect(parseUrlList(''), isEmpty);
    expect(parseUrlList('# only a comment'), isEmpty);
  });

  test('retry budget is zero for stable failures only', () {
    expect(
      retryCategoryForError('ERROR: Permission denied'),
      RetryCategory.stable,
    );
    expect(
      retryCategoryForError('No space left on device'),
      RetryCategory.stable,
    );
    expect(
      retryCategoryForError('Connection timed out'),
      RetryCategory.transient,
    );
    expect(
      retryCategoryForError('HTTP 503 unavailable'),
      RetryCategory.transient,
    );
    expect(retryCategoryForError('something odd'), RetryCategory.unknown);
    expect(retryBudgetForError('Permission denied', 3), 0);
    expect(retryBudgetForError('cancelled', 3), 0);
    expect(retryBudgetForError(null, 3), 0);
    expect(retryBudgetForError('Connection reset by peer', 2), 2);
    expect(retryBudgetForError('something odd', 1), 1);
  });

  test('queue remaining sums known ETAs of waiting tasks', () {
    DownloadTask task(String id, TaskStatus status, double? eta) {
      return DownloadTask(
          id: id,
          title: id,
          url: 'https://example.com/$id',
          kind: HistoryKind.video,
          request: DownloadRequest(
            url: 'https://example.com/$id',
            videoMode: true,
            outputDir: 'out',
          ),
        )
        ..status = status
        ..etaSeconds = eta;
    }

    // Only the running task has a live ETA; queued/paused ETAs are stale
    // leftovers from earlier runs and must not be summed.
    final remaining = queueRemainingSeconds([
      task('a', TaskStatus.running, 30),
      task('b', TaskStatus.queued, 15),
      task('c', TaskStatus.queued, null),
      task('d', TaskStatus.paused, 99),
      task('e', TaskStatus.failed, 99),
    ]);
    expect(remaining, const Duration(seconds: 30));
    expect(queueRemainingSeconds([task('x', TaskStatus.queued, null)]), isNull);
  });

  test('widget state picks the running task and counts waiting work', () {
    DownloadTask task(String id, TaskStatus status, {double progress = 0}) {
      return DownloadTask(
          id: id,
          title: 'Title $id',
          url: 'https://example.com/$id',
          kind: HistoryKind.video,
          request: DownloadRequest(
            url: 'https://example.com/$id',
            videoMode: true,
            outputDir: 'out',
          ),
        )
        ..status = status
        ..progress = progress;
    }

    final idle = queueWidgetState([]);
    expect(idle.hasRunning, isFalse);
    expect(idle.queued, 0);
    expect(idle.title, '');

    final mixed = queueWidgetState([
      task('a', TaskStatus.running, progress: 0.42),
      task('b', TaskStatus.queued),
      task('c', TaskStatus.paused),
      task('d', TaskStatus.failed, progress: 0.9),
    ]);
    expect(mixed.title, 'Title a');
    expect(mixed.percent, 42);
    expect(mixed.queued, 2);
    expect(mixed.hasRunning, isTrue);
    expect(mixed.hasPaused, isTrue);
  });

  test('settings request carries transport headers and audio defaults', () {
    final settings = TalosSettings(
      proxy: 'http://127.0.0.1:8080',
      customHeaders: 'X-Test: 1',
      cookiesPath: '/tmp/cookies.txt',
      defaultAudioFormat: 'opus',
      defaultAudioBitrate: '256',
      sponsorBlockEnabled: true,
      sponsorBlockCategories: 'sponsor,selfpromo',
    );
    final audio = requestFromSettings(
      settings,
      url: 'https://example.com/song',
      audio: true,
      outputDir: 'out',
    );
    expect(audio.videoMode, isFalse);
    expect(audio.audioFormat, 'opus');
    expect(audio.audioBitrate, '256');
    expect(audio.customHeaders, 'X-Test: 1');
    expect(audio.proxy, 'http://127.0.0.1:8080');
    expect(audio.sponsorBlockCategories, 'sponsor,selfpromo');

    final video = requestFromSettings(
      settings.copyWith(defaultMaxHeight: 0),
      url: 'https://example.com/clip',
      audio: false,
      outputDir: 'out',
    );
    expect(video.videoMode, isTrue);
    expect(video.maxHeight, isNull);
  });

  test('queue move promote pause and resume keep waiting order', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
    QueuedDownload item(String id) => QueuedDownload(
      id: id,
      title: id,
      url: 'https://example.com/$id',
      kind: HistoryKind.video,
      request: DownloadRequest(
        url: 'https://example.com/$id',
        videoMode: true,
        outputDir: 'out',
      ),
    );
    await manager.importQueue([item('a'), item('b'), item('c')]);
    List<String> titles() => manager.tasks.map((t) => t.title).toList();
    expect(titles(), ['a', 'b', 'c']);

    final c = manager.tasks.firstWhere((t) => t.title == 'c');
    manager.moveTask(c, -1);
    expect(titles(), ['a', 'c', 'b']);
    manager.promoteTask(c);
    expect(titles(), ['c', 'a', 'b']);

    await manager.pauseTask(c);
    expect(c.status, TaskStatus.paused);
    // Paused work is still active work: clearing finished rows keeps it.
    manager.clearFinished();
    expect(manager.tasks, hasLength(3));
    expect(manager.activeTasks, hasLength(3));
    expect(manager.finishedTasks, isEmpty);

    await manager.resumeTask(c);
    expect(c.status, TaskStatus.queued);
    expect(c.etaSeconds, isNull);
    expect(titles(), ['c', 'a', 'b']);

    // The UI shows Cancel for paused tasks, so cancel must work there.
    await manager.pauseTask(c);
    expect(c.status, TaskStatus.paused);
    await manager.cancel(c);
    expect(c.status, TaskStatus.cancelled);
    await manager.resetAll();
  });

  test('queue concurrency two runs two tasks at once on desktop', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate((s) => s.copyWith(queueConcurrency: 2));
    QueuedDownload item(String id) => QueuedDownload(
      id: id,
      title: id,
      url: 'https://example.com/$id',
      kind: HistoryKind.video,
      request: DownloadRequest(
        url: 'https://example.com/$id',
        videoMode: true,
        outputDir: 'out',
      ),
    );
    await manager.importQueue([item('p1'), item('p2'), item('p3')]);
    // Fake sessions never finish, so exactly the first two may run while
    // the third waits for a free slot.
    for (
      var i = 0;
      i < 200 &&
          manager.tasks.where((t) => t.status == TaskStatus.running).length < 2;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(
      manager.tasks.where((t) => t.status == TaskStatus.running),
      hasLength(2),
    );
    expect(
      manager.tasks.where((t) => t.status == TaskStatus.queued),
      hasLength(1),
    );
    // Cancelling one running task must not disturb the other.
    final running = manager.tasks
        .where((t) => t.status == TaskStatus.running)
        .toList();
    await manager.cancel(running.first);
    for (
      var i = 0;
      i < 100 && running.first.status != TaskStatus.cancelled;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(running.first.status, TaskStatus.cancelled);
    expect(running.last.status, TaskStatus.running);
    await manager.resetAll();
  });

  test('bulk import probes and queues discovered urls', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate(
      (s) => s.copyWith(queuePaused: true, customHeaders: 'X-Test: 1'),
    );
    final result = await manager.enqueueDiscoveredUrls([
      'https://example.com/one',
      'https://example.com/two',
    ], audio: true);
    expect(result.queued, 2);
    expect(result.failed, 0);
    expect(manager.tasks, hasLength(2));
    expect(manager.tasks.first.request.videoMode, isFalse);
    expect(manager.tasks.first.request.customHeaders, 'X-Test: 1');
    await manager.resetAll();
  });

  test('link stack extracts candidates and dedupes in order', () {
    expect(
      extractLinkCandidates(
        'check https://example.com/watch?v=1. and https://a.b/c, plus text',
      ),
      ['https://example.com/watch?v=1', 'https://a.b/c'],
    );
    expect(extractLinkCandidates('no links here'), isEmpty);

    final stacked = mergeLinkStack(
      ['https://example.com/one'],
      'https://example.com/one https://example.com/two\nhttps://example.com/two',
    );
    expect(stacked, ['https://example.com/one', 'https://example.com/two']);
    // The existing list is never mutated by a merge.
    final base = ['https://example.com/one'];
    mergeLinkStack(base, 'https://example.com/two');
    expect(base, ['https://example.com/one']);
  });

  test('link stack label shows host and last segment, truncated', () {
    expect(
      linkStackLabel('https://www.youtube.com/watch?v=abc'),
      'www.youtube.com / watch',
    );
    final long = linkStackLabel(
      'https://example.com/some/really/long/path/segment-that-keeps-going',
    );
    expect(long.length, lessThanOrEqualTo(34));
    expect(long.endsWith('…'), isTrue);
    expect(linkStackLabel('not a url'), 'not a url');
  });

  testWidgets('link stack adds chips, dedupes, and removes one by one', (
    tester,
  ) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).first;
    await tester.enterText(field, 'https://example.com/first');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    expect(find.text('example.com / first'), findsOneWidget);
    expect(find.text('1 link(s) ready to download'), findsOneWidget);

    // Stacking the same link again must not duplicate the chip.
    await tester.enterText(field, 'https://example.com/first');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    expect(find.text('example.com / first'), findsOneWidget);
    expect(find.text('1 link(s) ready to download'), findsOneWidget);

    await tester.enterText(field, 'https://example.com/second');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    expect(find.text('2 link(s) ready to download'), findsOneWidget);

    // Deleting a chip removes only that link. Material 3 only reveals
    // the delete glyph on hover, so tap the chip's trailing edge.
    final chipRect = tester.getRect(find.byType(InputChip).first);
    await tester.tapAt(Offset(chipRect.right - 10, chipRect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('1 link(s) ready to download'), findsOneWidget);
  });

  testWidgets('batch fetch from the stack shows per-link progress', (
    tester,
  ) async {
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
    });
    await tester.pumpWidget(TalosApp(manager: manager, showIntro: false));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).first;
    // Stack two links one by one with the add button.
    await tester.enterText(field, 'https://example.com/one');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'https://example.com/two');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    expect(find.text('2 link(s) ready to download'), findsOneWidget);

    await tester.ensureVisible(find.text('Fetch all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fetch all'));
    // The busy spinner never settles, so step until the dialog appears.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('All as Video').evaluate().isNotEmpty) break;
    }
    expect(find.text('All as Video'), findsOneWidget);
    await tester.tap(find.text('All as Video'));
    // Probing and enqueueing run on real async work; wait for both tasks
    // to land, then repaint the sheet rows.
    await tester.runAsync(() async {
      for (var i = 0; i < 200 && manager.tasks.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Sheet rows reached Queued and the Close button is enabled.
    expect(find.text('Queued'), findsWidgets);
    expect(manager.tasks, hasLength(2));

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    // Stack cleared after a completed batch.
    expect(find.text('2 link(s) ready to download'), findsNothing);
    await tester.runAsync(() async => manager.resetAll());
  });

  test('deep link target resolves talos schemes and passes http through', () {
    expect(
      deepLinkTargetUrl('https://example.com/watch?v=1'),
      'https://example.com/watch?v=1',
    );
    expect(
      deepLinkTargetUrl(
        'talos://download?url=https%3A%2F%2Fexample.com%2Fwatch%3Fv%3D1',
      ),
      'https://example.com/watch?v=1',
    );
    expect(
      deepLinkTargetUrl('talos://download?u=https://example.com/x'),
      'https://example.com/x',
    );
    expect(deepLinkTargetUrl('talos://download'), isNull);
    expect(deepLinkTargetUrl('talos://download?url='), isNull);
    expect(deepLinkTargetUrl('   '), isNull);
    expect(
      deepLinkTargetUrl('  https://example.com/a  '),
      'https://example.com/a',
    );
  });

  test('system integration settings parse defensively', () {
    final parsed = TalosSettings.fromJson({
      'localeOverride': 'id',
      'reduceMotion': true,
      'amoledTheme': true,
      'autoBackup': true,
    });
    expect(parsed.locale, const Locale('id'));
    expect(parsed.reduceMotion, isTrue);
    expect(parsed.amoledTheme, isTrue);
    expect(parsed.autoBackup, isTrue);

    final bad = TalosSettings.fromJson({
      'localeOverride': 'klingon',
      'reduceMotion': 'yes',
      'amoledTheme': 1,
      'autoBackup': null,
    });
    expect(bad.locale, isNull);
    expect(bad.reduceMotion, isFalse);
    expect(bad.amoledTheme, isFalse);
    expect(bad.autoBackup, isFalse);

    expect(TalosSettings.fromJson({'queueConcurrency': 3}).queueConcurrency, 3);
    expect(
      TalosSettings.fromJson({'queueConcurrency': 'many'}).queueConcurrency,
      1,
    );
    expect(TalosSettings.fromJson({'queueConcurrency': 9}).queueConcurrency, 1);

    final tray = TalosSettings.fromJson({'minimizeToTray': true});
    expect(tray.minimizeToTray, isTrue);
    expect(
      TalosSettings.fromJson({'minimizeToTray': 'yes'}).minimizeToTray,
      isFalse,
    );

    final english = parsed.copyWith(localeOverride: 'en');
    expect(english.locale, const Locale('en'));
    expect(TalosSettings.fromJson(english.toJson()).locale, const Locale('en'));
  });

  test('saved link restore keeps id tag and date for undo', () async {
    final store = await SavedLinkStore.load();
    await store.add('https://example.com/video');
    final link = store.entries.single;
    final tagged = SavedLink(
      id: link.id,
      text: link.text,
      dateMs: link.dateMs,
      tag: 'later',
    );
    await store.update(link.id, link.text, tag: 'later');
    await store.remove(link.id);
    expect(store.entries, isEmpty);
    await store.restore(tagged);
    final back = store.entries.single;
    expect(back.id, tagged.id);
    expect(back.tag, 'later');
    expect(back.dateMs, tagged.dateMs);
  });

  test('a malformed history row does not discard the valid ones', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}history.json');
    await file.writeAsString(
      jsonEncode([
        entry('a', dateMs: 100).toJson(),
        {'title': 'no id here'},
        entry('b', dateMs: 200).toJson(),
      ]),
    );
    final store = await HistoryStore.load();
    expect(store.entries.map((e) => e.id).toList(), ['b', 'a']);
  });

  test('progress parser tolerates malformed numbers', () {
    expect(
      () => parseYtdlpLine(
        '[download]  10.0% of 1.2.3MiB at 1.2.3MiB/s ETA 00:12',
      ),
      returnsNormally,
    );
  });

  test('clear flags reset nullable settings fields', () async {
    final store = await SettingsStore.load();
    await store.mutate(
      (s) => s.copyWith(
        videoFolder: 'v',
        audioFolder: 'a',
        customCommandDirectory: 'c',
        clipStartSeconds: 5,
        clipEndSeconds: 10,
      ),
    );
    expect(store.value.videoFolder, 'v');
    expect(store.value.clipEndSeconds, 10);
    await store.mutate(
      (s) => s.copyWith(
        clearVideoFolder: true,
        clearAudioFolder: true,
        clearCustomCommandDirectory: true,
        clearClipRange: true,
      ),
    );
    expect(store.value.videoFolder, isNull);
    expect(store.value.audioFolder, isNull);
    expect(store.value.customCommandDirectory, isNull);
    expect(store.value.clipStartSeconds, isNull);
    expect(store.value.clipEndSeconds, isNull);
  });

  test('embedSubtitles switch controls --embed-subs', () {
    DownloadRequest request({required bool embedSubtitles}) => DownloadRequest(
      url: 'https://example.invalid/a',
      videoMode: true,
      outputDir: 'out',
      downloadSubtitles: true,
      embedSubtitles: embedSubtitles,
    );
    final withEmbed = CommandBuilder.downloadArgs(
      request(embedSubtitles: true),
      ffmpegAvailable: true,
    );
    final withoutEmbed = CommandBuilder.downloadArgs(
      request(embedSubtitles: false),
      ffmpegAvailable: true,
    );
    expect(withEmbed, contains('--embed-subs'));
    expect(withoutEmbed, isNot(contains('--embed-subs')));
    // Without ffmpeg, never embed regardless of the switch.
    final noFfmpeg = CommandBuilder.downloadArgs(
      request(embedSubtitles: true),
      ffmpegAvailable: false,
    );
    expect(noFfmpeg, isNot(contains('--embed-subs')));
  });

  test('settings normalization rejects stale dropdown values', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}settings.json');
    await file.writeAsString(
      jsonEncode({
        'themeMode': 'old-removed-theme',
        'defaultMaxHeight': 9999,
        'defaultAudioFormat': 'wav',
        'concurrentFragments': 7,
        'remuxContainer': 'avi',
        // Retired keys from older settings files are ignored, not fatal.
        'engineChannel': 'experimental',
        'autoUpdateEngine': true,
      }),
    );
    final store = await SettingsStore.load();
    expect(store.value.themeMode, 'system');
    expect(store.value.defaultMaxHeight, 720);
    expect(store.value.defaultAudioFormat, 'mp3');
    expect(store.value.concurrentFragments, 4);
    expect(store.value.remuxContainer, '');
  });

  test('clip sections are well formed and ffmpeg-gated', () {
    DownloadRequest clip({int? start, int? end}) => DownloadRequest(
      url: 'https://example.invalid/a',
      videoMode: true,
      outputDir: 'out',
      clipStartSeconds: start,
      clipEndSeconds: end,
    );
    final startOnly = CommandBuilder.downloadArgs(
      clip(start: 10),
      ffmpegAvailable: true,
    );
    expect(startOnly, contains('--download-sections'));
    expect(startOnly[startOnly.indexOf('--download-sections') + 1], '*10-inf');
    final endOnly = CommandBuilder.downloadArgs(
      clip(end: 30),
      ffmpegAvailable: true,
    );
    expect(endOnly[endOnly.indexOf('--download-sections') + 1], '*0-30');
    final both = CommandBuilder.downloadArgs(
      clip(start: 10, end: 30),
      ffmpegAvailable: true,
    );
    expect(both[both.indexOf('--download-sections') + 1], '*10-30');
    // Without ffmpeg the section flag is omitted instead of failing at runtime.
    final noFfmpeg = CommandBuilder.downloadArgs(
      clip(start: 10),
      ffmpegAvailable: false,
    );
    expect(noFfmpeg, isNot(contains('--download-sections')));
  });

  test('permission bridge is inert off Android', () async {
    // Tests run on the host platform, where no storage bridge is registered.
    if (Platform.isAndroid) return;
    expect(await TalosStorageBridge.permissionStatus(), isEmpty);
    expect(await TalosStorageBridge.openAppSettings(), isFalse);
  });

  test('folder rules match exact and subdomains', () {
    const rules = 'youtube.com=/videos/yt\n.example.com=/shared\n\ninvalid';
    expect(
      folderForUrl(rules, 'https://www.youtube.com/watch?v=1'),
      '/videos/yt',
    );
    expect(folderForUrl(rules, 'https://youtube.com/watch?v=1'), '/videos/yt');
    expect(folderForUrl(rules, 'https://sub.example.com/a'), '/shared');
    expect(folderForUrl(rules, 'https://other.com/a'), isNull);
    expect(folderForUrl('', 'https://youtube.com/a'), isNull);
  });

  test('temporary file cleanup removes only stale partial files', () async {
    final dir = await Directory.systemTemp.createTemp('talos_cleanup_test');
    try {
      final old = File('${dir.path}${Platform.pathSeparator}old.part');
      await old.writeAsString('x');
      await old.setLastModified(
        DateTime.now().subtract(const Duration(hours: 2)),
      );
      final recent = File('${dir.path}${Platform.pathSeparator}recent.tmp');
      await recent.writeAsString('x');
      final keep = File('${dir.path}${Platform.pathSeparator}keep.mp4');
      await keep.writeAsString('x');
      await keep.setLastModified(
        DateTime.now().subtract(const Duration(hours: 2)),
      );

      final removed = await cleanTemporaryFiles(dir);
      expect(removed, 1);
      expect(await old.exists(), isFalse);
      expect(await recent.exists(), isTrue);
      expect(await keep.exists(), isTrue);
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test('playlist filter applies duration and title constraints', () {
    final entries = [
      PlaylistEntry(
        index: 1,
        id: 'a',
        title: 'Short Intro',
        duration: const Duration(seconds: 30),
      ),
      PlaylistEntry(
        index: 2,
        id: 'b',
        title: 'Long Talk',
        duration: const Duration(minutes: 12),
      ),
      PlaylistEntry(index: 3, id: 'c', title: 'Untitled', duration: null),
    ];
    final byDuration = filterPlaylistEntries(
      entries,
      minSeconds: 60,
      maxSeconds: 600,
    );
    expect(byDuration.map((e) => e.index), isEmpty);
    final byTitle = filterPlaylistEntries(entries, query: 'talk');
    expect(byTitle.map((e) => e.index), [2]);
    final combined = filterPlaylistEntries(
      entries,
      minSeconds: 10,
      maxSeconds: 900,
      query: 'short',
    );
    expect(combined.map((e) => e.index), [1]);
    expect(filterPlaylistEntries(entries), hasLength(3));
  });

  test('saved link tags persist through update', () async {
    final store = await SavedLinkStore.load();
    await store.clear();
    await store.add('https://example.invalid/tagged');
    final id = store.entries.single.id;
    await store.update(id, 'https://example.invalid/tagged', tag: 'music');
    final reloaded = (await SavedLinkStore.load()).entries.single;
    expect(reloaded.tag, 'music');
    expect(reloaded.withTag('video').toJson()['tag'], 'video');
    await store.clear();
  });

  test('saved links addMany dedupes and reports the real count', () async {
    final store = await SavedLinkStore.load();
    await store.clear();
    final added = await store.addMany([
      'https://example.invalid/a',
      'https://example.invalid/a',
      'https://example.invalid/b\n',
      '   ',
    ]);
    expect(added, 2);
    expect(store.entries, hasLength(2));
    expect((await SavedLinkStore.load()).entries, hasLength(2));
    await store.clear();
  });

  test('saved links can be edited without changing id or date', () async {
    final store = await SavedLinkStore.load();
    await store.clear();
    await store.add('https://example.invalid/old');
    final original = store.entries.single;
    await store.update(original.id, 'https://example.invalid/new extra text');
    final updated = (await SavedLinkStore.load()).entries.single;
    expect(updated.id, original.id);
    expect(updated.dateMs, original.dateMs);
    expect(updated.text, 'https://example.invalid/new extra text');
    await store.clear();
  });

  test('saved links dedupe, persist and skip malformed rows', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File(
      '${support.path}${Platform.pathSeparator}saved_links.json',
    );
    await file.writeAsString(
      jsonEncode([
        {'id': 'x', 'text': 'https://example.invalid/old', 'dateMs': 1},
        {'text': 'no id'},
      ]),
    );
    final store = await SavedLinkStore.load();
    expect(store.entries, hasLength(1));
    await store.add('https://example.invalid/new');
    await store.add('https://example.invalid/new');
    expect(store.entries, hasLength(2));
    final reloaded = await SavedLinkStore.load();
    expect(reloaded.entries, hasLength(2));
    await store.remove(reloaded.entries.first.id);
    expect(store.entries, hasLength(1));
  });

  test('presets persist, replace by name and skip malformed rows', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}presets.json');
    await file.writeAsString(
      jsonEncode([
        {'id': 'x'},
        {'name': 'no id', 'videoMode': true},
      ]),
    );
    final store = await PresetStore.load();
    expect(store.entries, isEmpty);
    const preset = DownloadPreset(
      id: 'a',
      name: 'Audio',
      videoMode: false,
      maxHeight: 0,
      audioFormat: 'mp3',
      audioBitrate: '320',
      embedSubtitles: false,
      embedMetadata: true,
    );
    await store.add(preset);
    await store.add(
      DownloadPreset(
        id: 'b',
        name: 'audio',
        videoMode: false,
        maxHeight: 0,
        audioFormat: 'flac',
        audioBitrate: '192',
        embedSubtitles: false,
        embedMetadata: false,
      ),
    );
    expect(store.entries, hasLength(1));
    final reloaded = await PresetStore.load();
    expect(reloaded.entries, hasLength(1));
    expect(reloaded.entries.first.name, 'audio');
    await store.clear();
    expect(store.entries, isEmpty);
  });

  test('insights audio share is zero when total size is zero', () {
    final stats = buildInsights([
      entry('v1', dateMs: 1, sizeBytes: null),
      entry('v2', dateMs: 2, sizeBytes: 0),
    ]);
    expect(stats.totalBytes, 0);
    expect(stats.videoShare, 0);
    expect(stats.audioShare, 0);
  });

  test('insights aggregates counts, sizes and activity', () {
    final now = DateTime(2026, 11, 22, 12);
    final entries = [
      entry(
        'a',
        dateMs: now.millisecondsSinceEpoch,
        sizeBytes: 100,
        favorite: true,
      ),
      entry(
        'b',
        dateMs: now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
        sizeBytes: 300,
        kind: HistoryKind.audio,
      ),
      entry(
        'c',
        dateMs: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
        sizeBytes: 600,
      ),
      entry('d', dateMs: 0, sizeBytes: null),
    ];
    final stats = buildInsights(entries, now: now);
    expect(stats.totalCount, 4);
    expect(stats.videoCount, 3);
    expect(stats.audioCount, 1);
    expect(stats.favoriteCount, 1);
    expect(stats.totalBytes, 1000);
    expect(stats.todayCount, 1);
    expect(stats.weekCount, 2);
    expect(stats.monthCount, 3);
    expect(stats.last7Days.reduce((a, b) => a + b), 2);
    expect(stats.largest.first.id, 'c');
    expect(stats.oldestDayMs, entries[2].dateMs);
  });

  testWidgets('queue starts the first visible task after one finishes', (
    tester,
  ) async {
    final engine = FakeEngine();
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: engine);
      for (final name in ['A', 'B', 'C']) {
        await manager.enqueue(
          DownloadRequest(
            url: 'https://example.invalid/${name.toLowerCase()}',
            videoMode: true,
            outputDir: 'out',
          ),
          title: name,
          kind: HistoryKind.video,
        );
        if (name == 'A') {
          for (var i = 0; i < 100 && engine.lastSession == null; i++) {
            await Future.delayed(const Duration(milliseconds: 10));
          }
        }
      }
      // A is running and B, C are queued. Finish A so the pump picks next.
      engine.lastSession!.complete('/tmp/a.mp4');
      for (var i = 0; i < 200; i++) {
        final running = manager.tasks
            .where((t) => t.status == TaskStatus.running)
            .toList();
        if (running.length == 1 && running.first.title == 'B') break;
        await Future.delayed(const Duration(milliseconds: 10));
      }
    });
    final running = manager.tasks
        .where((t) => t.status == TaskStatus.running)
        .toList();
    expect(running, hasLength(1));
    expect(running.first.title, 'B');
  });

  test(
    'a broken event stream fails the task without wedging the queue',
    () async {
      final engine = BrokenStreamEngine();
      final manager = await DownloadManager.create(engine: engine);
      await manager.settings.mutate((s) => s.copyWith(autoRetryAttempts: 0));
      for (final title in ['Broken 1', 'Broken 2']) {
        await manager.enqueue(
          DownloadRequest(
            url: 'https://example.invalid/$title',
            videoMode: true,
            outputDir: 'out',
          ),
          title: title,
          kind: HistoryKind.video,
        );
      }
      // Both tasks must reach a terminal state: if the pump stayed locked after
      // the first failure, the second would remain queued forever.
      for (var i = 0; i < 300; i++) {
        if (manager.tasks.length == 2 &&
            manager.tasks.every((t) => t.status == TaskStatus.failed)) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(manager.tasks, hasLength(2));
      expect(
        manager.tasks.map((t) => t.status),
        everyElement(TaskStatus.failed),
      );
      expect(manager.tasks.first.error, contains('event stream'));
    },
  );

  test('download args place an end-of-options marker before the URL', () {
    final request = DownloadRequest(
      url: '-dangerous-option',
      videoMode: true,
      outputDir: '/downloads',
    );
    final args = CommandBuilder.downloadArgs(request, ffmpegAvailable: false);
    expect(args[args.length - 2], '--');
    expect(args.last, '-dangerous-option');
    expect(CommandBuilder.probeArgs('-evil', proxy: ''), contains('--'));
  });

  test('custom headers are passed one per line', () {
    final request = DownloadRequest(
      url: 'https://example.invalid/watch?v=h',
      videoMode: true,
      outputDir: '/downloads',
      customHeaders: 'Referer: https://example.invalid/\r\nX-Test: 1\n\n',
    );
    final args = CommandBuilder.downloadArgs(request, ffmpegAvailable: false);
    expect(
      args,
      containsAllInOrder([
        '--add-headers',
        'Referer: https://example.invalid/',
        '--add-headers',
        'X-Test: 1',
      ]),
    );
    expect(args.where((a) => a == '--add-headers'), hasLength(2));
  });

  test('tokenizeArgs keeps Windows path backslashes literal', () {
    expect(
      CommandBuilder.tokenizeArgs(r'--cookies C:\Users\me\cookies.txt {url}'),
      ['--cookies', r'C:\Users\me\cookies.txt', '{url}'],
    );
    expect(CommandBuilder.tokenizeArgs(r'a\ b'), ['a b']);
  });

  test('backup export and restore round trip all local data', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate((s) => s.copyWith(accent: 'aegean'));
    await manager.savedLinks.add('https://example.invalid/saved');
    await manager.presets.add(
      const DownloadPreset(
        id: 'p1',
        name: 'Preset',
        videoMode: true,
        maxHeight: 720,
        audioFormat: 'mp3',
        audioBitrate: '192',
        embedSubtitles: false,
        embedMetadata: true,
      ),
    );
    await manager.history.add(
      HistoryEntry(
        id: 'h1',
        title: 'Backup item',
        url: 'https://example.invalid/watch?v=1',
        filePath: '/tmp/item.mp4',
        kind: HistoryKind.video,
        dateMs: 1234,
        sizeBytes: 99,
      ),
    );
    // Establish an explicit empty command file so load() does not seed defaults.
    await CommandTemplateStore.replaceAll([]);
    final commandStore = await CommandTemplateStore.load();
    await commandStore.add(
      CommandTemplate(id: 'c1', name: 'Cmd', args: '{url}'),
    );

    final json = await TalosBackup.exportJson(manager);
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    expect(decoded['format'], TalosBackup.format);
    expect((decoded['history'] as List).length, 1);
    expect((decoded['savedLinks'] as List).length, 1);
    expect(decoded['queue'], isA<List>());

    await manager.settings.mutate((s) => s.copyWith(accent: 'marble'));
    await manager.history.clear();
    await manager.savedLinks.clear();
    await manager.presets.clear();
    await CommandTemplateStore.replaceAll([]);

    await TalosBackup.restoreJson(manager, json);
    expect(manager.settings.value.accent, 'aegean');
    expect(manager.history.entries, hasLength(1));
    expect(manager.history.entries.first.title, 'Backup item');
    expect(manager.savedLinks.entries, hasLength(1));
    expect(manager.presets.entries, hasLength(1));
    final commands = await CommandTemplateStore.load();
    expect(commands.templates, hasLength(1));
    expect(commands.templates.first.name, 'Cmd');
  });

  test('queue import joins the running manager', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    // Paused so the imported task stays queued instead of starting.
    await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
    final item = QueuedDownload(
      id: 'imp1',
      title: 'Imported',
      url: 'https://example.invalid/imp',
      kind: HistoryKind.video,
      request: DownloadRequest(
        url: 'https://example.invalid/imp',
        videoMode: true,
        outputDir: 'out',
      ),
    );
    expect(await manager.importQueue([item]), 1);
    expect(manager.tasks, hasLength(1));
    expect(manager.tasks.single.title, 'Imported');
    // The same id is not added twice.
    expect(await manager.importQueue([item]), 0);
    expect(manager.tasks, hasLength(1));
  });

  test('auto retry re-runs a transient failure once', () async {
    final engine = FlakyEngine([
      SessionOutcome(error: 'network error'),
      SessionOutcome(outputPath: '/tmp/retry.mp4'),
    ]);
    final manager = await DownloadManager.create(engine: engine);
    await manager.settings.mutate(
      (s) => s.copyWith(autoRetryAttempts: 1, privateMode: false),
    );
    DownloadManager.retryDelayBase = const Duration(milliseconds: 10);
    // Restore even when an expectation below fails, or every later test in
    // this file would run with a 10 ms retry base.
    addTearDown(
      () => DownloadManager.retryDelayBase = const Duration(seconds: 2),
    );
    await manager.enqueue(
      DownloadRequest(
        url: 'https://example.invalid/watch?v=retry',
        videoMode: true,
        outputDir: 'out',
      ),
      title: 'Retry',
      kind: HistoryKind.video,
    );
    for (var i = 0; i < 200 && engine.sessions.length < 2; i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(engine.sessions, hasLength(2));
    for (var i = 0; i < 200 && manager.history.entries.isEmpty; i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(manager.history.entries, hasLength(1));
    // The history row is written just before the task is removed. Wait for
    // both states so a slow filesystem cannot make this test flaky.
    for (var i = 0; i < 200 && manager.tasks.isNotEmpty; i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(manager.tasks, isEmpty);
  });

  test('retry copy preserves every request field', () {
    final original = DownloadRequest(
      url: 'https://example.invalid/watch?v=copy',
      videoMode: false,
      outputDir: 'old',
      maxHeight: 480,
      audioFormat: 'flac',
      proxy: 'http://proxy:8080',
      playlistItems: '1,3',
      playlistOrder: 'reverse',
      sponsorBlockCategories: 'sponsor',
      downloadSubtitles: false,
      keepSubtitles: true,
      customHeaders: 'Referer: https://example.invalid/',
      formatSelector: 'bestaudio',
      outputFilename: 'Song.flac',
      scheduledAtMs: 999,
    );
    final copy = original.copyWith(outputDir: 'new');
    expect(copy.outputDir, 'new');
    expect(copy.maxHeight, 480);
    expect(copy.audioFormat, 'flac');
    expect(copy.proxy, 'http://proxy:8080');
    expect(copy.playlistItems, '1,3');
    expect(copy.playlistOrder, 'reverse');
    expect(copy.sponsorBlockCategories, 'sponsor');
    expect(copy.downloadSubtitles, isFalse);
    expect(copy.keepSubtitles, isTrue);
    expect(copy.customHeaders, 'Referer: https://example.invalid/');
    expect(copy.formatSelector, 'bestaudio');
    expect(copy.outputFilename, 'Song.flac');
    expect(copy.scheduledAtMs, 999);
  });

  test('download request survives a JSON round trip', () {
    final original = DownloadRequest(
      url: 'https://example.invalid/watch?v=q',
      videoMode: false,
      outputDir: '/downloads',
      audioFormat: 'flac',
      audioBitrate: '320',
      proxy: 'http://proxy:8080',
      rateLimit: '5M',
      subtitleLanguage: 'id',
      formatSelector: 'bestaudio',
      downloadSubtitles: false,
      keepSubtitles: true,
      clipStartSeconds: 10,
      clipEndSeconds: 30,
      outputFilename: 'Song(1).flac',
      scheduledAtMs: 123456,
      playlistItems: '2,4',
      playlistOrder: 'shuffle',
      maxHeight: 1080,
      sponsorBlockCategories: 'intro',
      remuxContainer: 'mkv',
      maxFilesize: '500M',
      userAgent: 'TalosTest/1.0',
      downloadArchive: 'archive.txt',
      concurrentFragments: 8,
      useAria2: true,
    );
    final restored = DownloadRequest.fromJson(original.toJson());
    expect(restored.url, original.url);
    expect(restored.outputDir, original.outputDir);
    expect(restored.audioFormat, 'flac');
    expect(restored.proxy, 'http://proxy:8080');
    expect(restored.formatSelector, 'bestaudio');
    expect(restored.clipStartSeconds, 10);
    expect(restored.clipEndSeconds, 30);
    expect(restored.outputFilename, 'Song(1).flac');
    expect(restored.keepSubtitles, isTrue);
    expect(restored.scheduledAtMs, 123456);
    expect(restored.playlistItems, '2,4');
    expect(restored.playlistOrder, 'shuffle');
    expect(restored.maxHeight, 1080);
    expect(restored.sponsorBlockCategories, 'intro');
    expect(restored.remuxContainer, 'mkv');
    expect(restored.maxFilesize, '500M');
    expect(restored.userAgent, 'TalosTest/1.0');
    expect(restored.downloadArchive, 'archive.txt');
    expect(restored.concurrentFragments, 8);
    expect(restored.useAria2, isTrue);
  });

  test('queue store reads legacy plain list format', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}queue.json');
    await file.writeAsString(
      jsonEncode([
        {
          'id': 'legacy',
          'title': 'Legacy',
          'url': 'https://example.invalid/legacy',
          'kind': 'video',
          'request': {
            'url': 'https://example.invalid/legacy',
            'videoMode': true,
            'outputDir': 'out',
          },
          'attempts': 0,
        },
      ]),
    );
    final loaded = await QueueStore.load();
    expect(loaded, hasLength(1));
    expect(loaded.first.id, 'legacy');
    await QueueStore.save([]);
  });

  test('queue store restores pending downloads on startup', () async {
    await QueueStore.save([
      QueuedDownload(
        id: 'restored',
        title: 'Restored item',
        url: 'https://example.invalid/watch?v=restored',
        kind: HistoryKind.audio,
        request: DownloadRequest(
          url: 'https://example.invalid/watch?v=restored',
          videoMode: false,
          outputDir: 'out',
          audioFormat: 'opus',
        ),
        attempts: 1,
      ),
    ]);
    final loaded = await QueueStore.load();
    expect(loaded, hasLength(1));
    expect(loaded.first.title, 'Restored item');
    expect(loaded.first.attempts, 1);

    final manager = await DownloadManager.create(
      engine: FakeEngine(),
      restoreQueue: true,
    );
    expect(manager.tasks, hasLength(1));
    expect(manager.tasks.first.title, 'Restored item');
    expect(manager.tasks.first.request.audioFormat, 'opus');
    // A restored task must actually start, not only sit in the list.
    for (
      var i = 0;
      i < 100 && manager.tasks.first.status != TaskStatus.running;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(manager.tasks.first.status, TaskStatus.running);
    expect(manager.tasks.first.attempts, 1);
    await manager.resetAll();
    await QueueStore.save([]);
  });

  test('imported queue items are persisted', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
    await manager.importQueue([
      QueuedDownload(
        id: 'persisted',
        title: 'Persisted item',
        url: 'https://example.invalid/persisted',
        kind: HistoryKind.audio,
        request: DownloadRequest(
          url: 'https://example.invalid/persisted',
          videoMode: false,
          outputDir: 'out',
        ),
      ),
    ]);
    final persisted = await QueueStore.load();
    expect(persisted.map((item) => item.id), contains('persisted'));
    expect(manager.exportQueue().map((item) => item.id), contains('persisted'));
    await manager.resetAll();
    await QueueStore.save([]);
  });

  test('a queue file from a newer version is quarantined, not lost', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}queue.json');
    await file.writeAsString('{"version":3,"items":[]}');
    expect(await QueueStore.load(), isEmpty);
    expect(await file.exists(), isFalse);
    final newer = File('${file.path}.newer');
    expect(await newer.exists(), isTrue);
    await newer.delete();
  });

  test('a leftover .part file does not rename a resumed download', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    final dir = Directory.systemTemp.createTempSync('talos_part_test');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    // What a killed download leaves behind: it belongs to the download we
    // are resuming, so it must not count as a name collision.
    await File('${dir.path}${Platform.pathSeparator}Clip.f137.mp4.part')
        .writeAsString('x');
    await manager.enqueue(
      DownloadRequest(
        url: 'https://example.invalid/clip',
        videoMode: true,
        outputDir: dir.path,
        // The unique template is only resolved for single-item downloads.
        includePlaylist: false,
      ),
      title: 'Clip',
      kind: HistoryKind.video,
    );
    for (var i = 0; i < 200 && engine.lastRequest == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(engine.lastRequest?.outputFilename, startsWith('Clip.'));
    await manager.resetAll();
  });

  test('queue import can replace pending items', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
    DownloadRequest request(String id) => DownloadRequest(
      url: 'https://example.invalid/$id',
      videoMode: true,
      outputDir: 'out',
    );
    QueuedDownload item(String id) => QueuedDownload(
      id: id,
      title: id,
      url: request(id).url,
      kind: HistoryKind.video,
      request: request(id),
    );
    await manager.importQueue([item('old1'), item('old2')]);
    expect(manager.tasks, hasLength(2));
    await manager.importQueue([item('new1')], replace: true);
    expect(manager.tasks.map((task) => task.id), ['new1']);
    await manager.resetAll();
    await QueueStore.save([]);
  });

  test('queue store reads items without a version field', () async {
    final support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final file = File('${support.path}${Platform.pathSeparator}queue.json');
    final request = DownloadRequest(
      url: 'https://example.invalid/q',
      videoMode: true,
      outputDir: 'out',
    );
    await file.writeAsString(
      jsonEncode({
        'items': [
          QueuedDownload(
            id: 'no-version',
            title: 'T',
            url: request.url,
            kind: HistoryKind.video,
            request: request,
          ).toJson(),
        ],
      }),
    );
    final loaded = await QueueStore.load();
    expect(loaded.single.id, 'no-version');
    await file.delete();
  });

  test('CSV keeps a quote inside an unquoted cell', () {
    const csv =
        'title,url,kind,filePath,sizeBytes,dateMs,favorite\n'
        'He said "hi",https://example.invalid/a,video,/a,1,2,0\n';
    final rows = historyFromCsv(csv);
    expect(rows.single.title, 'He said "hi"');
    expect(rows.single.url, 'https://example.invalid/a');
  });

  test('duplicate finder keeps audio and video with the same title', () {
    final entries = [
      HistoryEntry(
        id: 'v',
        title: 'Same',
        url: '',
        filePath: '/v',
        kind: HistoryKind.video,
        dateMs: 2,
      ),
      HistoryEntry(
        id: 'a',
        title: 'Same',
        url: '',
        filePath: '/a',
        kind: HistoryKind.audio,
        dateMs: 1,
      ),
    ];
    expect(duplicateHistoryEntries(entries), isEmpty);
  });

  test('resume positions persist, update and clear', () async {
    ResumeStore.resetCache();
    await ResumeStore.save('a', const Duration(seconds: 42));
    await ResumeStore.save('a', const Duration(seconds: 50));
    expect(await ResumeStore.positionFor('a'), const Duration(seconds: 50));
    // Read back from disk, not the in-memory cache.
    ResumeStore.resetCache();
    expect(await ResumeStore.positionFor('a'), const Duration(seconds: 50));
    await ResumeStore.clear('a');
    expect(await ResumeStore.positionFor('a'), Duration.zero);
    ResumeStore.resetCache();
  });

  test('clearing one clip bound keeps the other', () {
    var settings = TalosSettings(clipStartSeconds: 10, clipEndSeconds: 30);
    settings = settings.copyWith(clipEndSeconds: null, clearClipEnd: true);
    expect(settings.clipStartSeconds, 10);
    expect(settings.clipEndSeconds, isNull);
    settings = settings.copyWith(clipStartSeconds: null, clearClipStart: true);
    expect(settings.clipStartSeconds, isNull);
    expect(settings.clipEndSeconds, isNull);
  });

  test('desktop engine selects standalone release assets', () {
    final original = debugDefaultTargetPlatformOverride;
    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(DesktopEngine.engineAsset(), 'yt-dlp_linux');
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(DesktopEngine.engineAsset(), 'yt-dlp.exe');
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(DesktopEngine.engineAsset(), 'yt-dlp_macos');
    } finally {
      debugDefaultTargetPlatformOverride = original;
    }
  });

  test('scheduled start holds the queue until the chosen time', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    DownloadManager.quietRetryDelay = const Duration(milliseconds: 10);
    DownloadManager.nowOverride = () => DateTime(2026, 1, 1, 10);
    final future = DateTime(2026, 1, 1, 12).millisecondsSinceEpoch;
    try {
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=later',
          videoMode: true,
          outputDir: 'out',
          scheduledAtMs: future,
        ),
        title: 'Scheduled item',
        kind: HistoryKind.video,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(engine.lastSession, isNull);
      expect(manager.tasks.single.stage, 'scheduled');

      DownloadManager.nowOverride = () => DateTime(2026, 1, 1, 13);
      manager.kickQueue();
      for (var i = 0; i < 200 && engine.lastSession == null; i++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNotNull);
    } finally {
      DownloadManager.nowOverride = null;
      DownloadManager.quietRetryDelay = const Duration(minutes: 1);
      await manager.resetAll();
    }
  });

  test('low free space holds the queue until storage recovers', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    await manager.settings.mutate((s) => s.copyWith(minFreeSpaceMb: 1000));
    DownloadManager.storageRetryDelay = const Duration(milliseconds: 10);
    DownloadManager.freeSpaceOverride = () async => 100;
    try {
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=space',
          videoMode: true,
          outputDir: 'out',
        ),
        title: 'Storage item',
        kind: HistoryKind.video,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(engine.lastSession, isNull);
      expect(manager.tasks.single.stage, 'lowStorage');

      DownloadManager.freeSpaceOverride = () async => 2000;
      manager.kickQueue();
      for (var i = 0; i < 200 && engine.lastSession == null; i++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNotNull);
    } finally {
      DownloadManager.freeSpaceOverride = null;
      DownloadManager.storageRetryDelay = const Duration(minutes: 1);
      await manager.resetAll();
    }
  });

  test(
    'charging only holds the queue until the device is plugged in',
    () async {
      final engine = FakeEngine();
      final manager = await DownloadManager.create(engine: engine);
      await manager.settings.mutate((s) => s.copyWith(chargingOnly: true));
      DownloadManager.chargingRetryDelay = const Duration(milliseconds: 10);
      DownloadManager.chargingProbeOverride = () async => false;
      try {
        await manager.enqueue(
          DownloadRequest(
            url: 'https://example.invalid/watch?v=charge',
            videoMode: true,
            outputDir: 'out',
          ),
          title: 'Charging item',
          kind: HistoryKind.video,
        );
        await Future.delayed(const Duration(milliseconds: 50));
        expect(engine.lastSession, isNull);
        expect(manager.tasks.single.stage, 'waitingCharging');

        DownloadManager.chargingProbeOverride = () async => true;
        manager.kickQueue();
        for (var i = 0; i < 200 && engine.lastSession == null; i++) {
          await Future.delayed(const Duration(milliseconds: 10));
        }
        expect(engine.lastSession, isNotNull);
      } finally {
        DownloadManager.chargingProbeOverride = null;
        DownloadManager.chargingRetryDelay = const Duration(minutes: 1);
        await manager.resetAll();
      }
    },
  );

  test(
    'low battery holds the queue until charging or a higher level',
    () async {
      final engine = FakeEngine();
      final manager = await DownloadManager.create(engine: engine);
      await manager.settings.mutate(
        (s) => s.copyWith(batterySaverEnabled: true, batteryThreshold: 20),
      );
      DownloadManager.batteryRetryDelay = const Duration(milliseconds: 10);
      DownloadManager.batteryProbeOverride = (_) async => true;
      try {
        await manager.enqueue(
          DownloadRequest(
            url: 'https://example.invalid/watch?v=battery',
            videoMode: true,
            outputDir: 'out',
          ),
          title: 'Battery item',
          kind: HistoryKind.video,
        );
        await Future.delayed(const Duration(milliseconds: 50));
        expect(engine.lastSession, isNull);
        expect(manager.tasks.single.stage, 'batteryLow');

        DownloadManager.batteryProbeOverride = (_) async => false;
        manager.kickQueue();
        for (var i = 0; i < 200 && engine.lastSession == null; i++) {
          await Future.delayed(const Duration(milliseconds: 10));
        }
        expect(engine.lastSession, isNotNull);
      } finally {
        DownloadManager.batteryProbeOverride = null;
        DownloadManager.batteryRetryDelay = const Duration(minutes: 1);
        await manager.resetAll();
      }
    },
  );

  test('quiet hours supports normal and overnight windows', () {
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 23), 22, 6), isTrue);
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 3), 22, 6), isTrue);
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 12), 22, 6), isFalse);
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 12), 9, 17), isTrue);
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 18), 9, 17), isFalse);
    expect(isWithinQuietHours(DateTime(2026, 1, 1, 9), 9, 9), isTrue);
  });

  test('quiet hours holds the queue until the window opens', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    await manager.settings.mutate(
      (s) => s.copyWith(
        quietHoursEnabled: true,
        quietStartHour: 22,
        quietEndHour: 6,
      ),
    );
    DownloadManager.quietRetryDelay = const Duration(milliseconds: 10);
    DownloadManager.nowOverride = () => DateTime(2026, 1, 1, 12);
    try {
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=quiet',
          videoMode: true,
          outputDir: 'out',
        ),
        title: 'Quiet item',
        kind: HistoryKind.video,
      );
      // Poll instead of one fixed delay: under full-suite load the pump
      // may need longer than 50ms to reach the gate and stamp the stage.
      for (
        var i = 0;
        i < 200 && manager.tasks.single.stage != 'quietHours';
        i++
      ) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNull);
      expect(manager.tasks.single.stage, 'quietHours');

      DownloadManager.nowOverride = () => DateTime(2026, 1, 1, 23);
      manager.kickQueue();
      for (var i = 0; i < 200 && engine.lastSession == null; i++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNotNull);
    } finally {
      DownloadManager.nowOverride = null;
      DownloadManager.quietRetryDelay = const Duration(minutes: 1);
      await manager.resetAll();
    }
  });

  test('pause holds the queue and resume starts it again', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    await manager.setQueuePaused(true);
    await manager.enqueue(
      DownloadRequest(
        url: 'https://example.invalid/watch?v=pause',
        videoMode: true,
        outputDir: 'out',
      ),
      title: 'Paused item',
      kind: HistoryKind.video,
    );
    await Future.delayed(const Duration(milliseconds: 50));
    expect(engine.lastSession, isNull);
    expect(manager.tasks.single.stage, 'queuePaused');

    await manager.setQueuePaused(false);
    for (var i = 0; i < 200 && engine.lastSession == null; i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(engine.lastSession, isNotNull);
    await manager.resetAll();
  });

  test('an unavailable gate probe does not strand the queue', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    await manager.settings.mutate((s) => s.copyWith(wifiOnly: true));
    DownloadManager.wifiProbeOverride = () async => false;
    try {
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=unknown',
          videoMode: true,
          outputDir: 'out',
        ),
        title: 'Unknown gate',
        kind: HistoryKind.video,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(engine.lastSession, isNull);

      // null means the bridge is unavailable, not that WiFi is off.
      DownloadManager.wifiProbeOverride = () async => null;
      manager.kickQueue();
      for (var i = 0; i < 200 && engine.lastSession == null; i++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNotNull);
    } finally {
      DownloadManager.wifiProbeOverride = null;
      DownloadManager.wifiRetryDelay = const Duration(seconds: 30);
      await manager.resetAll();
    }
  });

  test('wifi only pauses the queue until WiFi returns', () async {
    final engine = FakeEngine();
    final manager = await DownloadManager.create(engine: engine);
    await manager.settings.mutate((s) => s.copyWith(wifiOnly: true));
    DownloadManager.wifiRetryDelay = const Duration(milliseconds: 10);
    DownloadManager.wifiProbeOverride = () async => false;
    try {
      await manager.enqueue(
        DownloadRequest(
          url: 'https://example.invalid/watch?v=wifi',
          videoMode: true,
          outputDir: 'out',
        ),
        title: 'WiFi item',
        kind: HistoryKind.video,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(engine.lastSession, isNull);
      expect(manager.tasks.single.stage, 'waitingForWifi');

      DownloadManager.wifiProbeOverride = () async => true;
      manager.kickQueue();
      for (var i = 0; i < 200 && engine.lastSession == null; i++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
      expect(engine.lastSession, isNotNull);
    } finally {
      DownloadManager.wifiProbeOverride = null;
      DownloadManager.wifiRetryDelay = const Duration(seconds: 30);
      await manager.resetAll();
    }
  });

  test('file actions rename, move and find subtitles', () async {
    final dir = await Directory.systemTemp.createTemp('talos_file_actions');
    try {
      final source = File('${dir.path}${Platform.pathSeparator}movie.mp4');
      await source.writeAsString('video');
      final subtitle = File('${dir.path}${Platform.pathSeparator}movie.srt');
      await subtitle.writeAsString('sub');

      final renamed = await DownloadFileActions.rename(
        source.path,
        'renamed.mp4',
      );
      expect(renamed, endsWith('renamed.mp4'));
      expect(await source.exists(), isFalse);

      final targetDir = Directory('${dir.path}${Platform.pathSeparator}moved');
      await targetDir.create();
      final moved = await DownloadFileActions.move(renamed!, targetDir.path);
      expect(moved, endsWith('renamed.mp4'));

      final movedSubtitle = await subtitle.rename(
        '${targetDir.path}${Platform.pathSeparator}renamed.srt',
      );
      final sidecars = DownloadFileActions.subtitleSidecars(moved!);
      expect(sidecars, hasLength(1));
      expect(movedSubtitle.existsSync(), isTrue);
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test('folder breakdown groups entries by parent directory', () {
    final entries = [
      HistoryEntry(
        id: 'a',
        title: 'A',
        url: 'u1',
        filePath: '/downloads/a.mp4',
        kind: HistoryKind.video,
        dateMs: 1,
        sizeBytes: 100,
      ),
      HistoryEntry(
        id: 'b',
        title: 'B',
        url: 'u2',
        filePath: '/downloads/b.mp4',
        kind: HistoryKind.video,
        dateMs: 2,
        sizeBytes: 200,
      ),
      HistoryEntry(
        id: 'c',
        title: 'C',
        url: 'u3',
        filePath: '/music/c.mp3',
        kind: HistoryKind.audio,
        dateMs: 3,
        sizeBytes: 50,
      ),
    ];
    final breakdown = folderBreakdown(entries);
    expect(breakdown, hasLength(2));
    expect(breakdown.first.folder, '/downloads');
    expect(breakdown.first.count, 2);
    expect(breakdown.first.bytes, 300);
    expect(breakdown.last.folder, '/music');
  });

  test('duplicate finder keeps the newest row per URL', () {
    final entries = [
      HistoryEntry(
        id: 'old',
        title: 'A',
        url: 'https://example.invalid/a',
        filePath: '/a',
        kind: HistoryKind.video,
        dateMs: 100,
      ),
      HistoryEntry(
        id: 'new',
        title: 'A',
        url: 'https://example.invalid/a',
        filePath: '/a2',
        kind: HistoryKind.video,
        dateMs: 200,
      ),
      HistoryEntry(
        id: 'other',
        title: 'B',
        url: 'https://example.invalid/b',
        filePath: '/b',
        kind: HistoryKind.video,
        dateMs: 150,
      ),
    ];
    final duplicates = duplicateHistoryEntries(entries);
    expect(duplicates, hasLength(1));
    expect(duplicates.first.id, 'old');
  });

  test('playlist M3U export uses selected entries', () {
    final probe = MediaProbe(
      title: 'List',
      webpageUrl: 'https://example.invalid/list',
      isPlaylist: true,
      entries: [
        PlaylistEntry(
          index: 1,
          id: 'a',
          title: 'One',
          url: 'https://example.invalid/1',
          duration: const Duration(seconds: 10),
        ),
        PlaylistEntry(
          index: 2,
          id: 'b',
          title: 'Two',
          duration: const Duration(seconds: 20),
        ),
      ],
    );
    final m3u = buildM3u(probe, [1]);
    expect(m3u, startsWith('#EXTM3U'));
    expect(m3u, contains('#EXTINF:10,One'));
    expect(m3u, contains('https://example.invalid/1'));
    expect(m3u, isNot(contains('Two')));
  });

  test('history HTML export escapes user text', () {
    final html = buildHistoryHtml([
      HistoryEntry(
        id: 'x',
        title: '<script>x</script>',
        url: 'u',
        filePath: '/tmp/a',
        kind: HistoryKind.video,
        dateMs: 1,
        sizeBytes: 1024,
      ),
    ]);
    expect(html, contains('&lt;script&gt;'));
    expect(html, isNot(contains('<script>')));
    expect(html, contains('1.0 KB'));
  });

  test('duplicate finder can keep the oldest entry', () {
    final entries = [
      HistoryEntry(
        id: 'old',
        title: 'A',
        url: 'u',
        filePath: '/old',
        kind: HistoryKind.video,
        dateMs: 100,
      ),
      HistoryEntry(
        id: 'new',
        title: 'A',
        url: 'u',
        filePath: '/new',
        kind: HistoryKind.video,
        dateMs: 200,
      ),
    ];
    final keepNew = duplicateHistoryEntries(entries);
    expect(keepNew.single.id, 'old');
    final keepOld = duplicateHistoryEntries(entries, keepNewest: false);
    expect(keepOld.single.id, 'new');
  });

  test('history CSV import tolerates a byte order mark', () {
    final rows = historyFromCsv(
      '\uFEFFtitle,url,kind,filePath,sizeBytes,dateMs,favorite\nA,u,video,/a,1,2,0',
    );
    expect(rows, hasLength(1));
    expect(rows.first.title, 'A');
  });

  test('history CSV import parses exported rows', () {
    final csv =
        'title,url,kind,filePath,sizeBytes,dateMs,favorite\n'
        '"A, quoted",https://example.invalid/a,video,/tmp/a.mp4,100,123,1\n';
    final rows = historyFromCsv(csv);
    expect(rows, hasLength(1));
    expect(rows.first.title, 'A, quoted');
    expect(rows.first.sizeBytes, 100);
    expect(rows.first.favorite, isTrue);
  });

  test('history CSV import gives duplicate titles distinct ids', () {
    const csv =
        'title,url,kind,filePath,sizeBytes,dateMs,favorite\n'
        'Same,https://example.invalid/1,video,/a,1,10,0\n'
        'Same,https://example.invalid/2,video,/b,1,20,0\n';
    final rows = historyFromCsv(csv);
    expect(rows, hasLength(2));
    expect(rows[0].id, isNot(rows[1].id));
    expect(rows[0].title, 'Same');
  });

  test('history CSV import keeps quoted newlines as data', () {
    const csv =
        'title,url,kind,filePath,sizeBytes,dateMs\n'
        '"Line\nbreak",https://example.invalid/a,video,/a,1,2\n';
    final rows = historyFromCsv(csv);
    expect(rows, hasLength(1));
    expect(rows.first.title, 'Line\nbreak');
    expect(rows.first.favorite, isFalse);
  });

  test('history CSV import keeps headerless rows and maps columns by name', () {
    final headerless = historyFromCsv(
      'A,https://example.invalid/a,video,/a,1,2,0',
    );
    expect(headerless, hasLength(1));
    expect(headerless.first.title, 'A');

    const reordered = 'url,title,dateMs\nhttps://example.invalid/b,B,99\n';
    final rows = historyFromCsv(reordered);
    expect(rows, hasLength(1));
    expect(rows.first.title, 'B');
    expect(rows.first.url, 'https://example.invalid/b');
    expect(rows.first.dateMs, 99);
  });

  test('folder breakdown groups root and unknown paths', () {
    final entries = [
      HistoryEntry(
        id: '1',
        title: 'a',
        url: '',
        kind: HistoryKind.video,
        filePath: '/file.mp4',
        dateMs: 0,
        sizeBytes: 10,
      ),
      HistoryEntry(
        id: '2',
        title: 'b',
        url: '',
        kind: HistoryKind.video,
        filePath: 'bare.mp4',
        dateMs: 0,
        sizeBytes: 20,
      ),
      HistoryEntry(
        id: '3',
        title: 'c',
        url: '',
        kind: HistoryKind.video,
        filePath: '/file2.mp4',
        dateMs: 0,
        sizeBytes: 30,
      ),
    ];
    final groups = folderBreakdown(entries);
    expect(groups, hasLength(2));
    final root = groups.firstWhere((g) => g.folder == '/');
    expect(root.count, 2);
    expect(root.bytes, 40);
  });

  test('duplicate finder keeps audio and video of the same URL', () {
    final entries = [
      HistoryEntry(
        id: 'v',
        title: 'A',
        url: 'u',
        filePath: '/v',
        kind: HistoryKind.video,
        dateMs: 2,
      ),
      HistoryEntry(
        id: 'a',
        title: 'A',
        url: 'u',
        filePath: '/a',
        kind: HistoryKind.audio,
        dateMs: 1,
      ),
    ];
    expect(duplicateHistoryEntries(entries), isEmpty);
  });

  test('history CSV export escapes special characters', () async {
    final store = await HistoryStore.load();
    await store.clear();
    await store.add(
      HistoryEntry(
        id: 'csv',
        title: 'A, "quoted" title',
        url: 'https://example.invalid/watch?v=csv',
        filePath: '/tmp/a,b.mp4',
        kind: HistoryKind.video,
        dateMs: 123,
        sizeBytes: 42,
        favorite: true,
      ),
    );
    final csv = store.exportCsv();
    expect(csv, contains('title,url,kind,filePath,sizeBytes,dateMs,favorite'));
    expect(csv, contains('"A, ""quoted"" title"'));
    expect(csv, contains('"/tmp/a,b.mp4"'));
    expect(csv.trim().split('\n'), hasLength(2));
    await store.clear();
  });

  test('history CSV export and import round trip', () async {
    final store = await HistoryStore.load();
    await store.clear();
    await store.add(
      HistoryEntry(
        id: 'round',
        title: 'A, "quoted"\nsecond line',
        url: 'https://example.invalid/round',
        filePath: '/tmp/round.mp4',
        kind: HistoryKind.audio,
        dateMs: 4242,
        sizeBytes: 77,
        favorite: true,
      ),
    );
    final rows = historyFromCsv(store.exportCsv());
    expect(rows, hasLength(1));
    expect(rows.first.title, 'A, "quoted"\nsecond line');
    expect(rows.first.url, 'https://example.invalid/round');
    expect(rows.first.kind, HistoryKind.audio);
    expect(rows.first.filePath, '/tmp/round.mp4');
    expect(rows.first.dateMs, 4242);
    expect(rows.first.sizeBytes, 77);
    expect(rows.first.favorite, isTrue);
  });

  test('history retention drops only old rows', () async {
    final store = await HistoryStore.load();
    await store.clear();
    final now = DateTime.now().millisecondsSinceEpoch;
    await store.add(
      HistoryEntry(
        id: 'old',
        title: 'Old',
        url: 'https://example.invalid/old',
        filePath: '/tmp/old',
        kind: HistoryKind.video,
        dateMs: now - const Duration(days: 40).inMilliseconds,
      ),
    );
    await store.add(
      HistoryEntry(
        id: 'new',
        title: 'New',
        url: 'https://example.invalid/new',
        filePath: '/tmp/new',
        kind: HistoryKind.video,
        dateMs: now,
      ),
    );
    await store.pruneBefore(now - const Duration(days: 30).inMilliseconds);
    expect(store.entries, hasLength(1));
    expect(store.entries.first.id, 'new');
    final reloaded = await HistoryStore.load();
    expect(reloaded.entries, hasLength(1));
    await store.clear();
  });

  test('backup rejects foreign payloads', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    expect(
      () => TalosBackup.restoreJson(manager, '{"format":"other"}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('backup rejects a non-numeric version', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    expect(
      () => TalosBackup.restoreJson(
        manager,
        '{"format":"talos-backup","version":"2"}',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('settings keep valid fields when one field has the wrong type', () {
    final settings = TalosSettings.fromJson({
      'accent': 'aegean',
      'proxy': 42,
      'wifiOnly': true,
      'textScalePercent': 'huge',
    });
    expect(settings.accent, 'aegean');
    expect(settings.proxy, '');
    expect(settings.wifiOnly, isTrue);
    expect(settings.textScalePercent, 100);
  });

  test('backup drops folder paths that do not exist here', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    final json = jsonEncode({
      'format': TalosBackup.format,
      'version': TalosBackup.version,
      'settings': {
        'downloadFolder': 'C:\\definitely-missing-talos-folder',
        'downloadFolderSAF': 'content://foreign/tree',
        'videoFolder': 'C:\\definitely-missing-talos-video',
        'ffmpegPath': 'C:\\definitely-missing-ffmpeg.exe',
      },
    });
    await TalosBackup.restoreJson(manager, json);
    final restored = manager.settings.value;
    expect(restored.downloadFolder, isNull);
    expect(restored.downloadFolderSAF, isEmpty);
    expect(restored.videoFolder, isNull);
    expect(restored.ffmpegPath, isEmpty);
  });

  test('risky command detection blocks code-exec and config flags', () {
    expect(commandArgsAreRisky('-f best {url}'), isFalse);
    expect(commandArgsAreRisky('--exec "rm -rf /" {url}'), isTrue);
    // Case does not matter: mixed spellings still parse as the flag.
    expect(commandArgsAreRisky('--EXEC=echo {url}'), isTrue);
    expect(commandArgsAreRisky('--exec-before-download echo {url}'), isTrue);
    expect(commandArgsAreRisky('--config-locations /tmp/cfg {url}'), isTrue);
    expect(commandArgsAreRisky('--plugin-dirs /tmp/plugins {url}'), isTrue);
  });

  test('backup skips risky command templates unless allowed', () async {
    final manager = await DownloadManager.create(engine: FakeEngine());
    final json = jsonEncode({
      'format': TalosBackup.format,
      'version': TalosBackup.version,
      'commands': [
        {'id': 'safe', 'name': 'Safe', 'args': '-f best {url}'},
        {'id': 'risky', 'name': 'Risky', 'args': '--exec "calc.exe" {url}'},
        {'id': 'cfg', 'name': 'Cfg', 'args': '--config-locations /tmp/x {url}'},
      ],
    });
    final preview = TalosBackup.previewJson(json)!;
    expect(preview.commandNames, ['Safe', 'Risky', 'Cfg']);
    expect(preview.riskyCommandNames, ['Risky', 'Cfg']);

    final skipped = await TalosBackup.restoreJson(manager, json);
    expect(skipped, 2);
    var store = await CommandTemplateStore.load();
    expect(store.templates.map((t) => t.name), ['Safe']);

    final allowed = await TalosBackup.restoreJson(
      manager,
      json,
      allowRiskyCommands: true,
    );
    expect(allowed, 0);
    store = await CommandTemplateStore.load();
    expect(store.templates.map((t) => t.name), ['Safe', 'Risky', 'Cfg']);
    await manager.resetAll();
  });
}
