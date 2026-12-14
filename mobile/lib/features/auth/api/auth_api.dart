import '../../../core/network/http_client.dart';
import '../models/auth_models.dart';

class AuthApi {
  final ApiClient _client;

  AuthApi(this._client);

  Future<AuthResult> signup({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? district,
  }) async {
    final response = await _client.post('/auth/signup', {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      if (district != null && district.isNotEmpty) 'district': district,
    });
    return AuthResult.fromJson(response as Map<String, dynamic>);
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _client.post('/auth/login', {
      'identifier': identifier,
      'password': password,
    });
    return AuthResult.fromJson(response as Map<String, dynamic>);
  }

  Future<String> refresh(String refreshToken) async {
    final response = await _client.post('/auth/refresh', {
      'refreshToken': refreshToken,
    });
    return (response as Map<String, dynamic>)['accessToken'] as String;
  }
}
