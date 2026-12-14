import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/http_client.dart';
import '../../features/auth/api/auth_api.dart';
import '../../features/profile/api/user_api.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.close);
  return client;
});
final authApiProvider = Provider<AuthApi>(
  (ref) => AuthApi(ref.read(apiClientProvider)),
);
final userApiProvider = Provider<UserApi>(
  (ref) => UserApi(ref.read(apiClientProvider)),
);

// Holds the current user's role for UI purposes (e.g. settings screen).
// Seeded on login/signup and after AuthGate's startup refresh.
final currentUserRoleProvider = StateProvider<String?>((ref) => null);
// Advance after a new session token is installed, never during logout.
final sessionEpochProvider = StateProvider<int>((ref) => 0);
