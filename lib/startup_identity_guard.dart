/// Partial identity is not a fresh installation. Do not replace any existing
/// device identity, endpoint, or configuration just because one key is absent.
class StartupIdentityHold implements Exception {
  const StartupIdentityHold();
}

enum StartupIdentity { fresh, existing }

StartupIdentity classifyStartupIdentity({
  required Object? id,
  required Object? url,
  required bool hasPriorConfiguration,
}) {
  if (id is String && id.trim().isNotEmpty &&
      url is String && url.trim().isNotEmpty) {
    return StartupIdentity.existing;
  }
  if (id == null && url == null && !hasPriorConfiguration) {
    return StartupIdentity.fresh;
  }
  throw const StartupIdentityHold();
}

/// Fresh-install defaults must be observed in the backing store before the
/// new ID is committed. A failed write/readback holds startup, not repairs it.
/// This is not an atomic transaction or a cross-process lock.
Future<void> initializeFreshIdentity({
  required Map<String, Object> defaults,
  required String idKey,
  required String newId,
  required Future<void> Function(String key, Object value) write,
  required Future<Map<String, Object?>> Function() readPersisted,
}) async {
  bool matches(Map<String, Object?> observed, Map<String, Object> expected) =>
      expected.entries.every((entry) {
        final actual = observed[entry.key];
        return actual != null &&
            actual.runtimeType == entry.value.runtimeType &&
            actual == entry.value;
      });

  try {
    if (defaults.containsKey(idKey) || newId.trim().isEmpty) {
      throw const StartupIdentityHold();
    }
    final before = await readPersisted();
    if (before[idKey] != null ||
        defaults.keys.any((key) => before[key] != null)) {
      throw const StartupIdentityHold();
    }
    for (final entry in defaults.entries) {
      await write(entry.key, entry.value);
    }
    final staged = await readPersisted();
    if (staged[idKey] != null || !matches(staged, defaults)) {
      throw const StartupIdentityHold();
    }
    await write(idKey, newId);
    final committed = await readPersisted();
    if (!matches(committed, {...defaults, idKey: newId})) {
      throw const StartupIdentityHold();
    }
  } catch (_) {
    throw const StartupIdentityHold();
  }
}

/// Fill only absent upgrade settings. Existing values must have their
/// expected types, and every persisted snapshot must remain consistent.
/// Valid nondefault values are preserved; this is not a transaction.
Future<void> initializeMissingUpgradeDefaults({
  required Map<String, Object> defaults,
  required Future<void> Function(String key, Object value) write,
  required Future<Map<String, Object?>> Function() readPersisted,
}) async {
  bool matches(Map<String, Object?> actual, Map<String, Object?> expected) =>
      actual.length == expected.length &&
      expected.entries.every((entry) =>
          actual.containsKey(entry.key) &&
          actual[entry.key].runtimeType == entry.value.runtimeType &&
          actual[entry.key] == entry.value);
  try {
    final expected = Map<String, Object?>.of(await readPersisted());
    final missing = <String, Object>{};
    for (final entry in defaults.entries) {
      if (!expected.containsKey(entry.key)) {
        throw const StartupIdentityHold();
      }
      final actual = expected[entry.key];
      if (actual == null) {
        missing[entry.key] = entry.value;
      } else if (actual.runtimeType != entry.value.runtimeType) {
        throw const StartupIdentityHold();
      }
    }
    for (final entry in missing.entries) {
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
