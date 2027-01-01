import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/startup_identity_guard.dart';

void main() {
  const defaults = <String, Object>{
    'adaptive_tracking': true,
    'sync_mode': 'instant',
    'sync_batch_size': 25,
  };
  late Map<String, Object?> store;
  late List<String> writes;
  setUp(() {
    store = {
      'id': 'existing',
      'url': 'https://example.invalid/',
      'distance': 57,
      'adaptive_tracking': false,
      'sync_mode': 'batch',
      'sync_batch_size': null,
    };
    writes = [];
  });

  Future<void> initialize({
    Future<Map<String, Object?>> Function()? read,
    Future<void> Function(String, Object)? write,
  }) => initializeMissingUpgradeDefaults(
    defaults: defaults,
    readPersisted: read ?? () async => Map.of(store),
    write: write ?? (key, value) async {
      writes.add(key);
      store[key] = value;
    },
  );

  test('only missing values are filled; nondefault settings preserved', () async {
    await initialize();
    expect(writes, ['sync_batch_size']);
    expect(store['adaptive_tracking'], false);
    expect(store['sync_mode'], 'batch');
    expect(store['distance'], 57);
    expect(store['sync_batch_size'], 25);
    await initialize();
    expect(writes, ['sync_batch_size']);
  });

  test('wrong type in later setting blocks every write', () async {
    store['adaptive_tracking'] = null;
    store['sync_batch_size'] = '25';
    await expectLater(initialize(), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
    expect(store['adaptive_tracking'], isNull);
    expect(store['sync_batch_size'], '25');
  });

  test('missing snapshot key blocks writes', () async {
    store.remove('sync_batch_size');
    await expectLater(initialize(), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
  });

  test('concurrent nondefault setting observed before write is preserved', () async {
    var reads = 0;
    await expectLater(initialize(read: () async {
      if (++reads == 2) store['sync_batch_size'] = 80;
      return Map.of(store);
    }), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
    expect(store['sync_batch_size'], 80);
  });

  test('identity change observed before write holds', () async {
    var reads = 0;
    await expectLater(initialize(read: () async {
      if (++reads == 2) store['id'] = 'another';
      return Map.of(store);
    }), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
  });

  test('missing readback prevents continuing startup', () async {
    await expectLater(initialize(write: (key, value) async {
      writes.add(key);
    }), throwsA(isA<StartupIdentityHold>()));
    expect(store['sync_batch_size'], isNull);
  });

  test('partial valid defaults remain safe to retry', () async {
    store['adaptive_tracking'] = null;
    await expectLater(initialize(write: (key, value) async {
      if (key == 'sync_batch_size') throw StateError('write failed');
      store[key] = value;
    }), throwsA(isA<StartupIdentityHold>()));
    expect(store['adaptive_tracking'], true);
    expect(store['sync_batch_size'], isNull);
    await initialize();
    expect(writes, ['sync_batch_size']);
    expect(store['sync_batch_size'], 25);
  });
}
