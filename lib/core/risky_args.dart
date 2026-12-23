import 'engine/command_builder.dart';

/// yt-dlp options that can run code, load code, redirect the engine to an
/// arbitrary binary or config file, or update the engine itself. A backup
/// from elsewhere must not be able to plant a command template that uses any
/// of them unnoticed.
const List<String> riskyCommandArgs = [
  '--exec',
  '--exec-before-download',
  '--config-locations',
  '--plugin-dirs',
  '--use-postprocessor',
  '--netrc-cmd',
  '--downloader',
  '--external-downloader',
  '--alias',
  '--ffmpeg-location',
  '--batch-file',
  '--update-to',
  '--update',
  '--print-to-file',
  '--js-runtimes',
  '--remote-components',
  '--enable-file-urls',
  '--postprocessor-args',
  '--ppa',
  '--downloader-args',
  '--external-downloader-args',
  '--cookies-from-browser',
];

/// Short options with the same powers: update the engine, read a batch file.
const List<String> riskyShortArgs = ['-U', '-a'];

/// Whether [value] can leave the output folder: absolute (POSIX path,
/// drive letter, or a `home:/tmp` style template anchor) or containing a
/// parent segment. Relative templates such as `%(title)s.%(ext)s` are fine.
bool pathEscapesOutputFolder(String value) {
  final text = value.trim();
  if (text.isEmpty) return false;
  if (RegExp(r'^[A-Za-z]:').hasMatch(text)) return true;
  if (RegExp(r'(^|:)[/\\]').hasMatch(text)) return true;
  return text.replaceAll('\\', '/').split('/').contains('..');
}

/// The value a flag token carries: after `=`, or the next token.
String _valueOf(List<String> tokens, int index) {
  final token = tokens[index];
  final eq = token.indexOf('=');
  if (eq >= 0) return token.substring(eq + 1);
  return index + 1 < tokens.length ? tokens[index + 1] : '';
}

/// Whether a custom command's argument string uses a dangerous option.
///
/// The string is tokenized the way it is run, so a flag is recognized by its
/// name and not by a substring. yt-dlp accepts any unambiguous prefix of a
/// long option (`--exec-b` is `--exec-before-download`, `--config-loc` is
/// `--config-locations`), so a token counts as risky when it is a prefix of a
/// listed option. Prefixes shorter than three letters are ignored because
/// they are ambiguous and yt-dlp rejects them. `-o`/`-P`/`--output`/`--paths`
/// are allowed only with a value that stays inside the output folder.
bool commandArgsAreRisky(String args) {
  final tokens = CommandBuilder.tokenizeArgs(args);
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (token == '--') break;
    if (token.startsWith('--')) {
      final name = token.split('=').first.toLowerCase();
      if (name.length < 3) continue;
      for (final risky in riskyCommandArgs) {
        if (risky.startsWith(name)) return true;
      }
      if (name == '--output' || name == '--paths') {
        if (pathEscapesOutputFolder(_valueOf(tokens, i))) return true;
      }
      continue;
    }
    if (token.startsWith('-') && token.length > 1) {
      final name = token.split('=').first;
      if (riskyShortArgs.contains(name)) return true;
      if (name == '-o' || name == '-P') {
        if (pathEscapesOutputFolder(_valueOf(tokens, i))) return true;
      }
    }
  }
  return false;
}
