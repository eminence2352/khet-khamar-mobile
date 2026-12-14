import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../community/providers/notifications_provider.dart';

class GroupRequests extends ConsumerStatefulWidget {
  final int id;
  const GroupRequests({super.key, required this.id});
  @override
  ConsumerState<GroupRequests> createState() => _GroupRequestsState();
}

class _GroupRequestsState extends ConsumerState<GroupRequests> {
  int _page = 1;
  bool _busy = false;
  Future<void> _decide(int userId, String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).put(
        '/groups/${widget.id}/requests/$userId',
        {'action': action},
      );
      if (!mounted) return;
      ref.invalidate(apiDataProvider);
      ref.read(notificationsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = '/groups/${widget.id}/requests?page=$_page';
    return Scaffold(
      appBar: AppBar(title: const Text('Join requests')),
      body: ApiView(
        path: path,
        builder: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(apiDataProvider(path));
            await ref.read(apiDataProvider(path).future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if ((data['requests'] as List).isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No pending requests.'),
                ),
              for (final person in data['requests'])
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserAvatar(
                          userId: person['id'],
                          name: person['name'],
                          imageUrl: person['avatar_url'],
                        ),
                        const SizedBox(height: 8),
                        ProfileName(
                          userId: person['id'],
                          name: person['name'],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(person['role']),
                        Wrap(
                          spacing: 12,
                          children: [
                            FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () => _decide(person['id'], 'accept'),
                              child: const Text('Accept'),
                            ),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _decide(person['id'], 'reject'),
                              child: const Text('Reject'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              PageControls(
                page: _page,
                hasMore: data['hasMore'],
                onChanged: (p) => setState(() => _page = p),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
