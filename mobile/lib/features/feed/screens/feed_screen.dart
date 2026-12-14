import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';
import '../../messages/widgets/message_button.dart';
import '../providers/feed_provider.dart';
import '../widgets/post_card.dart';
import 'create_post_screen.dart';
import '../../community/screens/community_screen.dart';
import '../../community/widgets/notification_button.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final state = ref.read(feedProvider);
    if (_scrollController.position.extentAfter < 400 && state.error == null) {
      ref.read(feedProvider.notifier).loadNextPage();
    }
  }

  void _compose() =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const CreatePostScreen()));
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedProvider);
    final profile = ref.watch(myProfileProvider).value;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text(
          'Khet-Khamar',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Discover people',
            icon: const Icon(Icons.person_add_alt),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommunityScreen()),
            ),
          ),
          const NotificationButton(),
          const MessageButton(),
        ],
      ),
      body: AppContent(
        child: RefreshIndicator(
          onRefresh: () => ref.read(feedProvider.notifier).loadFirstPage(),
          child: ListView.builder(
            key: const PageStorageKey('home-feed'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: feed.posts.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          icon: const Icon(Icons.people_outline),
                          label: const Text('Connections'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CommunityScreen(
                                initialTab: CommunityTab.connections,
                              ),
                            ),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    GlassSurface(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: profile?.name ?? '',
                            imageUrl: profile?.avatarUrl,
                            radius: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: _compose,
                              borderRadius: BorderRadius.circular(12),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Text('Share with your community…'),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Create a post with a photo',
                            onPressed: _compose,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (feed.error != null && feed.posts.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Could not update the feed. Your loaded posts are still here.',
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                  ],
                );
              }
              if (index <= feed.posts.length) {
                final post = feed.posts[index - 1];
                return PostCard(
                  key: ValueKey(post.id),
                  post: post,
                  onToggleLike: () =>
                      ref.read(feedProvider.notifier).toggleLike(post.id),
                );
              }
              if (feed.isLoading || feed.isLoadingMore) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (feed.error != null) {
                return AppEmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Could not load posts',
                  message: 'Check your connection and try again.',
                  action: FilledButton(
                    onPressed: () => feed.posts.isEmpty
                        ? ref.read(feedProvider.notifier).loadFirstPage()
                        : ref.read(feedProvider.notifier).loadNextPage(),
                    child: const Text('Retry'),
                  ),
                );
              }
              if (feed.posts.isEmpty) {
                return AppEmptyState(
                  icon: Icons.forum_outlined,
                  title: 'Start a conversation',
                  message: 'Share a photo, ask a question, or post an update from your farm.',
                  action: FilledButton.icon(
                    onPressed: _compose,
                    icon: const Icon(Icons.add),
                    label: const Text('Create post'),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: feed.hasMore
                      ? TextButton(
                          onPressed: () =>
                              ref.read(feedProvider.notifier).loadNextPage(),
                          child: const Text('Load more posts'),
                        )
                      : Text(
                          'You’re all caught up',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
