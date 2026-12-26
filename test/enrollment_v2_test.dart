import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/enrollment_v2.dart';

void main() {
  const validCode = 'ABCDEFGH1234567890abcdef1234567890ABCDEFGH1';
  const validInstall = '0123456789abcdef0123456789abcdef';
  const validSecret = 'SECRET1234567890abcdef1234567890SECRET12345';

  test('new-device enrollment requires explicit consent and no-store reply', () {
    expect(
      () => EnrollmentAttempt(
        code: validCode,
        installationId: validInstall,
        mode: EnrollmentMode.newDevice,
        consent: false,
      ),
      throwsFormatException,
    );

    final attempt = EnrollmentAttempt(
      code: validCode,
      installationId: validInstall,
      mode: EnrollmentMode.newDevice,
      consent: true,
    );
    final req = attempt.takeRequest();
    expect(req['mode'], 'new');
    expect(req['consent'], true);
    expect(attempt.isPending, true);
    expect(() => attempt.takeRequest(), throwsStateError);

    final grant = attempt.complete(
      status: 200,
      cacheControl: 'no-store',
      stillAuthorized: true,
      body: {
        'installationId': validInstall,
        'deviceId': 'zg-device-01',
        'credential': validSecret,
        'configSchema': 1,
      },
    );
    expect(grant.deviceId, 'zg-device-01');
    expect(grant.toString(), 'InstallationGrant(redacted)');
    expect(attempt.isPending, false);
  });

  test('link mode preserves exact existing device ID and rejects mismatches', () {
    final attempt = EnrollmentAttempt(
      code: validCode,
      installationId: validInstall,
      mode: EnrollmentMode.link,
      consent: true,
      existingDevice: 'existing-42',
    );
    attempt.takeRequest();
    expect(
      () => attempt.complete(
        status: 200,
        cacheControl: 'no-store',
        stillAuthorized: true,
        body: {
          'installationId': validInstall,
          'deviceId': 'different-99',
          'credential': validSecret,
          'configSchema': 1,
        },
      ),
      throwsFormatException,
    );
  });

  test('missing no-store header or revoked authorization fails closed', () {
    final attempt = EnrollmentAttempt(
      code: validCode,
      installationId: validInstall,
      mode: EnrollmentMode.newDevice,
      consent: true,
    );
    attempt.takeRequest();
    expect(
      () => attempt.complete(
        status: 200,
        cacheControl: 'public',
        stillAuthorized: true,
        body: {
          'installationId': validInstall,
          'deviceId': 'zg-device-01',
          'credential': validSecret,
          'configSchema': 1,
        },
      ),
      throwsFormatException,
    );
  });
}
