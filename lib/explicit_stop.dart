/// Outcome of a user-requested Stop. Auxiliary storage failure must not
/// prevent dispatch of native Stop, and watchdog cleanup must be attempted
/// even when native Stop fails.
enum ExplicitStopOutcome { stopped, cleanupIncomplete, nativeUnconfirmed }

Future<bool> _attempt(Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (_) {
    return false;
  }
}

/// Confirm the persisted command opt-out, not just a successful cache write.
/// A failed readback is auxiliary cleanup failure, never a reason to skip Stop.
Future<void> disableCommandsVerified({
  required Future<void> Function() writeDisabled,
  required Future<Object?> Function() readPersisted,
}) async {
  await writeDisabled();
  if (await readPersisted() != false) {
    throw StateError('Location command opt-out not confirmed');
  }
}

Future<ExplicitStopOutcome> executeExplicitStop({
  required Future<void> Function() stopNative,
  required Future<void> Function() disableCommands,
  required Future<void> Function() cancelWatchdog,
}) async {
  // Dispatch native Stop first. Do not wait for preference I/O.
  final native = _attempt(stopNative);
  final preferences = _attempt(disableCommands);
  // Cancel after native completion even if native Stop was unsuccessful.
  final watchdog = native.then((_) => _attempt(cancelWatchdog));
  // Retain ownership until all dispatched operations settle, so a late
  // preference write or cancellation cannot race a subsequent Start.
  final results = await Future.wait([native, preferences, watchdog]);
  if (!results[0]) return ExplicitStopOutcome.nativeUnconfirmed;
  if (!results[1] || !results[2]) return ExplicitStopOutcome.cleanupIncomplete;
  return ExplicitStopOutcome.stopped;
}
