import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment_model.dart';
import '../api/post_api.dart';
import 'feed_provider.dart';

class CommentNode {
  final Comment comment;
  final List<CommentNode> replies;
  CommentNode({required this.comment, required this.replies});
}

class CommentsState {
  final List<CommentNode> tree;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;

  CommentsState({
    this.tree = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
  });

  CommentsState copyWith({
    List<CommentNode>? tree,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
  }) {
    return CommentsState(
      tree: tree ?? this.tree,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
    );
  }
}

class CommentsNotifier extends StateNotifier<CommentsState> {
  final PostApi _api;
  final Ref _ref;
  final int postId;

  CommentsNotifier(this._api, this._ref, this.postId) : super(CommentsState()) {
    loadComments();
  }

  List<CommentNode> _buildTree(List<Comment> flat) {
    final nodesById = <int, CommentNode>{};
    for (final c in flat) {
      nodesById[c.id] = CommentNode(comment: c, replies: []);
    }

    final roots = <CommentNode>[];
    for (final c in flat) {
      final node = nodesById[c.id]!;
      if (c.parentCommentId == null) {
        roots.add(node);
      } else {
        final parent = nodesById[c.parentCommentId];
        // If the parent isn't in this flat list for some reason, fall back
        // to treating it as a root rather than silently dropping it.
        if (parent != null) {
          parent.replies.add(node);
        } else {
          roots.add(node);
        }
      }
    }
    return roots;
  }

  Future<void> loadComments() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final flat = await _api.fetchComments(postId);
      if (!mounted) return;
      state = state.copyWith(tree: _buildTree(flat), isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addComment(String content, {int? parentCommentId}) async {
    state = state.copyWith(isSubmitting: true, error: null);
    final feed = _ref.read(feedProvider.notifier);
    try {
      await _api.addComment(postId, content, parentCommentId: parentCommentId);
      feed.incrementCommentCount(postId);
      if (!mounted) return;
      await loadComments();
      if (!mounted) return;
      state = state.copyWith(isSubmitting: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isSubmitting: false, error: e.toString());
      rethrow;
    }
  }
}

final commentsProvider = StateNotifierProvider.autoDispose
    .family<CommentsNotifier, CommentsState, int>((ref, postId) {
      return CommentsNotifier(ref.read(postApiProvider), ref, postId);
    });
