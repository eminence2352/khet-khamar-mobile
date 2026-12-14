import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../../../core/config/api_config.dart';
import '../../../core/utils/mime_detector.dart';
import '../../../core/widgets/natural_image.dart';
import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';
import 'group_comments_screen.dart';
import 'group_requests_screen.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});
  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  final _search = TextEditingController();
  String _query = '';
  int _page = 1;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = '/groups?page=$_page&q=${Uri.encodeQueryComponent(_query)}';
    return Scaffold(
      appBar: AppBar(title: const Text('Groups')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const GroupEditor()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Create group'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              onSubmitted: (v) => setState(() {
                _query = v.trim();
                _page = 1;
              }),
              decoration: InputDecoration(
                hintText: 'Find a farming group',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => setState(() {
                    _query = _search.text.trim();
                    _page = 1;
                  }),
                ),
              ),
            ),
          ),
          Expanded(
            child: ApiView(
              path: path,
              builder: (data) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(apiDataProvider(path));
                  await ref.read(apiDataProvider(path).future);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if ((data['groups'] as List).isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No groups yet. Create one for your community.',
                        ),
                      ),
                    for (final group in data['groups'])
                      Card(
                        child: ListTile(
                          title: Text(group['name']),
                          subtitle: Text(
                            '${group['member_count']} members \u2022 ${group['visibility'] == 'private' ? 'Private' : 'Public'}${group['joined'] == 1
                                ? ' \u2022 Joined'
                                : group['request_status'] == 'pending'
                                ? ' \u2022 Requested'
                                : ''}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GroupScreen(id: group['id']),
                            ),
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
        ],
      ),
    );
  }
}

class GroupEditor extends ConsumerStatefulWidget {
  final Map<String, dynamic>? group;
  const GroupEditor({super.key, this.group});
  @override
  ConsumerState<GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends ConsumerState<GroupEditor> {
  late String _visibility = widget.group?['visibility'] ?? 'public';
  late final _name = TextEditingController(text: widget.group?['name']);
  late final _description = TextEditingController(
    text: widget.group?['description'],
  );
  bool _busy = false;
  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.group == null ? 'Create group' : 'Edit group'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Choose who can see posts and members. Existing members stay in the group when privacy changes.',
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _visibility,
          decoration: const InputDecoration(labelText: 'Group privacy'),
          items: const [
            DropdownMenuItem(value: 'public', child: Text('Public')),
            DropdownMenuItem(value: 'private', child: Text('Private')),
          ],
          onChanged: _busy ? null : (v) => setState(() => _visibility = v!),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            _visibility == 'private'
                ? 'Anyone can find the group and request to join. Only approved members can see posts and the member list.'
                : 'Anyone signed in can see posts and members. People can join immediately.',
          ),
        ),
        TextField(
          controller: _name,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Group name'),
        ),
        TextField(
          controller: _description,
          maxLength: 2000,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  if (_name.text.trim().isEmpty ||
                      _description.text.trim().isEmpty) {
                    showMessage(context, 'Name and description are required');
                    return;
                  }
                  if (widget.group?['visibility'] == 'private' &&
                      _visibility == 'public') {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Make this group public?'),
                        content: const Text(
                          'Existing posts, comments and the member list will become visible to everyone signed in.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Make public'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !mounted) return;
                  }
                  setState(() => _busy = true);
                  try {
                    final api = ref.read(apiClientProvider);
                    final body = {
                      'name': _name.text.trim(),
                      'description': _description.text.trim(),
                      'visibility': _visibility,
                    };
                    if (widget.group == null) {
                      await api.post('/groups', body);
                    } else {
                      await api.put('/groups/${widget.group!['id']}', body);
                    }
                    if (!context.mounted) return;
                    ref.invalidate(apiDataProvider);
                    Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) showMessage(context, e);
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          child: Text(_busy ? 'Saving...' : 'Save group'),
        ),
      ],
    ),
  );
}

class GroupScreen extends ConsumerStatefulWidget {
  final int id;
  const GroupScreen({super.key, required this.id});
  @override
  ConsumerState<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends ConsumerState<GroupScreen> {
  final _post = TextEditingController();
  XFile? _photo;
  String? _uploadedPhoto;
  int _page = 1;
  bool _busy = false;
  @override
  void dispose() {
    _post.dispose();
    super.dispose();
  }

  Future<void> _action(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      if (method == 'POST') {
        if (path == '/groups/${widget.id}/posts' && _photo != null) {
          if (_uploadedPhoto == null) {
            final mime = await detectImageMimeType(_photo!.path);
            if (mime == null) {
              throw Exception('Choose a JPEG, PNG or WebP photo');
            }
            if (await _photo!.length() > 5 * 1024 * 1024) {
              throw Exception('Photo must be 5 MB or smaller');
            }
            final uploaded = await api.postMultipart(
              '/uploads',
              'image',
              _photo!.path,
              contentType: mime,
            );
            _uploadedPhoto = uploaded['url'] as String;
          }
          body = {...?body, 'image_url': _uploadedPhoto};
        }
        await api.post(path, body ?? {});
      } else if (method == 'PUT') {
        await api.put(path, body ?? {});
      } else {
        await api.delete(path);
      }
      if (!mounted) return;
      ref.invalidate(apiDataProvider);
      if (method == 'POST' && path == '/groups/${widget.id}/posts') {
        _post.clear();
        _photo = null;
        _uploadedPhoto = null;
      }
      if (method == 'DELETE' && path == '/groups/${widget.id}') {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value;
    final path = '/groups/${widget.id}?page=$_page';
    return Scaffold(
      appBar: AppBar(title: const Text('Group')),
      body: ApiView(
        path: path,
        builder: (data) {
          final own = data['owner_id'] == me?.id;
          final canView = data['can_view_posts'] != false;
          final pending =
              data['request_status'] == 'pending' &&
              data['visibility'] == 'private';
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(apiDataProvider(path));
              await ref.read(apiDataProvider(path).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Text(
                  data['name'],
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(data['description']),
                ProfileName(userId: data['owner_id'], name: data['owner_name']),
                Text(
                  '${data['visibility'] == 'private' ? 'Private' : 'Public'} \u2022 ${data['member_count']} members',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (!own)
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _action(
                                data['joined'] || pending ? 'DELETE' : 'PUT',
                                '/groups/${widget.id}/membership',
                              ),
                        child: Text(
                          data['joined']
                              ? 'Leave group'
                              : pending
                              ? 'Cancel join request'
                              : data['visibility'] == 'private'
                              ? 'Request to join'
                              : 'Join group',
                        ),
                      ),
                    if (canView)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupMembers(id: widget.id),
                          ),
                        ),
                        child: const Text('Members'),
                      ),
                    if (own)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupRequests(id: widget.id),
                          ),
                        ),
                        child: Text(
                          'Join requests (${data['pending_requests'] ?? 0})',
                        ),
                      ),
                    if (own)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupEditor(
                              group: Map<String, dynamic>.from(data),
                            ),
                          ),
                        ),
                        child: const Text('Edit'),
                      ),
                    if (own || me?.role == 'admin')
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () async {
                                if (await confirmDelete(
                                      context,
                                      'group and all posts',
                                    ) &&
                                    mounted) {
                                  await _action(
                                    'DELETE',
                                    '/groups/${widget.id}',
                                  );
                                }
                              },
                        child: const Text('Delete group'),
                      ),
                  ],
                ),
                if (!canView)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      pending
                          ? 'Your request is pending. Posts and members will be visible after the owner approves it.'
                          : data['request_status'] == 'rejected'
                          ? 'Your request was not approved. You can request to join again.'
                          : 'This is a private group. Request to join to see posts and members.',
                    ),
                  ),
                if (data['joined']) ...[
                  TextField(
                    controller: _post,
                    maxLength: 5000,
                    maxLines: 3,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      hintText: 'Share with this group',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_photo != null) ...[
                    NaturalImage(image: FileImage(File(_photo!.path))),
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _photo = null;
                              _uploadedPhoto = null;
                            }),
                      icon: const Icon(Icons.close),
                      label: const Text('Remove photo'),
                    ),
                  ],
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(_photo == null ? 'Add photo' : 'Change photo'),
                    onPressed: _busy
                        ? null
                        : () async {
                            try {
                              final photo = await ImagePicker().pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 80,
                              );
                              if (photo != null && mounted) {
                                setState(() {
                                  _photo = photo;
                                  _uploadedPhoto = null;
                                });
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showMessage(
                                  context,
                                  'Could not open gallery. Please try again.',
                                );
                              }
                            }
                          },
                  ),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () {
                            if (_post.text.trim().isEmpty && _photo == null) {
                              showMessage(context, 'Write something first');
                              return;
                            }
                            _action('POST', '/groups/${widget.id}/posts', {
                              'content': _post.text.trim(),
                            });
                          },
                    child: Text(_busy ? 'Working...' : 'Post'),
                  ),
                ],
                const Divider(height: 32),
                if (canView && (data['posts'] as List).isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No posts yet.'),
                  ),
                for (final post in data['posts'])
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              UserAvatar(
                                userId: post['user_id'],
                                name: post['author_name'],
                                imageUrl: post['author_avatar_url'],
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ProfileName(
                                  userId: post['user_id'],
                                  name: post['author_name'],
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(post['content']),
                          if (post['image_url'] != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: NaturalImage(
                                image: NetworkImage(
                                  ApiConfig.imageUrl(post['image_url']),
                                ),
                              ),
                            ),
                          Wrap(
                            spacing: 12,
                            children: [
                              TextButton.icon(
                                onPressed: _busy || !data['joined']
                                    ? null
                                    : () => _action(
                                        'POST',
                                        '/groups/${widget.id}/posts/${post['id']}/like',
                                      ),
                                icon: Icon(
                                  post['liked_by_me'] == 1 ||
                                          post['liked_by_me'] == true
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color:
                                      post['liked_by_me'] == 1 ||
                                          post['liked_by_me'] == true
                                      ? Colors.red
                                      : null,
                                ),
                                label: Text('${post['like_count'] ?? 0} likes'),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.mode_comment_outlined),
                                label: Text(
                                  '${post['comment_count'] ?? 0} comments',
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GroupCommentsScreen(
                                      groupId: widget.id,
                                      postId: post['id'],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (own ||
                              post['user_id'] == me?.id ||
                              me?.role == 'admin')
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      if (await confirmDelete(
                                            context,
                                            'group post',
                                          ) &&
                                          mounted) {
                                        await _action(
                                          'DELETE',
                                          '/groups/${widget.id}/posts/${post['id']}',
                                        );
                                      }
                                    },
                              child: const Text('Delete post'),
                            ),
                        ],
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
          );
        },
      ),
    );
  }
}

class GroupMembers extends ConsumerStatefulWidget {
  final int id;
  const GroupMembers({super.key, required this.id});
  @override
  ConsumerState<GroupMembers> createState() => _GroupMembersState();
}

class _GroupMembersState extends ConsumerState<GroupMembers> {
  int _page = 1;
  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value?.id;
    final path = '/groups/${widget.id}/members?page=$_page';
    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      body: ApiView(
        path: path,
        builder: (data) => ListView(
          children: [
            for (final member in data['members'])
              ListTile(
                leading: UserAvatar(
                  userId: member['id'],
                  name: member['name'],
                  imageUrl: member['avatar_url'],
                ),
                title: ProfileName(userId: member['id'], name: member['name']),
                subtitle: Text(
                  member['id'] == data['owner_id'] ? 'Owner' : member['role'],
                ),
                trailing: me == data['owner_id'] && member['id'] != me
                    ? IconButton(
                        tooltip: 'Remove member',
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: () async {
                          if (!await confirmDelete(context, 'membership') ||
                              !context.mounted) {
                            return;
                          }
                          try {
                            await ref
                                .read(apiClientProvider)
                                .delete(
                                  '/groups/${widget.id}/members/${member['id']}',
                                );
                            if (mounted) ref.invalidate(apiDataProvider);
                          } catch (e) {
                            if (context.mounted) showMessage(context, e);
                          }
                        },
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
    );
  }
}
