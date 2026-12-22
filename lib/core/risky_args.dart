import 'engine/command_builder.dart';

/// yt-dlp options that can run code, load code or redirect the engine to an
/// arbitrary binary or config file. A backup from elsewhere must not be able
/// to plant a command template that uses any of them unnoticed.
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
];

/// Whether a custom command's argument string uses a flag from
/// [riskyCommandArgs].
///
/// The string is tokenized the way it is run, so a flag is recognized by its
/// name and not by a substring. yt-dlp accepts any unambiguous prefix of a
/// long option (`--exec-b` is `--exec-before-download`, `--config-loc` is
/// `--config-locations`), so a token counts as risky when it is a prefix of a
/// listed option. Prefixes shorter than three letters are ignored because they
/// are ambiguous and yt-dlp rejects them.
bool commandArgsAreRisky(String args) {
  for (final token in CommandBuilder.tokenizeArgs(args)) {
    if (!token.startsWith('--')) continue;
    if (token == '--') break;
    final name = token.split('=').first.toLowerCase();
    if (name.length < 3) continue;
    for (final risky in riskyCommandArgs) {
      if (risky.startsWith(name)) return true;
    }
  }
  return false;
}
