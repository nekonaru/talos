import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

class CommandTemplate {
  CommandTemplate({
    required this.id,
    required this.name,
    required this.args,
    this.trusted = true,
  });

  factory CommandTemplate.fromJson(Map<String, dynamic> json) {
    return CommandTemplate(
      id: (json['id'] ?? DateTime.now().microsecondsSinceEpoch.toRadixString(16)).toString(),
      name: json['name'] as String? ?? 'Command',
      args: json['args'] as String? ?? '{url}',
      // Older files and user-created templates are trusted; only imports
      // are marked otherwise.
      trusted: json['trusted'] as bool? ?? true,
    );
  }

  final String id;
  final String name;
  final String args;

  /// False for templates restored from a backup. Running one asks the user
  /// to review its full arguments first.
  final bool trusted;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'args': args, 'trusted': trusted};

  CommandTemplate copyWith({String? name, String? args, bool? trusted}) {
    return CommandTemplate(
      id: id,
      name: name ?? this.name,
      args: args ?? this.args,
      trusted: trusted ?? this.trusted,
    );
  }
}

class CommandTemplateStore extends ChangeNotifier {
  CommandTemplateStore._(this._templates, this._file);

  List<CommandTemplate> _templates;
  final File _file;

  List<CommandTemplate> get templates => List.unmodifiable(_templates);

  static Future<CommandTemplateStore> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}commands.json');
    List<CommandTemplate> templates = [];
    var existingFile = false;
    try {
      existingFile = await file.exists();
      if (existingFile) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is! List) throw const FormatException('Unexpected commands payload');
        for (final item in decoded) {
          if (item is! Map<String, dynamic>) continue;
          try {
            // One bad row must not discard the rest.
            templates.add(CommandTemplate.fromJson(item));
          } catch (_) {}
        }
      }
    } catch (_) {
      templates = [];
      // Keep the unreadable file for recovery: the next save would replace
      // it with an empty list. Seeding defaults is fine after a quarantine.
      try {
        final bad = File('${file.path}.bad');
        if (await bad.exists()) await bad.delete();
        await file.rename(bad.path);
        existingFile = false;
      } catch (_) {
        // Quarantine is best effort.
      }
    }
    // Seed defaults only on a fresh install. A persisted empty list means the
    // user deliberately deleted every template and must stay empty.
    if (!existingFile) {
      templates = [
        CommandTemplate(id: 'audio-mp3', name: 'Audio MP3 192k', args: '-x --audio-format mp3 --audio-quality 192K {url}'),
        CommandTemplate(id: 'video-720', name: 'Video max 720p', args: '-f "bv*[height<=720]+ba/b[height<=720]" {url}'),
      ];
    }
    return CommandTemplateStore._(templates, file);
  }

  Future<void> add(CommandTemplate template) async {
    _templates = [..._templates, template];
    notifyListeners();
    await _persist();
  }

  Future<void> update(CommandTemplate template) async {
    _templates = [
      for (final t in _templates) if (t.id == template.id) template else t,
    ];
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _templates = _templates.where((t) => t.id != id).toList();
    notifyListeners();
    await _persist();
  }

  static Future<void> resetAll() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}commands.json');
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A missing or unwritable file is fine.
    }
  }

  /// Writes a complete command list in one operation for backup restore.
  static Future<void> replaceAll(Iterable<CommandTemplate> templates) async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}commands.json');
    try {
      await file.parent.create(recursive: true);
      await writeFileAtomic(
        file,
        const JsonEncoder.withIndent('  ').convert([for (final t in templates) t.toJson()]),
      );
    } catch (_) {
      // Non-fatal; the in-memory value still applies until restart.
    }
  }

  Future<void> _persist() async {
    try {
      await _file.parent.create(recursive: true);
      await writeFileAtomic(_file, const JsonEncoder.withIndent('  ').convert([for (final t in _templates) t.toJson()]));
    } catch (_) {
      // Non-fatal.
    }
  }
}
