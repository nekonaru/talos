import 'package:flutter/material.dart';

import '../gen/app_localizations.dart';

/// Resolves common engine failures to localized text. Unknown errors are
/// returned as plain text with the Dart exception prefix removed.
String friendlyError(BuildContext context, Object error) {
  final l = AppLocalizations.of(context)!;
  final text = '$error';
  final localized = localizeEngineError(l, text);
  if (localized != null) return localized;
  return text
      .replaceFirst('StateError: ', '')
      .replaceFirst('Exception: ', '')
      .replaceFirst('FormatException: ', '');
}

/// Maps a raw engine error message (or a stable task error code such as
/// 'stalled') to localized text, or null when no pattern matches. Shared
/// by probe/fetch snackbars and by task cards, whose stored error is the
/// raw engine message and previously reached the user untranslated.
String? localizeEngineError(AppLocalizations l, String text) {
  for (final pattern in _errorPatterns) {
    final match = pattern.$1.firstMatch(text);
    if (match != null) return pattern.$2(l);
  }
  return null;
}

final _errorPatterns = <(RegExp, String Function(AppLocalizations l))>[
  (RegExp(r'^stalled$', caseSensitive: false), (l) => l.errStalled),
  (
    RegExp(r'HTTP Error 403|403 Forbidden', caseSensitive: false),
    (l) => l.err403,
  ),
  (
    RegExp(
      r'HTTP Error 429|429 Too Many Requests|Too Many Requests',
      caseSensitive: false,
    ),
    (l) => l.err429,
  ),
  (
    RegExp(r'Sign in|sign-in|not a bot', caseSensitive: false),
    (l) => l.errSignin,
  ),
  (
    RegExp(
      r'video is unavailable|This video is unavailable|video has been removed|Video removed',
      caseSensitive: false,
    ),
    (l) => l.errUnavailable,
  ),
  (RegExp(r'Private video', caseSensitive: false), (l) => l.errPrivate),
  (
    RegExp(r'HTTP Error 410|410 Gone', caseSensitive: false),
    (l) => l.errUnavailable,
  ),
  (
    RegExp(r'HTTP Error 404|404 Not Found', caseSensitive: false),
    (l) => l.err404,
  ),
  (
    RegExp(r'Unsupported URL', caseSensitive: false),
    (l) => l.errUnsupportedUrl,
  ),
  (
    RegExp(
      r'no video formats found|No formats found|Requested format is not available',
      caseSensitive: false,
    ),
    (l) => l.errNoFormats,
  ),
  (
    RegExp(r'ffmpeg.*not found|ffmpeg.*required', caseSensitive: false),
    (l) => l.errFfmpeg,
  ),
  (RegExp(r'aria2c.*not installed', caseSensitive: false), (l) => l.errAria2),
  (
    RegExp(r'Live event is in progress', caseSensitive: false),
    (l) => l.errLive,
  ),
  (
    RegExp(
      r'urlopen error|Name or service not known|Temporary failure in name resolution|Network is unreachable|Connection reset',
      caseSensitive: false,
    ),
    (l) => l.errNetwork,
  ),
];
