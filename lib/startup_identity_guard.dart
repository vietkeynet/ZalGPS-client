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
