import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/startup_identity_guard.dart';

void main() {
  const defaults = <String, Object>{
    'url': 'https://example.invalid/',
    'interval': 30,
    'location_commands_allowed': false,
    'adaptive_tracking': true,
    'sync_batch_size': 25,
  };
  late Map<String, Object?> persisted;
  late List<String> writes;

  setUp(() {
    persisted = {};
    writes = [];
  });

  Future<void> initialize({
    Future<void> Function(String, Object)? write,
    Future<Map<String, Object?>> Function()? read,
  }) => initializeFreshIdentity(
    defaults: defaults,
    idKey: 'id',
    newId: '12345678',
    write: write ?? (key, value) async {
      writes.add(key);
      persisted[key] = value;
    },
    readPersisted: read ?? () async => Map.of(persisted),
  );

  test('all defaults including reliability settings are confirmed before ID', () async {
    await initialize();
    expect(writes, [...defaults.keys, 'id']);
    expect(persisted, {...defaults, 'id': '12345678'});
  });

  test('silent missing or wrong-type write never commits ID', () async {
    for (final bad in <Object?>[null, true, 30.0, 31]) {
      persisted.clear();
      writes.clear();
      await expectLater(initialize(write: (key, value) async {
        writes.add(key);
        persisted[key] = key == 'interval' ? bad : value;
      }), throwsA(isA<StartupIdentityHold>()));
      expect(writes, isNot(contains('id')));
    }
  });

  test('existing data observed before writing is never overwritten', () async {
    persisted['url'] = 'https://existing.invalid/';
    await expectLater(initialize(), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
    expect(persisted['url'], 'https://existing.invalid/');
  });

  test('concurrent ID observed during staging is not replaced', () async {
    await expectLater(initialize(write: (key, value) async {
      writes.add(key);
      persisted[key] = value;
      if (key == 'sync_batch_size') persisted['id'] = 'other';
    }), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isNot(contains('id')));
    expect(persisted['id'], 'other');
  });

  test('readback failure or partial write is held, not auto repaired', () async {
    await expectLater(initialize(write: (key, value) async {
      if (key == 'interval') throw StateError('fixture failure');
      persisted[key] = value;
    }), throwsA(isA<StartupIdentityHold>()));
    expect(persisted.containsKey('id'), isFalse);
    expect(persisted.containsKey('url'), isTrue);
    await expectLater(initialize(), throwsA(isA<StartupIdentityHold>()));
    await expectLater(initialize(read: () async {
      throw StateError('fixture read failure');
    }), throwsA(isA<StartupIdentityHold>()));
  });

  test('post-commit readback validates all defaults again', () async {
    await expectLater(initialize(write: (key, value) async {
      persisted[key] = value;
      if (key == 'id') persisted['adaptive_tracking'] = false;
    }), throwsA(isA<StartupIdentityHold>()));
  });
}
