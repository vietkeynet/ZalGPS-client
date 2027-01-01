import '../lib/server_url_policy.dart';

void main() {
  final accepted = [
    'https://gps.go7s.net/',
    'https://example.org:8443/api',
    'https://192.0.2.10:443/path',
    'https://[2001:db8::1]/',
    'HTTPS://example.org/',
    'https://example.org/path?q=1',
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
  ];
  for (final value in accepted) {
    if (!ServerUrlPolicy.accepts(value))
      throw StateError('Expected accepted: $value');
    ServerUrlPolicy.requireSecure(value);
  }
  for (final value in rejected) {
    if (ServerUrlPolicy.accepts(value))
      throw StateError('Expected rejected: index ${rejected.indexOf(value)}');
    var rejectedByGuard = false;
    try {
      ServerUrlPolicy.requireSecure(value);
    } on FormatException {
      rejectedByGuard = true;
    }
    if (!rejectedByGuard) throw StateError('Guard failed');
  }
  print(
    'URL_POLICY_PASS accepted=${accepted.length} rejected=${rejected.length}',
  );
}
