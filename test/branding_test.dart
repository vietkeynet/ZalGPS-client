import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ZalGps branding is wired into app surfaces', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final strings = File('android/app/src/main/res/values/strings.xml')
        .readAsStringSync();
    final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
    final mainScreen = File('lib/main_screen.dart').readAsStringSync();
    expect(manifest, contains('android:label="@string/app_name"'));
    expect(strings, contains('<string name="app_name">ZalGps</string>'));
    expect(infoPlist, contains('<string>ZalGps</string>'));
    expect(mainScreen, contains("title: const Text('ZalGps')"));
  });

  test('ZalGps launcher artwork is wired, not legacy vector', () {
    final res = 'android/app/src/main/res';
    expect(File('assets/branding/zalgps_icon.svg').existsSync(), isTrue);
    expect(File('assets/branding/zalgps_foreground.svg').existsSync(), isTrue);
    expect(File('tool/generate_branding.py').existsSync(), isTrue);
    expect(
      File('$res/drawable/ic_launcher_foreground.xml').existsSync(),
      isFalse,
    );
    for (final api in [26, 33]) {
      final xml = File('$res/mipmap-anydpi-v$api/ic_launcher.xml')
          .readAsStringSync();
      expect(xml, contains('@drawable/zalgps_launcher_foreground'));
      expect(xml, contains('@color/zalgps_launcher_background'));
      if (api == 33)
        expect(xml, contains('@drawable/zalgps_launcher_monochrome'));
    }
    final colors = File('$res/values/zalgps_launcher_colors.xml')
        .readAsStringSync();
    expect(colors, contains('#071F5A'));
  });

  void verifyPng(String path, int size, int colorType) {
    final bytes = File(path).readAsBytesSync();
    expect(bytes.take(8).toList(), [
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ], reason: path);
    final data = ByteData.sublistView(bytes);
    expect(data.getUint32(16), size, reason: path);
    expect(data.getUint32(20), size, reason: path);
    expect(bytes[25], colorType, reason: path);
  }

  test('Android launcher resources have expected sizes and alpha', () {
    const res = 'android/app/src/main/res';
    const sizes = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in sizes.entries) {
      verifyPng('$res/mipmap-${entry.key}/ic_launcher.png', entry.value, 2);
    }
    for (final layer in ['foreground', 'monochrome']) {
      verifyPng('$res/drawable-nodpi/zalgps_launcher_$layer.png', 432, 6);
    }
  });

  test('iOS every declared app icon exists, is square and opaque', () {
    const root = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final catalog = jsonDecode(
      File('$root/Contents.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final images = catalog['images'] as List<dynamic>;
    expect(images, isNotEmpty);
    for (final entry in images) {
      verifyPng(
        '$root/${entry['filename']}',
        int.parse(entry['expected-size'] as String),
        2,
      );
    }
  });
}
