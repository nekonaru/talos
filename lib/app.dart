import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_scope.dart';
import 'core/app_info.dart';
import 'core/download_manager.dart';
import 'core/motion.dart';
import 'core/storage_bridge.dart';
import 'core/theme.dart';
import 'gen/app_localizations.dart';
import 'screens/intro_screen.dart';
import 'screens/shell.dart';

class TalosApp extends StatefulWidget {
  const TalosApp({super.key, required this.manager, this.showIntro = true});

  final DownloadManager manager;

  /// Widget tests boot straight into the shell; real launches show the intro.
  final bool showIntro;

  @override
  State<TalosApp> createState() => _TalosAppState();
}

class _TalosAppState extends State<TalosApp> with WidgetsBindingObserver {
  Timer? _permissionPromptTimer;
  Timer? _whatsNewTimer;
  bool _introDone = false;
  // The state's own context is above MaterialApp, so it has no Navigator or
  // Localizations. Dialogs must be shown from below it.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.showIntro) {
      _schedulePermissionPrompt();
    }
  }

  void _onIntroDone() {
    setState(() => _introDone = true);
    _schedulePermissionPrompt();
    // Only now is the shell on screen, and the dialog should not cover the
    // intro animation.
    _whatsNewTimer?.cancel();
    _whatsNewTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) unawaited(_showWhatsNew());
    });
  }

  void _schedulePermissionPrompt() {
    // Ask after the intro settles. Showing the system dialog during cold start
    // makes the watchdog flag the app on slower devices, even when it is
    // working fine in the background.
    _permissionPromptTimer?.cancel();
    _permissionPromptTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      unawaited(_promptPermissions());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _permissionPromptTimer?.cancel();
    _whatsNewTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // WiFi, battery, storage and schedule gates may have changed while the
    // app was in the background, so re-evaluate the queue right away.
    widget.manager.kickQueue();
  }

  Future<void> _showWhatsNew() async {
    if (!mounted) return;
    final manager = widget.manager;
    final previous = manager.settings.value.lastSeenVersion;
    if (previous.isNotEmpty && previous == TalosInfo.appVersion) return;
    // Use a context below MaterialApp: this State's context has no Navigator
    // or Localizations, which made the dialog throw and never appear.
    final dialogContext = _navigatorKey.currentContext;
    if (dialogContext == null) return;
    final l = AppLocalizations.of(dialogContext);
    if (l == null) return;
    final version = TalosInfo.appVersion;
    await showDialog<void>(
      context: dialogContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.whatsNew),
        content: Text(l.whatsNewBody(version)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
          FilledButton(
            onPressed: () {
              // A missing URL handler must not surface as an unhandled error.
              unawaited(
                launchUrl(
                  Uri.parse(
                    'https://github.com/nekonaru/talos/releases/tag/v$version',
                  ),
                ).catchError((Object _) => false),
              );
              Navigator.of(dialogContext).pop();
            },
            child: Text(l.releaseNotes),
          ),
        ],
      ),
    );
    // Mark it seen only after it was actually shown, so a failed display
    // retries on the next launch.
    await manager.settings.mutate((s) => s.copyWith(lastSeenVersion: version));
  }

  Future<void> _promptPermissions() async {
    if (!mounted) return;
    try {
      await TalosStorageBridge.requestFirstLaunchPermissions();
    } catch (_) {
      // Best effort; notifications and downloads work either way.
    }
  }

  @override
  Widget build(BuildContext context) {
    return TalosScope(
      manager: widget.manager,
      child: ListenableBuilder(
        listenable: widget.manager.settings,
        builder: (context, _) {
          final settings = widget.manager.settings.value;
          // In-app reduce motion wins over the OS setting for every helper
          // that asks motionEnabled(); the MediaQuery copy below also
          // covers framework animations that read disableAnimations.
          motionOverride = settings.reduceMotion ? false : null;
          return MaterialApp(
            title: 'Talos',
            navigatorKey: _navigatorKey,
            debugShowCheckedModeBanner: false,
            locale: settings.locale,
            theme: TalosTheme.build(
              brightness: Brightness.light,
              accent: settings.accentValue,
            ),
            darkTheme: TalosTheme.build(
              brightness: Brightness.dark,
              accent: settings.accentValue,
              amoled: settings.amoledTheme,
            ),
            themeMode: settings.theme,
            supportedLocales: const [Locale('en'), Locale('id')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final current = widget.manager.settings.value;
              final preferred = current.textScalePercent / 100;
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  disableAnimations:
                      media.disableAnimations || current.reduceMotion,
                ),
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: preferred > 1 ? preferred : 0.85,
                  maxScaleFactor: 2.0,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: !widget.showIntro || _introDone
                ? const TalosShell()
                : IntroScreen(onDone: _onIntroDone),
          );
        },
      ),
    );
  }
}
