import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../api/post_api.dart';
import '../models/post_model.dart';

final postApiProvider = Provider<PostApi>(
  (ref) => PostApi(ref.read(apiClientProvider)),
);

class FeedState {
  final List<Post> posts;
  final int page;
  final bool hasMore;
  final bool isLoading; // initial load or pull-to-refresh
  final bool isLoadingMore; // pagination load
  final String? error;

  FeedState({
    this.posts = const [],
    this.page = 1,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  FeedState copyWith({
    List<Post>? posts,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

// Mutations are broadcast to every live view of a post.
class PostChange {
  final Post? created;
  final int? id;
  final bool? liked;
  final bool? saved;
  final int? likes;
  final int commentDelta;
  PostChange({
    this.created,
    this.id,
    this.liked,
    this.saved,
    this.likes,
    this.commentDelta = 0,
  });
}

final postChangeProvider = StateProvider<PostChange?>((ref) => null);
final _pendingLikesProvider = Provider<Set<int>>((ref) => <int>{});

class FeedNotifier extends StateNotifier<FeedState> {
  final PostApi _api;
  final Ref _ref;
  final int? userId;
  int _generation = 0;
  FeedNotifier(this._api, this._ref, {this.userId}) : super(FeedState()) {
    loadFirstPage();
  }

  void applyChange(PostChange change) {
    if (!mounted) return;
    final created = change.created;
    if (created != null) {
      if (userId == null || created.userId == userId) {
        state = state.copyWith(
          posts: [created, ...state.posts.where((p) => p.id != created.id)],
        );
      }
      return;
    }
    state = state.copyWith(
      posts: state.posts
          .map(
            (p) => p.id != change.id
                ? p
                : p.copyWith(
                    likedByMe: change.liked,
                    savedByMe: change.saved,
                    likeCount: change.likes,
                    commentCount: p.commentCount + change.commentDelta,
                  ),
          )
          .toList(),
    );
  }

  void _broadcast(PostChange change) {
    if (mounted) _ref.read(postChangeProvider.notifier).state = change;
  }

  Future<void> loadFirstPage() async {
    final generation = ++_generation;
    state = state.copyWith(isLoading: true, isLoadingMore: false);
    try {
      final result = await _api.getFeed(1, userId: userId);
      if (!mounted || generation != _generation) return;
      state = FeedState(posts: result.posts, hasMore: result.hasMore);
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadNextPage() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    final generation = _generation;
    state = state.copyWith(isLoadingMore: true);
    try {
      final next = state.page + 1;
      final result = await _api.getFeed(next, userId: userId);
      if (!mounted || generation != _generation) return;
      final ids = state.posts.map((p) => p.id).toSet();
      state = state.copyWith(
        posts: [
          ...state.posts,
          ...result.posts.where((p) => !ids.contains(p.id)),
        ],
        page: next,
        hasMore: result.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      if (!mounted || generation != _generation) return;
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> toggleLike(int postId) async {
    final pending = _ref.read(_pendingLikesProvider);
    final index = state.posts.indexWhere((p) => p.id == postId);
    if (index == -1 || !pending.add(postId)) return;
    final original = state.posts[index];
    _broadcast(
      PostChange(
        id: postId,
        liked: !original.likedByMe,
        likes: original.likeCount + (original.likedByMe ? -1 : 1),
      ),
    );
    try {
      final result = await _api.toggleLike(postId);
      _broadcast(
        PostChange(id: postId, liked: result.liked, likes: result.likeCount),
      );
    } catch (e) {
      _broadcast(
        PostChange(
          id: postId,
          liked: original.likedByMe,
          likes: original.likeCount,
        ),
      );
      if (mounted) state = state.copyWith(error: e.toString());
    } finally {
      pending.remove(postId);
    }
  }

  Future<void> createPost(
    String content, {
    String? imagePath,
    String? mimeType,
    bool isHelpRequest = false,
  }) async {
    List<String>? images;
    if (imagePath != null) {
      images = [await _api.uploadImage(imagePath, mimeType: mimeType)];
    }
    if (!mounted) return;
    final post = await _api.createPost(
      content,
      images: images,
      isHelpRequest: isHelpRequest,
    );
    _broadcast(PostChange(created: post));
  }

  void incrementCommentCount(int postId) =>
      _broadcast(PostChange(id: postId, commentDelta: 1));
}

final feedProvider = StateNotifierProvider<FeedNotifier, FeedState>((ref) {
  ref.watch(sessionEpochProvider);
  final notifier = FeedNotifier(ref.read(postApiProvider), ref);
  ref.listen(postChangeProvider, (_, change) {
    if (change != null) notifier.applyChange(change);
  });
  return notifier;
});
