import 'package:flutter_test/flutter_test.dart';
import 'package:talos/core/engine/command_builder.dart';
import 'package:talos/core/risky_args.dart';

void main() {
  group('custom command templates', () {
    test('a flag that embeds the url does not insert the marker', () {
      final args = CommandBuilder.customCommandArgs(
        '--referer={url} -f best {url}',
        'https://example.invalid/v',
      );
      expect(args, [
        '--referer=https://example.invalid/v',
        '-f',
        'best',
        'https://example.invalid/v',
      ]);
    });

    test('a dash-leading url still gets the marker', () {
      final args = CommandBuilder.customCommandArgs(
        '-f best {url}',
        '-dangerous',
      );
      expect(args.sublist(args.length - 2), ['--', '-dangerous']);
    });
  });

  group('risky command flags', () {
    test('abbreviated and indirect forms are caught', () {
      for (final risky in [
        '--exec-b "echo hi" {url}',
        '--config-loc x.conf {url}',
        '--plugin-d /tmp/x {url}',
        '--netrc-cmd "echo hi" {url}',
        '--use-postprocessor Exec:exec_cmd=id {url}',
        '--downloader /tmp/evil {url}',
        '--alias zz "--exec {0}" {url}',
      ]) {
        expect(commandArgsAreRisky(risky), isTrue, reason: risky);
      }
    });

    test('harmless values that merely mention a flag are allowed', () {
      expect(commandArgsAreRisky('--referer https://a.test/exec {url}'), isFalse);
      expect(commandArgsAreRisky('--add-headers "X: --exec" {url}'), isFalse);
      expect(commandArgsAreRisky('--no-exec {url}'), isFalse);
      expect(commandArgsAreRisky('-f best {url}'), isFalse);
    });
  });
}
