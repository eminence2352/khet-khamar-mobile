import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khet_khamar/core/config/api_config.dart';
import 'package:khet_khamar/core/network/http_client.dart';
import 'package:khet_khamar/core/providers/app_providers.dart';
import 'package:khet_khamar/features/feed/api/post_api.dart';
import 'package:khet_khamar/features/feed/models/post_model.dart';
import 'package:khet_khamar/features/feed/providers/feed_provider.dart';
import 'package:khet_khamar/features/profile/providers/profile_providers.dart';

Post sample({int id = 1}) => Post(
  id: id,
  userId: 7,
  authorName: 'Farmer',
  content: 'Post',
  images: [],
  likeCount: 0,
  likedByMe: false,
  commentCount: 0,
  createdAt: DateTime(2026),
);

class FakePosts extends PostApi {
  FakePosts() : super(ApiClient());
  Completer<FeedPage>? pending;
  @override
  Future<FeedPage> getFeed(int page, {int? userId}) async => pending == null
      ? FeedPage(posts: [sample()], hasMore: false)
      : pending!.future;
  @override
  Future<LikeResult> toggleLike(int postId) async =>
      LikeResult(liked: true, likeCount: 1);
  @override
  Future<Post> createPost(
    String content, {
    List<String>? images,
    bool isHelpRequest = false,
  }) async => sample(id: 2);
}

void main() {
  test(
    'legacy uploads use the selected server; external images stay external',
    () {
      expect(
        ApiConfig.imageUrl('http://10.0.2.2:5000/uploads/a.jpg'),
        '${Uri.parse(ApiConfig.baseUrl).origin}/uploads/a.jpg',
      );
      expect(
        ApiConfig.imageUrl('/uploads/a.jpg'),
        '${Uri.parse(ApiConfig.baseUrl).origin}/uploads/a.jpg',
      );
      expect(
        ApiConfig.imageUrl('https://cdn.example.org/uploads/a.jpg'),
        'https://cdn.example.org/uploads/a.jpg',
      );
    },
  );
  test(
    'likes, creation and comments synchronize feed and own profile',
    () async {
      final container = ProviderContainer(
        overrides: [postApiProvider.overrideWithValue(FakePosts())],
      );
      addTearDown(container.dispose);
      final profile = container.listen(myPostsProvider(7), (_, next) {});
      addTearDown(profile.close);
      final feed = container.read(feedProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      await container.read(myPostsProvider(7).notifier).toggleLike(1);
      expect(container.read(feedProvider).posts.first.likedByMe, isTrue);
      expect(container.read(myPostsProvider(7)).posts.first.likeCount, 1);
      await feed.createPost('new');
      expect(container.read(myPostsProvider(7)).posts.first.id, 2);
      feed.incrementCommentCount(1);
      expect(container.read(myPostsProvider(7)).posts.last.commentCount, 1);
      container.read(sessionEpochProvider.notifier).state++;
      await Future<void>.delayed(Duration.zero);
      expect(container.read(myPostsProvider(7)).posts.first.likedByMe, isFalse);
    },
  );
  test(
    'in-flight fetch completion after disposal does not update state',
    () async {
      final fake = FakePosts()..pending = Completer<FeedPage>();
      final container = ProviderContainer(
        overrides: [postApiProvider.overrideWithValue(fake)],
      );
      container.read(feedProvider);
      container.dispose();
      fake.pending!.complete(FeedPage(posts: [sample()], hasMore: false));
      await Future<void>.delayed(Duration.zero);
    },
  );
}
