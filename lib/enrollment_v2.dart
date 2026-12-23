import 'activation_code.dart';

/// CTRL-01 wire contract only. No storage, GPS configuration or network I/O.
enum EnrollmentMode { newDevice, link }

/// Installation-scoped control credential. Never use as an ingest token.
final class InstallationGrant {
  final String deviceId;
  final String credential;
  const InstallationGrant._(this.deviceId, this.credential);

  @override
  String toString() => 'InstallationGrant(redacted)';
}

/// One attempt per explicit confirmation. A lost response needs recovery.
final class EnrollmentAttempt {
  static const path = '/v2/client/enroll';
  static final _installation = RegExp(r'^[0-9a-f]{32}$');
  static final _device = RegExp(r'^[A-Za-z0-9_.:-]{1,128}$');
  final String _installationId;
  final String? _expectedDevice;
  String? _code;
  bool _pending = false;
  bool get isPending => _pending;

  EnrollmentAttempt({
    required String code,
    required String installationId,
    required EnrollmentMode mode,
    required bool consent,
    String? existingDevice,
  }) : _installationId = installationId,
       _expectedDevice = existingDevice,
       _code = code {
    if (!consent ||
        ActivationCode.parse(code) == null ||
        !_installation.hasMatch(installationId) ||
        (mode == EnrollmentMode.link) != (existingDevice != null) ||
        (existingDevice != null && !_device.hasMatch(existingDevice))) {
      throw const FormatException('Invalid enrollment intent');
    }
  }

  /// Do not log or persist the returned request body.
  Map<String, Object> takeRequest() {
    final code = _code;
    if (code == null) throw StateError('Enrollment attempt closed');
    _code = null;
    _pending = true;
    return {
      'activationCode': code,
      'installationId': _installationId,
      'consent': true,
      'mode': _expectedDevice == null ? 'new' : 'link',
    };
  }

  /// Call on Stop, withdrawal of consent, timeout or ambiguous transport failure.
  void close() {
    _code = null;
    _pending = false;
  }

  /// The caller must recheck consent and identity under the configuration lock.
  /// A rejected reply cannot be retried against this attempt.
  InstallationGrant complete({
    required int status,
    required String? cacheControl,
    required Object? body,
    required bool stillAuthorized,
  }) {
    final pending = _pending;
    close();
    const rejected = FormatException('Enrollment unavailable');
    if (!pending ||
        !stillAuthorized ||
        status != 200 ||
        cacheControl?.trim().toLowerCase() != 'no-store' ||
        body is! Map<String, dynamic> ||
        body.length != 4 ||
        body['installationId'] != _installationId ||
        body['configSchema'] is! int ||
        body['configSchema'] != 1) {
      throw rejected;
    }
    final id = body['deviceId'];
    final secret = body['credential'];
    if (id is! String ||
        !_device.hasMatch(id) ||
        (_expectedDevice != null && id != _expectedDevice) ||
        secret is! String ||
        ActivationCode.parse(secret) == null) {
      throw rejected;
    }
    return InstallationGrant._(id, secret);
  }
}
