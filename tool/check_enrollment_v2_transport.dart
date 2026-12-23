import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/enrollment_v2.dart';
import '../lib/enrollment_v2_transport.dart';

final install = 'a' * 32;
final activation = 'x' * 43;
final reply =
    '{"installationId":"$install","deviceId":"test-device","credential":"${'y' * 43}","configSchema":1}';
int checks = 0;
void check(bool ok) {
  if (!ok) throw StateError('transport check failed');
  checks++;
}

class TrustedOverrides extends HttpOverrides {
  TrustedOverrides(this.context);
  final SecurityContext context;
  @override
  HttpClient createHttpClient(SecurityContext? _) =>
      super.createHttpClient(context);
}

Future<void> main() async {
  for (final origin in [
    'http://localhost',
    'https://u@localhost',
    'https://localhost/x',
    'https://localhost?',
    'https://localhost#',
    'https://localhost:0',
    'https://localhost/%2e',
    'https://localhost//',
  ]) {
    var rejected = false;
    try {
      validateTrustedOrigin(origin);
    } on FormatException {
      rejected = true;
    }
    check(rejected);
  }
  validateTrustedOrigin('https://localhost/');
  final dir = await Directory.systemTemp.createTemp('enroll-tls-');
  HttpServer? server;
  try {
    final cert = '${dir.path}/cert.pem', key = '${dir.path}/key.pem';
    final gen = await Process.run('openssl', [
      'req',
      '-x509',
      '-newkey',
      'rsa:2048',
      '-nodes',
      '-keyout',
      key,
      '-out',
      cert,
      '-days',
      '1',
      '-subj',
      '/CN=127.0.0.1',
      '-addext',
      'subjectAltName=IP:127.0.0.1',
      '-addext',
      'basicConstraints=critical,CA:TRUE',
    ]);
    if (gen.exitCode != 0)
      throw StateError('local certificate generation failed');
    final serverContext = SecurityContext()
      ..useCertificateChain(cert)
      ..usePrivateKey(key);
    final trust = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificates(cert);
    var mode = 'ok', count = 0;
    EnrollmentAttempt? stopAttempt;
    final requests = <HttpRequest>[];
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      serverContext,
    );
    final serving = () async {
      await for (final request in server!) {
        requests.add(request);
        count++;
        stopAttempt?.close();
        check(
          request.method == 'POST' &&
              request.uri.path == EnrollmentAttempt.path,
        );
        check(request.headers.contentType?.mimeType == 'application/json');
        final sent = await utf8.decoder.bind(request).join();
        final payload = jsonDecode(sent);
        check(
          payload is Map<String, dynamic> &&
              payload.length == 4 &&
              payload['activationCode'] == activation &&
              payload['installationId'] == install &&
              payload['consent'] == true &&
              payload['mode'] == 'new',
        );
        check(
          request.headers.value('authorization') == null &&
              request.headers.value('cookie') == null,
        );
        if (mode == 'redirect') {
          request.response.statusCode = 302;
          request.response.headers.set('location', '/elsewhere');
        } else if (mode == 'cache') {
          request.response.headers.set('cache-control', 'public');
        } else {
          request.response.headers.set('cache-control', 'no-store');
          request.response.headers.contentType = ContentType.json;
          if (mode == 'type') {
            request.response.headers.contentType = ContentType.text;
            request.response.write(reply);
          } else if (mode == 'encoding') {
            request.response.headers.set('content-encoding', 'gzip');
            request.response.write(reply);
          } else if (mode == 'status') {
            request.response.statusCode = 201;
            request.response.write(reply);
          } else if (mode == 'escaped') {
            request.response.write(
              reply.replaceFirst('{', r'{"device\u0049d":"other",'),
            );
          } else if (mode == 'wrong-device') {
            request.response.write(
              reply.replaceFirst('"configSchema":1', '"configSchema":2'),
            );
          } else if (mode == 'drip') {
            request.response.headers.chunkedTransferEncoding = true;
            for (var i = 0; i < 6; i++) {
              request.response.write(' ');
              await request.response.flush();
              await Future<void>.delayed(const Duration(milliseconds: 90));
            }
            request.response.write(reply);
          } else if (mode == 'large') {
            request.response.headers.chunkedTransferEncoding = true;
            request.response.write(' ' * 4097);
          } else if (mode == 'utf8') {
            request.response.add([0xff]);
          } else if (mode == 'duplicate') {
            request.response.write(
              reply.replaceFirst('{', '{"deviceId":"other",'),
            );
          } else if (mode == 'trailing') {
            request.response.write('$reply {}');
          } else if (mode == 'stall') {
            request.response.write('{');
            await request.response.flush();
            await Future<void>.delayed(const Duration(seconds: 2));
          } else {
            request.response.write(reply);
          }
        }
        await request.response.close();
      }
    }();
    unawaited(serving);
    final origin = 'https://127.0.0.1:${server.port}/';
    final attempt = () => EnrollmentAttempt(
      code: activation,
      installationId: install,
      mode: EnrollmentMode.newDevice,
      consent: true,
    );
    Future<InstallationGrant> call(
      EnrollmentAttempt a, {
      bool Function()? auth,
      Duration timeout = const Duration(seconds: 1),
    }) => enrollV2(
      trustedOrigin: origin,
      attempt: a,
      isAuthorized: auth ?? (() => true),
      timeout: timeout,
    );
    final start = count;
    final grant = await HttpOverrides.runWithHttpOverrides(
      () => call(attempt()),
      TrustedOverrides(trust),
    );
    check(grant.deviceId == 'test-device' && count == start + 1);
    for (final bad in [
      'redirect',
      'cache',
      'large',
      'utf8',
      'duplicate',
      'trailing',
      'type',
      'encoding',
      'status',
      'escaped',
      'wrong-device',
      'drip',
      'stall',
    ]) {
      mode = bad;
      final before = count;
      final badAttempt = attempt();
      final elapsed = Stopwatch()..start();
      var rejected = false;
      try {
        await HttpOverrides.runWithHttpOverrides(
          () => call(badAttempt, timeout: const Duration(milliseconds: 250)),
          TrustedOverrides(trust),
        );
      } on FormatException {
        rejected = true;
      }
      check(rejected);
      check(count == before + 1);
      check(!badAttempt.isPending);
      if (bad == 'drip')
        check(elapsed.elapsed < const Duration(milliseconds: 500));
      try {
        badAttempt.takeRequest();
        throw StateError('reopened attempt');
      } on StateError catch (e) {
        if (e.message == 'reopened attempt') rethrow;
      }
      if (bad == 'drip')
        await Future<void>.delayed(const Duration(milliseconds: 600));
      if (bad == 'stall')
        await Future<void>.delayed(const Duration(seconds: 2));
    }
    check(requests.every((r) => r.uri.path == EnrollmentAttempt.path));
    mode = 'ok';
    var allowed = false;
    final countBefore = count;
    var rejected = false;
    try {
      await HttpOverrides.runWithHttpOverrides(
        () => call(attempt(), auth: () => allowed),
        TrustedOverrides(trust),
      );
    } on FormatException {
      rejected = true;
    }
    check(rejected && count == countBefore);
    final untrustedCount = count;
    rejected = false;
    try {
      await call(attempt());
    } on FormatException {
      rejected = true;
    }
    check(rejected && count == untrustedCount);
    var allowedChecks = 0;
    final afterAttempt = attempt();
    final beforeAfter = count;
    rejected = false;
    try {
      await HttpOverrides.runWithHttpOverrides(
        () => call(afterAttempt, auth: () => ++allowedChecks < 5),
        TrustedOverrides(trust),
      );
    } on FormatException {
      rejected = true;
    }
    check(rejected && !afterAttempt.isPending && count == beforeAfter + 1);
    mode = 'ok';
    final stopped = attempt();
    stopAttempt = stopped;
    final beforeStop = count;
    rejected = false;
    try {
      await HttpOverrides.runWithHttpOverrides(
        () => call(stopped),
        TrustedOverrides(trust),
      );
    } on FormatException {
      rejected = true;
    }
    check(rejected && !stopped.isPending && count == beforeStop + 1);
    stopAttempt = null;
    final closed = attempt()..close();
    rejected = false;
    try {
      await HttpOverrides.runWithHttpOverrides(
        () => call(closed),
        TrustedOverrides(trust),
      );
    } on FormatException {
      rejected = true;
    }
    check(rejected);
    print('PASS $checks transport checks');
  } finally {
    await server?.close(force: true);
    await dir.delete(recursive: true);
  }
}
