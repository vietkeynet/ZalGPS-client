import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/startup_configuration_gate.dart';
import 'package:traccar_client/startup_identity_guard.dart';

void main() {
  test('only absent identity and configuration qualify as fresh', () {
    expect(classifyStartupIdentity(
      id: null, url: null, hasPriorConfiguration: false,
    ), StartupIdentity.fresh);
    expect(classifyStartupIdentity(
      id: 'existing-id', url: 'https://example.invalid/',
      hasPriorConfiguration: true,
    ), StartupIdentity.existing);
    expect(classifyStartupIdentity(
      id: 'legacy-id', url: 'http://legacy.invalid/',
      hasPriorConfiguration: false,
    ), StartupIdentity.existing);
  });

  test('partial, blank, wrong-type or absent prior identity is held', () {
    for (final pair in <List<Object?>>[
      [null, 'https://example.invalid/'], ['existing-id', null],
      ['', 'https://example.invalid/'], ['   ', 'https://example.invalid/'],
      ['existing-id', ''], ['existing-id', '   '],
      [123, 'https://example.invalid/'], ['existing-id', false],
      [null, null],
    ]) {
      expect(() => classifyStartupIdentity(
        id: pair[0], url: pair[1], hasPriorConfiguration: true,
      ), throwsA(isA<StartupIdentityHold>()));
    }
    expect(() => classifyStartupIdentity(
      id: '', url: null, hasPriorConfiguration: false,
    ), throwsA(isA<StartupIdentityHold>()));
  });

  test('partial identity hold prevents SDK initialization', () async {
    var sdkWrites = 0;
    await expectLater(initializeStartupConfiguration(
      requireClear: () async {},
      initializePreferences: () async {
        classifyStartupIdentity(
          id: null, url: 'https://example.invalid/',
          hasPriorConfiguration: true,
        );
      },
      initializeSdk: () async { sdkWrites++; },
    ), throwsA(isA<StartupIdentityHold>()));
    expect(sdkWrites, 0);
  });
}
