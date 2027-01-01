/// Strict manifest for the official, opt-in ZalGps beta update channel.
/// This is metadata only; it does not authorize installation.
class UpdateManifest {
  const UpdateManifest._(this.version, this.build, this.apk, this.sha256, this.size);

  static const repository = 'vietkeynet/ZalGPS-releases';
  static const certificate = '0f327ff3caab557d0e15f32ef8b33e327ec25fa6c4f953c8d5b6c838fbe6fd18';
  final String version;
  final int build;
  final Uri apk;
  final String sha256;
  final int size;

  static UpdateManifest parse(Object? value) {
    if (value is! Map<String, dynamic>) throw const FormatException('Invalid update metadata');
    final version = value['version'];
    final build = value['versionCode'];
    final hash = value['sha256'];
    final size = value['size'];
    if (value['schema'] != 1 ||
        value['applicationId'] != 'net.go7s.zalgps' ||
        value['certificateSha256'] != certificate ||
        version is! String || !RegExp(r'^\d+\.\d+\.\d+-beta\.\d+$').hasMatch(version) ||
        build is! int || build <= 0 || build > 2100000000 ||
        hash is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
        size is! int || size <= 0 || size > 200 * 1024 * 1024) {
      throw const FormatException('Invalid update metadata');
    }
    final expected = 'https://github.com/$repository/releases/download/v$version/zalgps-$version.apk';
    if (value['apkUrl'] != expected) throw const FormatException('Untrusted APK URL');
    return UpdateManifest._(version, build, Uri.parse(expected), hash, size);
  }

  bool isNewerThan(int currentBuild) => build > currentBuild;
}
