import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _http;
  final String? _baseUrl;
  Future<bool>? _refreshing;
  int _session = 0;
  String? _accessToken;
  ApiClient({http.Client? httpClient, this._baseUrl})
    : _http = httpClient ?? http.Client();
  void close() => _http.close();

  void setAccessToken(String? token) {
    _accessToken = token;
    _session++;
  }

  Future<void> loadStoredToken() async {
    final token = await TokenStorage.getAccessToken();
    if (token != null) {
      _accessToken = token;
    }
  }

  Map<String, String> get _headers {
    final headers = {'Content-Type': 'application/json'};
    if (_accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Uri _buildUri(String path) =>
      Uri.parse('${_baseUrl ?? ApiConfig.baseUrl}$path');

  Future<dynamic> get(String path) async {
    return _handle(() => _http.get(_buildUri(path), headers: _headers), path);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    return _handle(
      () => _http.post(
        _buildUri(path),
        headers: _headers,
        body: jsonEncode(body),
      ),
      path,
    );
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    return _handle(
      () =>
          _http.put(_buildUri(path), headers: _headers, body: jsonEncode(body)),
      path,
    );
  }

  Future<dynamic> delete(String path) async {
    return _handle(
      () => _http.delete(_buildUri(path), headers: _headers),
      path,
    );
  }

  /// Uploads a single file as multipart/form-data. Used for image uploads.
  /// [contentType] should be a MIME type like "image/jpeg" — pass the value
  /// from XFile.mimeType where available, since guessing from the file path
  /// alone can fail for files with no/unusual extensions (e.g. some files
  /// picked from Android's Downloads folder).
  Future<dynamic> postMultipart(
    String path,
    String fileField,
    String filePath, {
    String? contentType,
  }) async {
    // Each retry needs a fresh request and file stream.
    return _handle(() async {
      final request = http.MultipartRequest('POST', _buildUri(path));
      if (_accessToken != null) {
        request.headers['Authorization'] = 'Bearer $_accessToken';
      }
      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: contentType != null
              ? MediaType.parse(contentType)
              : null,
        ),
      );
      return http.Response.fromStream(await _http.send(request));
    }, path);
  }

  Future<dynamic> _handle(
    Future<http.Response> Function() request,
    String path, {
    bool isRetry = false,
  }) async {
    final session = _session;
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 30));
    } catch (e) {
      throw ApiException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    if (session != _session) {
      throw ApiException('Session changed. Please retry.');
    }
    final statusCode = response.statusCode;
    dynamic decoded;
    try {
      decoded = response.body.isNotEmpty ? jsonDecode(response.body) : null;
    } catch (_) {
      decoded = null;
    }

    if (statusCode >= 200 && statusCode < 300) {
      return decoded;
    }

    // Only these three should skip the refresh-retry — a 401 from any of
    // them means the credentials/token themselves are actually invalid,
    // not just an expired access token. Everything else (including
    // /auth/me) should go through the retry path.
    final isAuthEndpoint =
        path == '/auth/login' ||
        path == '/auth/signup' ||
        path == '/auth/refresh';

    if (statusCode == 401 &&
        !isRetry &&
        !isAuthEndpoint &&
        _accessToken != null) {
      final refreshed = await _tryRefresh();
      if (session != _session) {
        throw ApiException('Session changed. Please retry.');
      }
      if (refreshed) {
        return _handle(request, path, isRetry: true);
      }
    }

    final serverMessage = (decoded is Map && decoded['error'] != null)
        ? decoded['error'].toString()
        : 'Request failed';

    throw ApiException(serverMessage, statusCode: statusCode);
  }

  Future<bool> _tryRefresh() async {
    if (_refreshing != null) return _refreshing!;
    final pending = _refreshToken();
    _refreshing = pending;
    try {
      return await pending;
    } finally {
      if (identical(_refreshing, pending)) _refreshing = null;
    }
  }

  Future<bool> _refreshToken() async {
    final session = _session;
    final refreshUri = _buildUri('/auth/refresh');
    final refreshToken = await TokenStorage.getRefreshToken();
    if (refreshToken == null || session != _session) return false;

    try {
      final response = await _http
          .post(
            refreshUri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200 || session != _session) return false;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final newAccessToken = decoded['accessToken'] as String;

      _accessToken = newAccessToken;
      await TokenStorage.saveAccessToken(newAccessToken);
      return true;
    } catch (_) {
      return false;
    }
  }
}
