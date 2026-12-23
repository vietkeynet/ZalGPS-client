import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'enrollment_v2.dart';
import 'server_url_policy.dart';

/// One explicitly authorized HTTPS request. Never redirects or retries.
Future<InstallationGrant> enrollV2({
  required String trustedOrigin,
  required EnrollmentAttempt attempt,
  required bool Function() isAuthorized,
  Duration timeout = const Duration(seconds: 10),
}) async {
  HttpClient? client;
  final clock = Stopwatch()..start();
  try {
    validateTrustedOrigin(trustedOrigin);
    if (timeout <= Duration.zero || timeout > const Duration(seconds: 30)) {
      throw const FormatException('Enrollment unavailable');
    }
    Duration remaining() {
      final left = timeout - clock.elapsed;
      if (left <= Duration.zero)
        throw const FormatException('Enrollment unavailable');
      return left;
    }

    void authorize() {
      if (!attempt.isPending || !isAuthorized()) {
        throw const FormatException('Enrollment unavailable');
      }
      remaining();
    }

    if (!isAuthorized() || attempt.isPending) {
      throw const FormatException('Enrollment unavailable');
    }
    final requestBody = jsonEncode(attempt.takeRequest());
    client = HttpClient()..connectionTimeout = remaining();
    client.findProxy = (_) => 'DIRECT';
    client.autoUncompress = false;
    client.maxConnectionsPerHost = 1;
    final uri = Uri.parse(trustedOrigin).replace(path: EnrollmentAttempt.path);
    authorize();
    final request = await client.postUrl(uri).timeout(remaining());
    request.followRedirects = false;
    request.maxRedirects = 0;
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    request.persistentConnection = false;
    request.contentLength = utf8.encode(requestBody).length;
    authorize();
    request.write(requestBody);
    authorize();
    final response = await request.close().timeout(remaining());
    authorize();
    final cacheHeaders = response.headers[HttpHeaders.cacheControlHeader];
    final encoding = response.headers[HttpHeaders.contentEncodingHeader];
    if (cacheHeaders == null ||
        cacheHeaders.length != 1 ||
        response.statusCode != HttpStatus.ok ||
        (encoding != null &&
            (encoding.length != 1 ||
                encoding.single.toLowerCase() != 'identity')) ||
        response.headers[HttpHeaders.contentTypeHeader]?.length != 1 ||
        !_jsonType(response.headers.value(HttpHeaders.contentTypeHeader))) {
      throw const FormatException('Enrollment unavailable');
    }
    final length = response.contentLength;
    if (length > 4096) throw const FormatException('Enrollment unavailable');
    final bytes = <int>[];
    await (() async {
      await for (final chunk in response) {
        if (bytes.length + chunk.length > 4096) {
          throw const FormatException('Enrollment unavailable');
        }
        bytes.addAll(chunk);
      }
    })().timeout(remaining());
    authorize();
    final body = _StrictJson(utf8.decode(bytes, allowMalformed: false)).parse();
    authorize();
    final grant = attempt.complete(
      status: response.statusCode,
      cacheControl: cacheHeaders.single,
      body: body,
      stillAuthorized: true,
    );
    return grant;
  } catch (_) {
    attempt.close();
    throw const FormatException('Enrollment unavailable');
  } finally {
    client?.close(force: true);
  }
}

void validateTrustedOrigin(String origin) {
  if (!RegExp(r'^https://[A-Za-z0-9.\[\]:-]+/?$').hasMatch(origin) ||
      !ServerUrlPolicy.accepts(origin) ||
      origin.contains('?') ||
      origin.contains('#')) {
    throw const FormatException('Invalid trusted HTTPS origin');
  }
  final uri = Uri.parse(origin);
  if (uri.path.isNotEmpty && uri.path != '/') {
    throw const FormatException('Invalid trusted HTTPS origin');
  }
}

bool _jsonType(String? value) =>
    value != null &&
    RegExp(
      r'^application/json(?:\s*;\s*charset=utf-8)?$',
      caseSensitive: false,
    ).hasMatch(value.trim());

/// Flat, duplicate-key-rejecting parser for this small response contract.
class _StrictJson {
  _StrictJson(this.source);
  final String source;
  int index = 0;

  Map<String, Object?> parse() {
    _space();
    _expect('{');
    final result = <String, Object?>{};
    final seen = <String>{};
    _space();
    if (!_take('}')) {
      while (true) {
        _space();
        final key = _string();
        if (!seen.add(key)) throw const FormatException();
        _space();
        _expect(':');
        _space();
        final Object? value;
        if (_peek == '"') {
          value = _string();
        } else {
          final start = index;
          if (_take('-')) {}
          if (_take('0')) {
            if (_digit(_peek)) throw const FormatException();
          } else {
            if (!_digit(_peek) || _peek == '0') throw const FormatException();
            while (_digit(_peek)) {
              index++;
            }
          }
          if (_peek == '.' || _peek == 'e' || _peek == 'E')
            throw const FormatException();
          value = int.tryParse(source.substring(start, index));
          if (value == null) throw const FormatException();
        }
        result[key] = value;
        _space();
        if (_take('}')) break;
        _expect(',');
      }
    }
    _space();
    if (index != source.length) throw const FormatException();
    return result;
  }

  String get _peek => index < source.length ? source[index] : '';
  bool _take(String c) {
    if (_peek != c) return false;
    index++;
    return true;
  }

  void _expect(String c) {
    if (!_take(c)) throw const FormatException();
  }

  static bool _digit(String c) =>
      c.length == 1 && c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
  void _space() {
    while (_peek == ' ' || _peek == '\n' || _peek == '\r' || _peek == '\t') {
      index++;
    }
  }

  String _string() {
    _expect('"');
    final out = StringBuffer();
    while (index < source.length) {
      final c = source[index++];
      if (c == '"') return out.toString();
      if (c.codeUnitAt(0) < 32) throw const FormatException();
      if (c != '\\') {
        out.write(c);
        continue;
      }
      if (index >= source.length) throw const FormatException();
      final e = source[index++];
      const escapes = {
        '"': '"',
        '\\': '\\',
        '/': '/',
        'b': '\b',
        'f': '\f',
        'n': '\n',
        'r': '\r',
        't': '\t',
      };
      if (escapes.containsKey(e)) {
        out.write(escapes[e]);
        continue;
      }
      if (e != 'u' ||
          index + 4 > source.length ||
          !RegExp(
            r'^[0-9a-fA-F]{4}$',
          ).hasMatch(source.substring(index, index + 4))) {
        throw const FormatException();
      }
      final unit = int.tryParse(source.substring(index, index + 4), radix: 16);
      if (unit == null) throw const FormatException();
      index += 4;
      if (unit >= 0xd800 && unit <= 0xdbff) {
        if (index + 6 > source.length ||
            source.substring(index, index + 2) != r'\u')
          throw const FormatException();
        final hex = source.substring(index + 2, index + 6);
        if (!RegExp(r'^[0-9a-fA-F]{4}$').hasMatch(hex)) {
          throw const FormatException();
        }
        final low = int.tryParse(hex, radix: 16);
        if (low == null || low < 0xdc00 || low > 0xdfff)
          throw const FormatException();
        index += 6;
        out.writeCharCode(0x10000 + ((unit - 0xd800) << 10) + low - 0xdc00);
      } else if (unit >= 0xdc00 && unit <= 0xdfff) {
        throw const FormatException();
      } else {
        out.writeCharCode(unit);
      }
    }
    throw const FormatException();
  }
}
