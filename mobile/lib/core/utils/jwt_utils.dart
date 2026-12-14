import 'dart:convert';

/// Decodes a JWT's payload without verifying its signature.
/// This is for UI display purposes only (e.g. showing the current role) —
/// actual authorization still happens server-side via requireAuth/requireRole.
/// Never trust this for anything security-sensitive.
Map<String, dynamic>? decodeJwtPayload(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    var payload = parts[1];
    // JWT base64url is not padded; Dart's base64 decoder requires padding.
    payload = base64Url.normalize(payload);

    final decoded = utf8.decode(base64Url.decode(payload));
    return jsonDecode(decoded) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

/// Convenience wrapper: pulls just the role out of an access token.
String? decodeRoleFromToken(String token) {
  final payload = decodeJwtPayload(token);
  return payload?['role'] as String?;
}
