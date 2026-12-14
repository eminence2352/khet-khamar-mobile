import '../../../core/config/api_config.dart';
import '../../../core/widgets/natural_image.dart';
import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';

class GroupCommentsScreen extends ConsumerStatefulWidget {
  final int groupId, postId;
  const GroupCommentsScreen({
    super.key,
    required this.groupId,
    required this.postId,
  });
  @override
  ConsumerState<GroupCommentsScreen> createState() =>
      _GroupCommentsScreenState();
}

class _GroupCommentsScreenState extends ConsumerState<GroupCommentsScreen> {
  final _comment = TextEditingController();
  bool _busy = false;
  int _page = 1;
  String get _base =>
      '/groups/${widget.groupId}/posts/${widget.postId}/comments';
  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _comment.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post(_base, {
        'content': _comment.text.trim(),
      });
      if (!mounted) return;
      _comment.clear();
      _page = 1;
      ref.invalidate(apiDataProvider);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(int id) async {
    if (_busy || !await confirmDelete(context, 'comment') || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).delete('$_base/$id');
      if (mounted) ref.invalidate(apiDataProvider);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value;
    final path = '$_base?page=$_page';
    return Scaffold(
      appBar: AppBar(title: const Text('Group comments')),
      body: ApiView(
        path: path,
        builder: (data) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(apiDataProvider(path));
                  await ref.read(apiDataProvider(path).future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    ProfileName(
                      userId: data['post']['user_id'],
                      name: data['post']['author_name'],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(data['post']['content']),
                    if (data['post']['image_url'] != null)
                      NaturalImage(
                        image: NetworkImage(
                          ApiConfig.imageUrl(data['post']['image_url']),
                        ),
                      ),
                    const Divider(height: 32),
                    if ((data['comments'] as List).isEmpty)
                      const Text('No comments yet.'),
                    for (final row in data['comments'])
                      ListTile(
                        leading: UserAvatar(
                          userId: row['user_id'],
                          name: row['author_name'],
                          imageUrl: row['author_avatar_url'],
                        ),
                        contentPadding: EdgeInsets.zero,
                        title: ProfileName(
                          userId: row['user_id'],
                          name: row['author_name'],
                        ),
                        subtitle: Text(row['content']),
                        trailing:
                            me != null &&
                                (me.role == 'admin' ||
                                    (data['joined'] == true &&
                                        [
                                          row['user_id'],
                                          data['post']['user_id'],
                                          data['owner_id'],
                                        ].contains(me.id)))
                            ? IconButton(
                                tooltip: 'Delete comment',
                                onPressed: _busy
                                    ? null
                                    : () => _delete(row['id']),
                                icon: const Icon(Icons.delete_outline),
                              )
                            : null,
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
            if (data['joined'] == true)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _comment,
                          enabled: !_busy,
                          maxLength: 2000,
                          minLines: 1,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'Write a comment',
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Send comment',
                        onPressed: _busy ? null : _send,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Join this group to like and comment.'),
              ),
          ],
        ),
      ),
    );
  }
}
