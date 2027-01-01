import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/legacy_integer_migration.dart';
import 'package:traccar_client/startup_identity_guard.dart';

void main() {
  const keys = {'distance', 'interval', 'heartbeat'};
  late Map<String, Object?> store;
  late List<String> writes;

  setUp(() {
    store = {
      'id': 'existing',
      'url': 'https://example.invalid/',
      'distance': '57',
      'interval': 30,
      'heartbeat': '0',
    };
    writes = [];
  });

  Future<void> migrate({
    Future<Map<String, Object?>> Function()? read,
    Future<void> Function(String, int)? write,
  }) => normalizeLegacyIntegers(
    keys: keys,
    readPersisted: read ?? () async => Map.of(store),
    write: write ?? (key, value) async {
      writes.add(key);
      store[key] = value;
    },
  );

  test('valid decimal strings including zero retain their values', () async {
    await migrate();
    expect(store['distance'], 57);
    expect(store['interval'], 30);
    expect(store['heartbeat'], 0);
    expect(writes, ['distance', 'heartbeat']);
    expect(store['id'], 'existing');
  });

  test('malformed later field prevents every write', () async {
    for (final invalid in <Object>['not-a-number', '', '1.5', true,
      '9223372036854775808']) {
      store['heartbeat'] = invalid;
      await expectLater(migrate(), throwsA(isA<StartupIdentityHold>()));
      expect(writes, isEmpty);
      expect(store['distance'], '57');
      expect(store['heartbeat'], invalid);
    }
  });

  test('missing value remains absent and existing integer is not rewritten', () async {
    store['distance'] = null;
    store['heartbeat'] = 0;
    await migrate();
    expect(writes, isEmpty);
    expect(store['distance'], isNull);
  });

  test('missing snapshot key is rejected rather than defaulted', () async {
    store.remove('heartbeat');
    await expectLater(migrate(), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
  });

  test('failed persisted write holds and leaves later value unchanged', () async {
    await expectLater(migrate(write: (key, value) async {
      writes.add(key);
    }), throwsA(isA<StartupIdentityHold>()));
    expect(writes, ['distance']);
    expect(store['heartbeat'], '0');
  });

  test('readback type mismatch holds even with numerically equal value', () async {
    await expectLater(migrate(write: (key, value) async {
      store[key] = value.toDouble();
    }), throwsA(isA<StartupIdentityHold>()));
    expect(store['heartbeat'], '0');
  });

  test('observed identity change before write holds without overwriting', () async {
    var reads = 0;
    await expectLater(migrate(read: () async {
      if (++reads == 2) store['id'] = 'changed';
      return Map.of(store);
    }), throwsA(isA<StartupIdentityHold>()));
    expect(writes, isEmpty);
    expect(store['distance'], '57');
  });

  test('successful partial normalization is retryable without defaults', () async {
    await expectLater(migrate(write: (key, value) async {
      if (key == 'heartbeat') throw StateError('write failed');
      store[key] = value;
    }), throwsA(isA<StartupIdentityHold>()));
    expect(store['distance'], 57);
    expect(store['heartbeat'], '0');
    await migrate();
    expect(writes, ['heartbeat']);
    expect(store['heartbeat'], 0);
  });
}
