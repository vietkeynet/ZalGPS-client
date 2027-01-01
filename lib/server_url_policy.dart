/// Shared policy for newly configured ingestion URLs. Existing stored values
/// are not silently rewritten; migration and tracking gates are separate.
class ServerUrlPolicy {
  static bool accepts(String value) {
    if (value.isEmpty ||
        value.codeUnits.any((c) => c <= 32 || c == 127 || c == 92)) {
      return false;
    }
    final authority = RegExp(
      r'^https://([^/?#]+)',
      caseSensitive: false,
    ).firstMatch(value)?.group(1);
    if (authority == null ||
        authority.contains('@') ||
        authority.contains('%')) {
      return false;
    }
    // Validate the raw port before Uri normalizes it.
    final String hostPort;
    if (authority.startsWith('[')) {
      final end = authority.indexOf(']');
      if (end <= 1) return false;
      hostPort = authority.substring(end + 1);
    } else {
      final colon = authority.indexOf(':');
      if (colon == 0 || colon != authority.lastIndexOf(':')) return false;
      hostPort = colon < 0 ? '' : authority.substring(colon);
    }
    if (hostPort.isNotEmpty) {
      if (!RegExp(r'^:[0-9]+$').hasMatch(hostPort)) return false;
      final port = int.tryParse(hostPort.substring(1));
      if (port == null || port < 1 || port > 65535) return false;
    }
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        !uri.authority.contains('@') &&
        !uri.hasFragment &&
        uri.port > 0 &&
        uri.port <= 65535;
  }

  static void requireSecure(String value) {
    if (!accepts(value)) {
      throw const FormatException('Invalid HTTPS server URL');
    }
  }
}
