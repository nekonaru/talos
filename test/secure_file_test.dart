import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talos/core/secure_file.dart';

void main() {
  group('writeFileAtomic', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('talos_atomic_test');
    });

    tearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {
        // Temp cleanup is best effort.
      }
    });

    test('writes the contents and leaves no temp file behind', () async {
      final target = File('${root.path}${Platform.pathSeparator}settings.json');
      await writeFileAtomic(target, '{"a":1}');
      expect(await target.readAsString(), '{"a":1}');
      expect(File('${target.path}.tmp').existsSync(), false);
    });

    test('overwrites an existing file', () async {
      final target = File('${root.path}${Platform.pathSeparator}settings.json');
      await target.writeAsString('old');
      await writeFileAtomic(target, 'new');
      expect(await target.readAsString(), 'new');
    });

    test('serializes overlapping writes so the newest payload wins', () async {
      final target = File('${root.path}${Platform.pathSeparator}queue.json');
      await Future.wait([
        for (var i = 0; i < 20; i++) writeFileAtomic(target, '{"n":$i}'),
      ]);
      expect(await target.readAsString(), '{"n":19}');
      final leftovers = root
          .listSync()
          .where((entity) => entity.path.endsWith('.tmp'))
          .toList();
      expect(leftovers, isEmpty);
    });

    test('keeps the previous content when the write fails', () async {
      final target = File('${root.path}${Platform.pathSeparator}settings.json');
      await target.writeAsString('old');
      // A directory at the target path makes the replace fail.
      final blocked = Directory('${root.path}${Platform.pathSeparator}blocked.json');
      await blocked.create();
      await writeFileAtomic(File(blocked.path), 'new');
      expect(await blocked.exists(), isTrue);
      expect(await target.readAsString(), 'old');
      final leftovers = root
          .listSync()
          .where((entity) => entity.path.endsWith('.tmp'))
          .toList();
      expect(leftovers, isEmpty);
    });
  });
}
