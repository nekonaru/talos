import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

/// Wire format for warm-start link forwarding.
///
/// One message per connection: a single JSON line
/// {"token": "...", "link": "..."} terminated by '\n'. The token ties
/// the message to the instance that published the endpoint file; a
/// mismatched token is ignored so a stale file can never trick a live
/// process into accepting a foreign link.
String encodeForwardMessage(String token, String link) {
  return '${jsonEncode({'token': token, 'link': link})}\n';
}

/// Link value a second launch sends when it has no link to hand over and
/// only wants the running window brought to the front.
const String focusRequestLink = 'talos://focus';

/// Compares two strings without short-circuiting on the first mismatch:
/// every character pair is checked and the difference is accumulated, so
/// timing reveals neither the length nor the matching prefix.
bool constantTimeEquals(String a, String b) {
  final aBytes = utf8.encode(a);
  final bBytes = utf8.encode(b);
  var diff = aBytes.length ^ bBytes.length;
  final length = aBytes.length > bBytes.length
      ? aBytes.length
      : bBytes.length;
  for (var i = 0; i < length; i++) {
    final x = i < aBytes.length ? aBytes[i] : 0;
    final y = i < bBytes.length ? bBytes[i] : 0;
    diff |= x ^ y;
  }
  return diff == 0;
}

/// Parses one forwarded message. Returns the link only when the token
/// matches [expectedToken] and the link is non-empty; anything else
/// (malformed JSON, missing fields, wrong token) returns null.
String? decodeForwardMessage(String raw, String expectedToken) {
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map<String, dynamic>) return null;
    final token = decoded['token'];
    if (token is! String || !constantTimeEquals(token, expectedToken)) {
      return null;
    }
    final link = decoded['link'];
    if (link is! String || link.trim().isEmpty) return null;
    return link.trim();
  } catch (_) {
    return null;
  }
}

/// Endpoint advertised to a second launch: the loopback port plus the
/// secret token the first instance expects.
class SingleInstanceEndpoint {
  const SingleInstanceEndpoint({required this.port, required this.token});

  final int port;
  final String token;

  String toFileContents() => jsonEncode({'port': port, 'token': token});

  static SingleInstanceEndpoint? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic>) return null;
      final port = decoded['port'];
      final token = decoded['token'];
      if (port is! int || port <= 0 || port > 65535) return null;
      if (token is! String || token.isEmpty) return null;
      return SingleInstanceEndpoint(port: port, token: token);
    } catch (_) {
      return null;
    }
  }
}

/// Generates a 128-bit hex token from a secure RNG.
String newInstanceToken() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Desktop single-instance handling for warm-start deep links.
///
/// The first launch binds a loopback-only server on an ephemeral port
/// and publishes {port, token} to a small file in the support
/// directory. A second launch reads that file, forwards its link
/// argument to the first instance, and signals it to focus. Anything
/// failing along the way (no support dir, stale file, dead endpoint)
/// degrades to a normal launch: this is a convenience, never a gate.
class TalosSingleInstance {
  TalosSingleInstance._(this._server, this._token, this._endpointFile);

  final ServerSocket _server;
  final String _token;
  final File _endpointFile;

  /// Fired (on the main isolate) when a second launch forwards a link.
  void Function(String link)? onLink;

  static bool get isDesktopPlatform => !Platform.isAndroid && !Platform.isIOS;

  static Future<File> _endpointFilePath() async {
    final support = await getApplicationSupportDirectory();
    return File('${support.path}${Platform.pathSeparator}talos_instance.json');
  }

  /// Tries to become the primary instance. Returns null when another
  /// instance already owns the endpoint (the caller then forwards and
  /// exits), or when anything about setup fails unexpectedly.
  static Future<TalosSingleInstance?> tryBecomePrimary() async {
    if (!isDesktopPlatform) return null;
    try {
      final file = await _endpointFilePath();
      final token = newInstanceToken();
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final endpoint = SingleInstanceEndpoint(port: server.port, token: token);
      await file.parent.create(recursive: true);
      // Atomic and owner-restricted (chmod 600 where it exists): the file
      // carries the token, so a half-written or group-readable copy would
      // be a real weakness on shared machines.
      await writeFileAtomic(file, endpoint.toFileContents());
      final instance = TalosSingleInstance._(server, token, file);
      server.listen((socket) {
        unawaited(instance._handleSocket(socket));
      });
      return instance;
    } catch (error) {
      // Degrading is correct; the reason stays visible in debug builds
      // instead of vanishing into a silent catch.
      if (kDebugMode) debugPrint('Single instance setup failed: $error');
      return null;
    }
  }

  /// Reads the published endpoint, if any. A stale or malformed file
  /// yields null so the caller simply becomes the primary instance.
  static Future<SingleInstanceEndpoint?> readEndpoint() async {
    if (!isDesktopPlatform) return null;
    try {
      final file = await _endpointFilePath();
      if (!await file.exists()) return null;
      return SingleInstanceEndpoint.tryParse(await file.readAsString());
    } catch (_) {
      return null;
    }
  }

  /// Forwards [link] to the primary instance. Returns true when the
  /// primary accepted the connection; false means "no live primary"
  /// and the caller should proceed as a normal launch.
  static Future<bool> forwardLink(
    SingleInstanceEndpoint endpoint,
    String link,
  ) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        endpoint.port,
        timeout: const Duration(seconds: 3),
      );
      socket.write(encodeForwardMessage(endpoint.token, link));
      await socket.flush();
      // Wait for the primary's acknowledgement. A stale endpoint file can
      // name a port that another program now owns: connecting to it succeeds,
      // so without an ack the second launch would exit and open nothing.
      final reply = await utf8
          .decodeStream(socket)
          .timeout(const Duration(seconds: 3));
      return reply.trim() == 'ok';
    } catch (error) {
      if (kDebugMode) debugPrint('Forwarding the launch failed: $error');
      return false;
    } finally {
      try {
        await socket?.close();
      } catch (_) {}
    }
  }

  Future<void> _handleSocket(Socket socket) async {
    try {
      // Collect bytes and decode once: decoding per chunk can split a
      // multi-byte character and corrupt a non-ASCII URL.
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in socket.timeout(const Duration(seconds: 5))) {
        bytes.add(chunk);
        if (bytes.length > 8192) break;
        if (chunk.contains(0x0A)) break;
      }
      final link = decodeForwardMessage(
        utf8.decode(bytes.takeBytes(), allowMalformed: true),
        _token,
      );
      if (link != null) {
        // Acknowledge before acting: the sender only exits on 'ok'.
        socket.write('ok\n');
        await socket.flush();
        onLink?.call(link);
      }
    } catch (error) {
      // A malformed or hostile connection must never break the primary.
      if (kDebugMode) debugPrint('Forwarded connection failed: $error');
    } finally {
      try {
        await socket.close();
      } catch (_) {}
    }
  }

  /// Removes our endpoint file (only if it still names our port, so we
  /// never delete a successor instance's file) and closes the server.
  Future<void> close() async {
    try {
      await _server.close();
    } catch (_) {}
    try {
      if (await _endpointFile.exists()) {
        final current = SingleInstanceEndpoint.tryParse(
          await _endpointFile.readAsString(),
        );
        if (current != null && current.port == _server.port) {
          await _endpointFile.delete();
        }
      }
    } catch (_) {}
  }
}

/// Shared primary instance, started from `main()` before runApp.
TalosSingleInstance? talosSingleInstance;
