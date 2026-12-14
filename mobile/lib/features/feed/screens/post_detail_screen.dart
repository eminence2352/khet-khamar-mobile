import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../models/post_model.dart';
import '../providers/feed_provider.dart';
import '../widgets/post_card.dart';

/// A stable destination for a notification. Unlike the paginated home feed,
/// this can show a post that is no longer in the first loaded page.
class PostDetailScreen extends ConsumerWidget {
  final int postId;
  final bool highlight;

  const PostDetailScreen({
    super.key,
    required this.postId,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = '/posts/$postId';
    return Scaffold(
      appBar: AppBar(title: const Text('Help request')),
      body: AppContent(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(apiDataProvider(path));
            await ref.read(apiDataProvider(path).future);
          },
          child: ApiView(
            path: path,
            builder: (data) {
              final post = Post.fromJson(Map<String, dynamic>.from(data));
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 16, bottom: 24),
                children: [
                  if (highlight)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Text(
                        'An expert’s help is requested on this post.',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  PostCard(
                    post: post,
                    highlight: highlight,
                    onToggleLike: () {
                      ref.read(feedProvider.notifier).toggleLike(post.id);
                      ref.invalidate(apiDataProvider(path));
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
