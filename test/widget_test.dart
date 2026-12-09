import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talos/core/format.dart';
import 'package:talos/screens/player_screen.dart';

void main() {
  group('format helpers', () {
    test('formatBytes scales units', () {
      expect(formatBytes(null), '');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(2048), '2.0 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
      expect(formatBytes(1536 * 1024 * 1024), '1.5 GB');
    });

    test('formatSpeed appends /s', () {
      expect(formatSpeed(null), '');
      expect(formatSpeed(1024 * 1024), '1.0 MB/s');
    });

    test('formatSpeed ignores non-finite values', () {
      expect(formatSpeed(double.nan), '');
      expect(formatSpeed(double.infinity), '');
      expect(formatSpeed(-5), '');
      expect(formatSpeed(1e300), isNotEmpty);
    });

    test('formatEta formats hours and minutes', () {
      expect(formatEta(null), '');
      expect(formatEta(45), '45s');
      expect(formatEta(125), '2m 05s');
      expect(formatEta(3700), '1h 01m');
    });

    test('formatEta survives non-finite and huge values', () {
      expect(formatEta(double.nan), '');
      expect(formatEta(double.infinity), '');
      expect(formatEta(1e300), isNotEmpty);
      expect(formatEta(-3), '0s');
    });

    test('trimUrlPunctuation drops swallowed punctuation', () {
      expect(trimUrlPunctuation('https://example.com/a).'), 'https://example.com/a');
      expect(trimUrlPunctuation('https://example.com/a_(b)'), 'https://example.com/a_(b)');
      expect(trimUrlPunctuation('https://example.com/a?x=1'), 'https://example.com/a?x=1');
    });

    test('formatDuration renders h:mm:ss', () {
      expect(formatDuration(const Duration(seconds: 65)), '1:05');
      expect(formatDuration(const Duration(seconds: 3725)), '1:02:05');
    });
  });

  group('skipTarget', () {
    test('clamps to the start', () {
      expect(
        skipTarget(const Duration(seconds: 3), const Duration(seconds: -10), const Duration(minutes: 5)),
        Duration.zero,
      );
    });

    test('clamps to a known duration', () {
      expect(
        skipTarget(const Duration(seconds: 290), const Duration(seconds: 30), const Duration(minutes: 5)),
        const Duration(minutes: 5),
      );
    });

    test('does not clamp against an unknown duration', () {
      // Some containers report duration 0; clamping would restart the video.
      expect(
        skipTarget(const Duration(seconds: 30), const Duration(seconds: 30), Duration.zero),
        const Duration(seconds: 60),
      );
    });
  });

  // Deliberately a plain MaterialApp: the real app is pumped in app_test.
  testWidgets('material app smoke test', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Talos')),
        ),
      ),
    );
    expect(find.text('Talos'), findsOneWidget);
  });
}
