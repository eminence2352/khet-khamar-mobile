import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../profile/providers/profile_providers.dart';
import '../models/post_model.dart';
import '../providers/feed_provider.dart';
import '../widgets/post_card.dart';

class PostListScreen extends ConsumerStatefulWidget {
  final String title;
  final String query;
  const PostListScreen({super.key, required this.title, required this.query});
  @override
  ConsumerState<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends ConsumerState<PostListScreen> {
  int _page = 1;
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final path = '/posts?page=$_page&${widget.query}';
    ref.listen(postChangeProvider, (_, change) {
      if (change?.saved != null) ref.invalidate(apiDataProvider(path));
    });
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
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
              if ((data['posts'] as List).isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Text('No posts yet.'),
                ),
              for (final row in data['posts'])
                PostCard(
                  post: Post.fromJson(Map<String, dynamic>.from(row)),
                  onToggleLike: () async {
                    if (_busy) return;
                    _busy = true;
                    try {
                      await ref
                          .read(apiClientProvider)
                          .post('/posts/${row['id']}/like', {});
                      if (!mounted) return;
                      ref.invalidate(apiDataProvider(path));
                      ref.invalidate(feedProvider);
                      ref.invalidate(myPostsProvider);
                    } catch (e) {
                      if (context.mounted) showMessage(context, e);
                    } finally {
                      _busy = false;
                    }
                  },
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
