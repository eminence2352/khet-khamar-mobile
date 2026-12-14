import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/widgets/glass_surface.dart';

import '../../settings/screens/server_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/widgets/api_view.dart';
import '../providers/profile_providers.dart';
import '../../auth/screens/login_screen.dart';
import '../../community/screens/community_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  Future<void> _requestRole(String role) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post('/users/me/role-request', {
        'role': role,
      });
      if (!mounted) return;
      ref.invalidate(apiDataProvider('/users/me/role-request'));
      showMessage(context, 'Request submitted for admin approval');
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: const Text('Server connection'),
              subtitle: Text(ApiConfig.serverLabel),
              leading: const Icon(Icons.dns_outlined),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ServerScreen()),
              ),
            ),
            ListTile(
              title: const Text('Current role'),
              subtitle: Text(profile.value?.role ?? 'Loading...'),
              trailing: IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(myProfileProvider),
              ),
            ),
            GlassSurface(
              child: ApiView(
                path: '/users/me/role-request',
                builder: (data) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Apply for a role'),
                      if (data['request'] != null)
                        Text(
                          '${data['request']['requested_role']}: ${data['request']['status']}',
                        ),
                      if (profile.value?.role == 'basic') ...[
                        FilledButton(
                          onPressed:
                              _busy || data['request']?['status'] == 'pending'
                              ? null
                              : () => _requestRole('seller'),
                          child: const Text('Request seller role'),
                        ),
                        OutlinedButton(
                          onPressed:
                              _busy || data['request']?['status'] == 'pending'
                              ? null
                              : () => _requestRole('expert'),
                          child: const Text('Request expert role'),
                        ),
                      ],
                      const Text(
                        'Refresh your profile after an administrator approves your request.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ListTile(
              title: const Text('Report a user'),
              subtitle: const Text(
                'Find a person in Community, then choose Report',
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CommunityScreen()),
              ),
            ),
            ListTile(
              title: const Text('Log out'),
              onTap: () async {
                await TokenStorage.clear();
                if (!context.mounted) return;
                ref.read(apiClientProvider).setAccessToken(null);
                ref.read(currentUserRoleProvider.notifier).state = null;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
