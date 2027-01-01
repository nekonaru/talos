import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talos/app.dart';
import 'package:talos/core/download_manager.dart';
import 'package:talos/core/engine/models.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:talos/core/history_store.dart';
import 'package:talos/core/queue_store.dart';
import 'package:talos/screens/shell.dart' show TalosShell;
import 'package:talos/widgets/section_label.dart';
import 'package:talos/app_scope.dart' show TalosScope;
import 'package:talos/gen/app_localizations.dart';
import 'package:talos/screens/configure_screen.dart';
import 'package:talos/screens/downloads_screen.dart';
import 'package:talos/screens/diagnostics_screen.dart';
import 'package:talos/screens/settings_screen.dart' show SettingsScreen;
import 'package:talos/widgets/motion_widgets.dart';
import 'package:talos/widgets/status_pill.dart';
import 'package:talos/core/motion.dart';
import 'package:talos/screens/intro_screen.dart';
import 'package:talos/screens/player_screen.dart';
import 'support/talos_test_support.dart';

void main() {
  installTalosTestDefaults();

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

  testWidgets('task card survives 2.0 text scale', (tester) async {
    // The Downloads tab is the densest screen: a card carries a title,
    // a status pill, up to five actions and a progress row.
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      await manager.settings.mutate((s) => s.copyWith(queuePaused: true));
      await manager.importQueue([
        QueuedDownload(
          id: 'scale-1',
          title: 'Dense card video',
          url: 'https://example.com/scale',
          kind: HistoryKind.video,
          request: DownloadRequest(
            url: 'https://example.com/scale',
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
    expect(find.text('Dense card video'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async => manager.resetAll());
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

  testWidgets('finished filter row wraps on a narrow large-text screen', (
    tester,
  ) async {
    // 320 dp is the smallest supported phone width; at 2.0 text scale the
    // favorites chip plus four filter controls used to overflow.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    late final DownloadManager manager;
    await tester.runAsync(() async {
      manager = await DownloadManager.create(engine: FakeEngine());
      for (var i = 0; i < 3; i++) {
        await manager.history.add(
          HistoryEntry(
            id: 'narrow-$i',
            title: 'A long finished download title that wraps to two lines',
            url: 'https://example.com/n$i',
            filePath: '/tmp/narrow-$i.mp4',
            kind: i.isEven ? HistoryKind.video : HistoryKind.audio,
            dateMs: 1700000000000 - i * 1000,
            sizeBytes: 1234567,
          ),
        );
      }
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
          home: DownloadsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();
    // The chip and the type/sort/period/view controls are all still present.
    expect(find.byType(PopupMenuButton<String>), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async => manager.resetAll());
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


  testWidgets('status pill swaps icons with motion that respects settings', (
    tester,
  ) async {
    Widget pill(IconData icon) => MaterialApp(
      home: Scaffold(
        body: StatusPill(label: 'Running', color: Colors.blue, icon: icon),
      ),
    );
    await tester.pumpWidget(pill(Icons.downloading_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.downloading_rounded), findsOneWidget);

    await tester.pumpWidget(pill(Icons.check_circle_outline));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.downloading_rounded), findsNothing);

    // In-app reduce motion collapses the swap to zero duration.
    motionOverride = false;
    addTearDown(() => motionOverride = null);
    await tester.pumpWidget(pill(Icons.error_outline));
    await tester.pumpAndSettle();
    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, Duration.zero);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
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


}
