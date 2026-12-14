import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/comments_provider.dart';
import '../providers/feed_provider.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';

class CommentsScreen extends ConsumerStatefulWidget {
  final int postId;
  final int? postOwnerId;
  const CommentsScreen({super.key, required this.postId, this.postOwnerId});

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _controller = TextEditingController();
  bool _isSubmitting = false;
  String? _submitError;
  int? _replyingToId;
  String? _replyingToAuthor;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startReply(int commentId, String authorName) {
    setState(() {
      _replyingToId = commentId;
      _replyingToAuthor = authorName;
    });
  }

  void _cancelReply() {
    setState(() {
      _replyingToId = null;
      _replyingToAuthor = null;
    });
  }

  Future<void> _submit() async {
    final content = _controller.text.trim();
    if (content.isEmpty) {
      setState(() => _submitError = 'Comment can\'t be empty');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      await ref
          .read(commentsProvider(widget.postId).notifier)
          .addComment(content, parentCommentId: _replyingToId);
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _isSubmitting = false;
        _replyingToId = null;
        _replyingToAuthor = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Failed to comment: $e';
      });
    }
  }

  Widget _buildNode(CommentNode node, {int depth = 0}) {
    return Padding(
      padding: EdgeInsets.only(
        left: depth == 0 || depth > 3 ? 0 : 12.0,
        bottom: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                userId: node.comment.userId,
                name: node.comment.authorName,
                imageUrl:
                    ref.watch(myProfileProvider).value?.id ==
                        node.comment.userId
                    ? ref.watch(myProfileProvider).value?.avatarUrl
                    : node.comment.authorAvatarUrl,
                radius: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ProfileName(
                  userId: node.comment.userId,
                  name: node.comment.authorName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(node.comment.content),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () =>
                _startReply(node.comment.id, node.comment.authorName),
            child: const Text(
              'Reply',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          if (ref.watch(myProfileProvider).value?.id == node.comment.userId ||
              ref.watch(myProfileProvider).value?.id == widget.postOwnerId)
            TextButton(
              onPressed: () async {
                if (!await confirmDelete(context, 'comment and its replies') ||
                    !mounted) {
                  return;
                }
                try {
                  await ref
                      .read(apiClientProvider)
                      .delete('/comments/${node.comment.id}');
                  if (!mounted) return;
                  ref.invalidate(commentsProvider(widget.postId));
                  ref.invalidate(feedProvider);
                  ref.invalidate(myPostsProvider);
                  ref.invalidate(apiDataProvider);
                } catch (e) {
                  if (mounted) showMessage(context, e);
                }
              },
              child: const Text('Delete'),
            ),
          for (final child in node.replies) _buildNode(child, depth: depth + 1),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(commentsProvider(widget.postId));

    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          Expanded(
            child: state.isLoading && state.tree.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.error != null && state.tree.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Failed to load comments: ${state.error}'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => ref
                              .read(commentsProvider(widget.postId).notifier)
                              .loadComments(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : state.tree.isEmpty
                ? const Center(child: Text('No comments yet'))
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [for (final node in state.tree) _buildNode(node)],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_replyingToAuthor != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Replying to $_replyingToAuthor',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _cancelReply,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                  if (_submitError != null) ...[
                    Text(
                      _submitError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            hintText: _replyingToId != null
                                ? 'Write a reply...'
                                : 'Add a comment...',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(
                              icon: const Icon(Icons.send),
                              onPressed: _submit,
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
