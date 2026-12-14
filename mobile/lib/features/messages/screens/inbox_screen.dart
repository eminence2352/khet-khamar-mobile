import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../community/screens/community_screen.dart';
import '../providers/messages_provider.dart';
import 'chat_screen.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});
  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  int _page = 1;
  @override
  Widget build(BuildContext context) {
    final path = '/messages?page=$_page';
    final scheme = Theme.of(context).colorScheme;
    final summary = ref.watch(messagesProvider);
    ref.listen(messagesProvider, (_, next) {
      if (next.initialized) ref.invalidate(apiDataProvider(path));
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            tooltip: 'Find connections',
            icon: const Icon(Icons.edit_square),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommunityScreen()),
            ),
          ),
        ],
      ),
      body: AppContent(
        child: ApiView(
          path: path,
          builder: (data) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(apiDataProvider(path));
              await ref.read(apiDataProvider(path).future);
              await ref.read(messagesProvider.notifier).refresh();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  summary.unread > 0
                      ? '${summary.unread} unread messages'
                      : 'Your conversations',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'People and marketplace, together here.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                if ((data['conversations'] as List).isEmpty)
                  const AppEmptyState(
                    icon: Icons.forum_outlined,
                    title: 'Start a conversation',
                    message:
                        'Message a connection or ask a seller about an item.',
                  ),
                for (final row in data['conversations'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassSurface(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        tileColor: row['unread'] > 0
                            ? scheme.primary.withValues(alpha: .07)
                            : null,
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            UserAvatar(
                              name: row['name'],
                              imageUrl: row['avatar_url'],
                              userId: row['id'],
                              radius: 25,
                            ),
                            if (row['thread_id'] != null)
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: CircleAvatar(
                                  radius: 11,
                                  backgroundColor: scheme.primary,
                                  child: Icon(
                                    Icons.storefront_rounded,
                                    size: 13,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(
                          row['name'],
                          style: TextStyle(
                            fontWeight: row['unread'] > 0
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (row['thread_id'] != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(
                                  'Marketplace · ${row['listing_title']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            Text(
                              row['last_message'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: row['unread'] > 0
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        trailing: row['unread'] > 0
                            ? Badge(label: Text('${row['unread']}'))
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                userId: row['id'],
                                name: row['name'],
                                threadId: row['thread_id'],
                              ),
                            ),
                          );
                          if (mounted) ref.invalidate(apiDataProvider(path));
                        },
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
      ),
    );
  }
}
