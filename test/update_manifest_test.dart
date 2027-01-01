import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/update_manifest.dart';

void main() {
  final valid = <String, dynamic>{
    'schema': 1,
    'applicationId': 'net.go7s.zalgps',
    'certificateSha256': UpdateManifest.certificate,
    'version': '1.0.0-beta.2',
    'versionCode': 2,
    'sha256': List.filled(64, 'a').join(),
    'size': 70000000,
    'apkUrl': 'https://github.com/vietkeynet/ZalGPS-releases/releases/download/v1.0.0-beta.2/zalgps-1.0.0-beta.2.apk',
  };
  test('accepts official metadata and compares Android build numbers', () {
    final manifest = UpdateManifest.parse(valid);
    expect(manifest.isNewerThan(1), isTrue);
    expect(manifest.isNewerThan(2), isFalse);
    expect(manifest.isNewerThan(3), isFalse);
  });
  test('rejects untrusted or malformed metadata', () {
    for (final change in <Map<String, dynamic>>[
      {'schema': 2}, {'version': '1.0.0'}, {'versionCode': '2'},
      {'versionCode': 0}, {'size': 999999999}, {'sha256': 'bad'},
      {'applicationId': 'other.app'}, {'applicationId': 'org.traccar.client'},
      {'certificateSha256': 'wrong'}, {'certificateSha256': '1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f'},
      {'apkUrl': 'https://example.org/app.apk'}, {'apkUrl': '${valid['apkUrl']}?redirect=1'},
    ]) {
      expect(() => UpdateManifest.parse({...valid, ...change}), throwsFormatException);
    }
  });
}
