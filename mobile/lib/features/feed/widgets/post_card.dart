import '../../profile/screens/public_profile_screen.dart';
import 'save_post_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../profile/providers/profile_providers.dart';
import '../providers/feed_provider.dart';

import '../../../core/config/api_config.dart';
import '../../../core/widgets/natural_image.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/post_model.dart';
import '../screens/comments_screen.dart';

class PostCard extends ConsumerWidget {
  final Post post;
  final VoidCallback onToggleLike;
  final bool highlight;

  const PostCard({
    super.key,
    required this.post,
    required this.onToggleLike,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider).value;
    final card = GlassSurface(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  userId: post.userId,
                  name: post.authorName,
                  imageUrl: me?.id == post.userId
                      ? me?.avatarUrl
                      : post.authorAvatarUrl,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProfileName(
                        userId: post.userId,
                        name: post.authorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        _postTime(post.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (me?.id == post.userId)
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      final api = ref.read(apiClientProvider);
                      try {
                        if (!await confirmDelete(context, 'post') ||
                            !context.mounted) {
                          return;
                        }
                        await api.delete('/posts/${post.id}');
                        if (!context.mounted) return;
                        ref.invalidate(apiDataProvider);
                        ref.invalidate(feedProvider);
                        ref.invalidate(myPostsProvider);
                        showMessage(context, 'Post deleted');
                      } catch (e) {
                        if (context.mounted) showMessage(context, e);
                      }
                    },
                    itemBuilder: (_) => [
                      if (ref.watch(myProfileProvider).value?.id == post.userId)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete post'),
                        ),
                    ],
                  ),
              ],
            ),
            if (post.isHelpRequest)
              const Chip(
                label: Text('Expert help requested'),
                avatar: Icon(Icons.help_outline, size: 18),
              ),
            const SizedBox(height: 6),
            SelectableText(
              post.content,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (post.images.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final path in post.images)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NaturalImage(
                    image: NetworkImage(ApiConfig.imageUrl(path)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  button: true,
                  toggled: post.likedByMe,
                  label: 'Like post, ${post.likeCount} likes',
                  child: TextButton.icon(
                    onPressed: onToggleLike,
                    icon: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      child: Icon(
                        post.likedByMe
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(post.likedByMe),
                      ),
                    ),
                    label: Text('${post.likeCount}'),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CommentsScreen(
                          postId: post.id,
                          postOwnerId: post.userId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.mode_comment_outlined),
                  label: Text('${post.commentCount}'),
                ),
                SavePostButton(postId: post.id, saved: post.savedByMe),
              ],
            ),
          ],
        ),
      ),
    );
    if (!highlight) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 1800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary
                .withValues(alpha: .15 + value * .75),
            width: 1 + value * 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: value * .22),
              blurRadius: 24 * value,
            ),
          ],
        ),
        child: child,
      ),
      child: card,
    );
  }
}

String _postTime(DateTime created) {
  final local = created.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}
