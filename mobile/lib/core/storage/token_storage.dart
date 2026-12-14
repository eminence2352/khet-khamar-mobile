import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  static Future<void> saveAccessToken(String accessToken) async {
    await _storage.write(key: _accessKey, value: accessToken);
  }

  static Future<String?> getAccessToken() => _storage.read(key: _accessKey);

  static Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);

  static Future<String?> getServerUrl() =>
      _storage.read(key: 'debug_server_url');
  static Future<void> saveServerUrl(String url) =>
      _storage.write(key: 'debug_server_url', value: url);

  static Future<String?> getLaptopUrl() =>
      _storage.read(key: 'laptop_server_url');
  static Future<void> saveLaptopUrl(String url) =>
      _storage.write(key: 'laptop_server_url', value: url);

  static Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
