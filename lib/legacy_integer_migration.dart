import 'startup_identity_guard.dart';

/// Normalize only representable decimal legacy integers. Validate the entire
/// snapshot before writing anything, and read back after every write.
/// Never replace malformed, missing or unexpected values with zero/defaults.
/// This is not an atomic transaction or a cross-process lock.
Future<void> normalizeLegacyIntegers({
  required Set<String> keys,
  required Future<Map<String, Object?>> Function() readPersisted,
  required Future<void> Function(String key, int value) write,
}) async {
  bool matches(Map<String, Object?> actual, Map<String, Object?> expected) =>
      actual.length == expected.length &&
      expected.entries.every((entry) =>
          actual.containsKey(entry.key) &&
          actual[entry.key].runtimeType == entry.value.runtimeType &&
          actual[entry.key] == entry.value);

  try {
    final expected = Map<String, Object?>.of(await readPersisted());
    final planned = <String, int>{};
    for (final key in keys) {
      if (!expected.containsKey(key)) {
        throw const StartupIdentityHold();
      }
      final raw = expected[key];
      if (raw == null || raw is int) continue;
      if (raw is! String) throw const StartupIdentityHold();
      final value = int.tryParse(raw, radix: 10);
      if (value == null) throw const StartupIdentityHold();
      planned[key] = value;
    }
    for (final entry in planned.entries) {
      if (!matches(await readPersisted(), expected)) {
        throw const StartupIdentityHold();
      }
      await write(entry.key, entry.value);
      expected[entry.key] = entry.value;
      if (!matches(await readPersisted(), expected)) {
        throw const StartupIdentityHold();
      }
    }
  } catch (_) {
    throw const StartupIdentityHold();
  }
}
