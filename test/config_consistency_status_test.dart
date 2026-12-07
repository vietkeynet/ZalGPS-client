import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:traccar_client/config_consistency_status.dart';
import 'package:traccar_client/configuration_write_gate.dart';

void main() {
  const local = <String, Object?>{
    'accuracy': 'highest', 'distance': 25, 'interval': 30, 'heartbeat': 0,
    'adaptive_tracking': true, 'sync_mode': 'instant', 'sync_batch_size': 25,
    'sync_batch_interval': 60, 'heartbeat_max_age': 300,
  };

  test('all nine observed values match including legacy local settings', () {
    expect(ConfigConsistencyStatus.compare(local, local),
        ConfigConsistencyStatus.matched);
  });

  test('different configured values are visible, not normalized away', () {
    expect(ConfigConsistencyStatus.compare(local, {...local, 'interval': 60}),
        ConfigConsistencyStatus.different);
    expect(ConfigConsistencyStatus.compare(local, {...local, 'heartbeat': 60}),
        ConfigConsistencyStatus.different);
  });

  test('missing or malformed observations are unknown, not healthy', () {
    expect(ConfigConsistencyStatus.compare(null, local),
        ConfigConsistencyStatus.unknown);
    expect(ConfigConsistencyStatus.compare(local, null),
        ConfigConsistencyStatus.unknown);
    for (final key in local.keys) {
      expect(ConfigConsistencyStatus.compare({...local}..remove(key), local),
          ConfigConsistencyStatus.unknown);
    }
    expect(ConfigConsistencyStatus.compare({...local, 'interval': 30.0}, local),
        ConfigConsistencyStatus.unknown);
  });

  test('stable read-only observations match', () async {
    final gate = ConfigurationWriteGate();
    var reads = 0;
    expect(await ConfigConsistencyStatus.observe(
      gate: gate,
      readLocal: () async { reads++; return local; },
      readSdk: () async => local,
    ), ConfigConsistencyStatus.matched);
    expect(reads, 2);
  });

  test('local timeout returns unknown without querying the SDK', () async {
    final pending = Completer<Map<String, Object?>>();
    expect(await ConfigConsistencyStatus.observe(
      gate: ConfigurationWriteGate(),
      readLocal: () => pending.future,
      readSdk: () async => fail('unexpected SDK read'),
      timeout: const Duration(milliseconds: 20),
    ), ConfigConsistencyStatus.unknown);
    pending.complete(local);
  });

  test('SDK timeout stops observation before second local read', () async {
    final pending = Completer<Map<String, Object?>>();
    var reads = 0;
    expect(await ConfigConsistencyStatus.observe(
      gate: ConfigurationWriteGate(),
      readLocal: () async { reads++; return local; },
      readSdk: () => pending.future,
      timeout: const Duration(milliseconds: 20),
    ), ConfigConsistencyStatus.unknown);
    pending.complete(local);
    expect(reads, 1);
  });

  test('stop epoch change during native read invalidates observation', () async {
    final gate = ConfigurationWriteGate();
    var reads = 0;
    expect(await ConfigConsistencyStatus.observe(
      gate: gate,
      readLocal: () async { reads++; return local; },
      readSdk: () async {
        await gate.runStop(() async {});
        return local;
      },
    ), ConfigConsistencyStatus.unknown);
    expect(reads, 1);
  });

  test('second local read timeout cannot report matched', () async {
    final pending = Completer<Map<String, Object?>>();
    var reads = 0;
    expect(await ConfigConsistencyStatus.observe(
      gate: ConfigurationWriteGate(),
      readLocal: () async {
        if (++reads == 1) return local;
        return pending.future;
      },
      readSdk: () async => local,
      timeout: const Duration(milliseconds: 20),
    ), ConfigConsistencyStatus.unknown);
    pending.complete(local);
  });
}
