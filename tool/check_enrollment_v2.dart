// Standalone synthetic contract checks. No live activation or device access.
import 'dart:convert';
import 'dart:io';

import 'package:traccar_client/enrollment_v2.dart';

final installation = 'a' * 32;
final code = 'x' * 43;
final response = <String, dynamic>{
  'installationId': installation,
  'deviceId': 'test-device',
  'credential': 'y' * 43,
  'configSchema': 1,
};

EnrollmentAttempt create({
  bool consent = true,
  String? id,
  String? existing,
  String? activation,
  bool link = false,
}) => EnrollmentAttempt(
  code: activation ?? code,
  installationId: id ?? installation,
  consent: consent,
  mode: link ? EnrollmentMode.link : EnrollmentMode.newDevice,
  existingDevice: existing,
);

InstallationGrant finish(
  EnrollmentAttempt attempt, {
  Object? payload,
  int status = 200,
  bool authorized = true,
  String? cache = 'no-store',
}) => attempt.complete(
  status: status,
  cacheControl: cache,
  body: payload ?? response,
  stillAuthorized: authorized,
);

int count = 0;
void check(bool value) {
  if (!value) throw StateError('Unexpected contract result at check $count');
  count++;
}

void reject(void Function() run) {
  try {
    run();
  } on FormatException {
    count++;
    return;
  } on StateError {
    count++;
    return;
  }
  throw StateError('Accepted invalid enrollment at check $count');
}

void main(List<String> args) {
  if (args.length == 1 && args.single == '--synthetic-json') {
    stdout.writeln(
      jsonEncode({
        'path': EnrollmentAttempt.path,
        'requests': [
          create().takeRequest(),
          create(link: true, existing: 'test-device').takeRequest(),
        ],
        'response': response,
      }),
    );
    return;
  }
  reject(() => create(consent: false));
  reject(() => create(id: 'a' * 31));
  reject(() => create(id: 'A' * 32));
  reject(() => create(activation: 'x' * 42));
  reject(() => create(activation: 'https://example.invalid'));
  reject(() => create(link: true));
  reject(() => create(existing: 'test-device'));
  reject(() => create(link: true, existing: ' '));
  reject(() => finish(create()));
  for (final link in [true, false]) {
    final attempt = create(link: link, existing: link ? 'test-device' : null);
    final body = attempt.takeRequest();
    check(
      body.length == 4 &&
          body['consent'] == true &&
          body['mode'] == (link ? 'link' : 'new') &&
          body['installationId'] == installation &&
          body['activationCode'] == code,
    );
    reject(attempt.takeRequest);
    final grant = finish(attempt);
    check(
      grant.deviceId == 'test-device' &&
          grant.credential == response['credential'],
    );
    check(!grant.toString().contains(grant.credential));
    reject(() => finish(attempt));
  }
  final canceled =
      create()
        ..takeRequest()
        ..close();
  reject(() => finish(canceled));
  reject(canceled.takeRequest);
  final stopped = create()..takeRequest();
  reject(() => finish(stopped, authorized: false));
  reject(() => finish(stopped));
  for (final status in [201, 302, 400, 401, 403, 404, 409, 429, 503]) {
    reject(() => finish(create()..takeRequest(), status: status));
  }
  for (final cache in [null, 'public', 'no-cache', 'no-store, public']) {
    reject(() => finish(create()..takeRequest(), cache: cache));
  }
  for (final changes in <Map<String, dynamic>>[
    {'serverUrl': 'https://example.invalid/'},
    {'tracking': true},
    {'name': 'legacy'},
    {'deviceId': 'other'},
    {'deviceId': 3},
    {'installationId': 'b' * 32},
    {'configSchema': 1.0},
    {'configSchema': true},
    {'configSchema': 2},
    {'credential': null},
    {'credential': 'x' * 42},
    {'credential': '/' * 43},
  ]) {
    final attempt = create(link: true, existing: 'test-device')..takeRequest();
    reject(() => finish(attempt, payload: {...response, ...changes}));
    reject(() => finish(attempt));
  }
  stdout.writeln('PASS $count enrollment checks');
}
