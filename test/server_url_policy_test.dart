import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/server_url_policy.dart';

void main() {
  final accepted = [
    'https://gps.go7s.net/',
    'https://example.org:8443/api',
    'https://192.0.2.10:443/path',
    'https://[2001:db8::1]/',
    'HTTPS://example.org/',
    'https://example.org/path?q=1',
    'https://example.org:65535/',
    'https://example.org:1/',
    'https://example.org/a%20b',
  ];
  final rejected = [
    '',
    'http://example.org/',
    'ftp://example.org/',
    '//example.org/',
    'https:///path',
    'https://user:password@example.org/',
    'https://@example.org/',
    'https://example.org/#fragment',
    ' https://example.org/',
    'https://example.org/ ',
    'https://example.org/\n',
    'https://example.org:0/',
    'https://example.org:65536/',
    'https://example.org:bad/',
    'https://example.org\\evil',
    'https://',
    'https://example.org:/',
    'https://%40example.org/',
    'https://example.org:+443/',
    'https://example.org%2f/',
    'https://[::1]junk/',
    'https://example.org/#',
  ];
  for (var i = 0; i < accepted.length; i++) {
    test('valid HTTPS URL case $i', () {
      expect(ServerUrlPolicy.accepts(accepted[i]), isTrue);
      expect(() => ServerUrlPolicy.requireSecure(accepted[i]), returnsNormally);
    });
  }
  for (var i = 0; i < rejected.length; i++) {
    test('invalid URL case $i rejected', () {
      expect(ServerUrlPolicy.accepts(rejected[i]), isFalse);
      expect(
        () => ServerUrlPolicy.requireSecure(rejected[i]),
        throwsFormatException,
      );
    });
  }
}
