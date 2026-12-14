import '../../../core/network/http_client.dart';
import '../model/user_profile.dart';

class UserApi {
  final ApiClient _client;

  UserApi(this._client);

  Future<UserProfile> getMe() async {
    final response = await _client.get('/users/me') as Map<String, dynamic>;
    return UserProfile.fromJson(response);
  }

  Future<void> uploadPhoto(String path, String mimeType) async {
    await _client.postMultipart(
      '/users/me/avatar',
      'image',
      path,
      contentType: mimeType,
    );
  }

  Future<void> removePhoto() async {
    await _client.delete('/users/me/avatar');
  }
}
