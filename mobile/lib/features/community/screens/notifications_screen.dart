import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/screens/comments_screen.dart';
import '../../feed/screens/post_detail_screen.dart';
import '../../groups/screens/groups_screen.dart';
import '../../groups/screens/group_comments_screen.dart';
import '../providers/notifications_provider.dart';
import 'community_screen.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(notificationsProvider.notifier).setPage(1);
    });
  }

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(Map<String, dynamic> row) async {
    await _act(() async {
      await ref.read(notificationsProvider.notifier).markRead(id: row['id']);
      if (!mounted) return;
      Widget? destination;
      if (row['group_id'] != null) {
        ref.invalidate(apiDataProvider);
        destination = row['group_post_id'] != null
            ? GroupCommentsScreen(
                groupId: row['group_id'],
                postId: row['group_post_id'],
              )
            : GroupScreen(id: row['group_id']);
      } else if (row['post_id'] != null && row['kind'] == 'help_request') {
        destination = PostDetailScreen(postId: row['post_id'], highlight: true);
      } else if (row['post_id'] != null) {
        destination = CommentsScreen(postId: row['post_id']);
      } else if (row['kind'].toString().startsWith('connection')) {
        destination = CommunityScreen(
          initialTab: row['kind'] == 'connection_request'
              ? CommunityTab.requests
              : CommunityTab.connections,
        );
      }
      if (destination != null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => destination!),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final notifier = ref.read(notificationsProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all read',
            icon: const Icon(Icons.done_all),
            onPressed: _busy || state.unread == 0
                ? null
                : () => _act(() => notifier.markRead()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('${state.unread} unread'),
            ),
            if (state.loading) const Center(child: CircularProgressIndicator()),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(state.error!),
                    TextButton(
                      onPressed: notifier.refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            if (!state.loading && state.error == null && state.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('You are all caught up.'),
              ),
            for (final row in state.items)
              Builder(
                builder: (context) {
                  final unread = row['is_read'] != 1 && row['is_read'] != true;
                  return Material(
                    key: ValueKey('notification-${row['id']}'),
                    color: unread
                        ? colors.primaryContainer.withValues(alpha: 0.45)
                        : Colors.transparent,
                    child: ListTile(
                      leading: Badge(
                        isLabelVisible: unread,
                        smallSize: 9,
                        child: UserAvatar(
                          name: row['actor_name'] ?? 'Khet-Khamar',
                          imageUrl: row['actor_avatar_url'],
                        ),
                      ),
                      title: Text(
                        row['message'],
                        style: TextStyle(
                          fontWeight: unread
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        '${row['actor_name'] ?? 'Khet-Khamar'} \u2022 ${row['created_at'].toString().replaceFirst('T', ' ').split('.').first}',
                      ),
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Notification options',
                        enabled: !_busy,
                        onSelected: (value) => _act(
                          () => value == 'delete'
                              ? notifier.remove(row['id'])
                              : notifier.markRead(id: row['id'], read: unread),
                        ),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'read',
                            child: Text(
                              unread ? 'Mark as read' : 'Mark as unread',
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Remove notification'),
                          ),
                        ],
                      ),
                      onTap: _busy ? null : () => _open(row),
                    ),
                  );
                },
              ),
            if (state.page > 1)
              TextButton(
                onPressed: () => notifier.setPage(1),
                child: const Text('Newest notifications'),
              ),
            PageControls(
              page: state.page,
              hasMore: state.hasMore,
              onChanged: notifier.setPage,
            ),
          ],
        ),
      ),
    );
  }
}
