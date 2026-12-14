import 'dart:io' show Platform, InternetAddress, InternetAddressType;

class ApiConfig {
  static String? localServerUrl;
  // flutter run --dart-define=API_BASE_URL=http://192.168.0.128:5000/api
  static const _override = String.fromEnvironment('API_BASE_URL');
  static const _live = String.fromEnvironment(
    'LIVE_API_BASE_URL',
    defaultValue: 'https://khet-khamar-demo-api.onrender.com/api',
  );
  static String get laptopBaseUrl =>
      _override.isNotEmpty && isLocalHost(Uri.parse(_override).host)
      ? _override.replaceFirst(RegExp(r'/+$'), '')
      : 'http://192.168.0.128:5000/api';
  static String? get liveBaseUrl {
    final value = _live.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.path == '/api' &&
            uri.userInfo.isEmpty &&
            !uri.hasQuery &&
            !uri.hasFragment
        ? value
        : null;
  }

  static bool isLocalHost(String host) {
    if (host == 'localhost' || host == '::1') return true;
    final address = InternetAddress.tryParse(host);
    if (address == null || address.type != InternetAddressType.IPv4) {
      return false;
    }
    final bytes = address.rawAddress;
    return bytes[0] == 127 ||
        bytes[0] == 10 ||
        (bytes[0] == 192 && bytes[1] == 168) ||
        (bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31);
  }

  static String get serverLabel =>
      isLocalHost(Uri.parse(baseUrl).host) ? 'Laptop server' : 'Live server';
  static String get baseUrl =>
      localServerUrl ??
      (_override.isNotEmpty
          ? _override.replaceFirst(RegExp(r'/+$'), '')
          : (Platform.isAndroid
                ? 'http://10.0.2.2:5000/api'
                : 'http://localhost:5000/api'));

  /// Rebase local upload URLs, including legacy emulator links. Keep external hosts.
  static String imageUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return value;
    final host = uri.host;
    final localHost = host.isEmpty || isLocalHost(host);
    if (uri.path.startsWith('/uploads/') && localHost) {
      return Uri.parse(baseUrl)
          .resolveUri(
            Uri(path: uri.path, query: uri.hasQuery ? uri.query : null),
          )
          .toString();
    }
    return value;
  }
}
