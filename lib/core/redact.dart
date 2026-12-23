/// Masks credentials that can end up in engine output, URLs, or crash logs
/// before the text is shown, copied, or written to disk: Authorization and
/// Cookie header values, user:password in a URL, and common token query
/// parameters.
///
/// This is a display/storage filter, never a substitute for not logging a
/// secret in the first place.
String redactSecrets(String text) {
  var out = text;
  // Authorization: Bearer x / Cookie: SID=y (one header per line).
  out = out.replaceAllMapped(
    RegExp(
      r'\b(authorization|cookie)\s*[:=]\s*[^\r\n]+',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}: ***',
  );
  // user:password@ in any URL scheme, for example a proxy or an http link.
  out = out.replaceAllMapped(
    RegExp(r'([a-zA-Z][a-zA-Z0-9+.-]*://)([^/\s:@]+):([^/\s@]+)@'),
    (match) => '${match.group(1)}***@',
  );
  // Token-style query parameters.
  out = out.replaceAllMapped(
    RegExp(
      r'([?&](?:token|access_token|auth|key|sig|signature|password)=)([^&\s]+)',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}***',
  );
  return out;
}
