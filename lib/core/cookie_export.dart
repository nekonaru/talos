import 'dart:io';

import 'secure_file.dart';

/// One cookie exported from the app's WebView.
class ExportedCookie {
  const ExportedCookie({
    required this.domain,
    required this.path,
    required this.name,
    required this.value,
  });

  final String domain;
  final String path;
  final String name;
  final String value;
}

/// The magic first line every Netscape cookie parser requires. yt-dlp
/// refuses a file without it ("does not look like a Netscape format
/// cookies file"), which silently broke every probe and download after
/// saving cookies.
const String netscapeCookieHeader = '# Netscape HTTP Cookie File';

/// The header older Talos builds wrote. Recognized only to repair those
/// files at startup.
const String legacyCookieHeader = '# Talos cookie export';

/// Domain field as a plain hostname. WebView can report a full URL, and a
/// leading dot (a cookie shared with subdomains) must survive. Input that
/// cannot be parsed is returned trimmed and unchanged.
String normalizeCookieDomain(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return text;
  final candidate = text.contains('://') ? text : 'https://$text';
  final uri = Uri.tryParse(candidate);
  final host = uri?.host ?? '';
  if (host.isEmpty) return text;
  if (text.startsWith('.') && !host.startsWith('.')) return '.$host';
  return host;
}

/// Netscape-format cookie file text: the magic header plus seven
/// tab-separated fields per row (domain, include-subdomains, path, secure,
/// expiry, name, value). Session cookies use expiry 0 and secure FALSE
/// because webview_flutter 4.x exposes neither flag; yt-dlp still gets the
/// right identity, domain and path.
String buildNetscapeCookiesFile(Iterable<ExportedCookie> cookies) {
  final buffer = StringBuffer()..writeln(netscapeCookieHeader);
  for (final cookie in cookies) {
    final domain = normalizeCookieDomain(cookie.domain);
    buffer.writeln([
      domain,
      domain.startsWith('.') ? 'TRUE' : 'FALSE',
      cookie.path.isEmpty ? '/' : cookie.path,
      'FALSE',
      '0',
      cookie.name,
      cookie.value,
    ].join('\t'));
  }
  return buffer.toString();
}

/// Domains and row count of a Netscape cookie file, for the Settings row.
/// Comments, blank lines, and malformed rows are skipped; domains lose the
/// leading dot and are sorted for a stable display. Null when no row parses.
({List<String> domains, int count})? summarizeCookieFile(String text) {
  final domains = <String>{};
  var count = 0;
  for (final line in text.split(RegExp(r'\r?\n'))) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final fields = line.split('\t');
    if (fields.length < 7) continue;
    count++;
    final domain = fields[0].trim().replaceFirst(RegExp(r'^\.'), '');
    if (domain.isNotEmpty) domains.add(domain);
  }
  if (count == 0) return null;
  return (domains: domains.toList()..sort(), count: count);
}

/// Rewrites the first line of [file] when it carries the legacy header, so
/// cookie files saved by older builds load again. Returns true when the
/// file was fixed. Never throws: a missing or unreadable file is false.
Future<bool> repairLegacyCookieFile(File file) async {
  try {
    if (!await file.exists()) return false;
    final text = await file.readAsString();
    if (!text.startsWith(legacyCookieHeader)) return false;
    final fixed = text.replaceFirst(legacyCookieHeader, netscapeCookieHeader);
    await writeFileAtomic(file, fixed);
    return true;
  } catch (_) {
    return false;
  }
}
