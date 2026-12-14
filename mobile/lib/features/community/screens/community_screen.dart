import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';
import '../../feed/screens/post_list_screen.dart';
import '../../messages/screens/chat_screen.dart';

enum CommunityTab { discover, connections, requests }

class CommunityScreen extends ConsumerStatefulWidget {
  final CommunityTab initialTab;
  const CommunityScreen({super.key, this.initialTab = CommunityTab.discover});
  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  final _search = TextEditingController();
  late CommunityTab _tab = widget.initialTab;
  bool get _connections => _tab != CommunityTab.discover;
  bool _busy = false;
  int _page = 1;
  String _query = '';
  @override
  void dispose() {
    _search.dispose();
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
        await api.post(path, body ?? {});
      } else if (method == 'PUT') {
        await api.put(path, body ?? {});
      } else {
        await api.delete(path);
      }
      if (mounted) ref.invalidate(apiDataProvider);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value?.id;
    final path = _connections
        ? '/community/connections?page=$_page&status=${_tab == CommunityTab.connections ? 'accepted' : 'pending'}'
        : '/community/people?page=$_page&q=${Uri.encodeQueryComponent(_query)}';
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<CommunityTab>(
                segments: const [
                  ButtonSegment(
                    value: CommunityTab.discover,
                    label: Text('Discover'),
                  ),
                  ButtonSegment(
                    value: CommunityTab.connections,
                    label: Text('Connections'),
                  ),
                  ButtonSegment(
                    value: CommunityTab.requests,
                    label: Text('Requests'),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (v) => setState(() {
                  _tab = v.first;
                  _page = 1;
                }),
              ),
            ),
          ),
          if (!_connections)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search people',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () => setState(() {
                      _query = _search.text.trim();
                      _page = 1;
                    }),
                  ),
                ),
                onSubmitted: (v) => setState(() {
                  _query = v.trim();
                  _page = 1;
                }),
              ),
            ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ApiView(
              path: path,
              builder: (data) {
                final rows =
                    data[_connections ? 'connections' : 'people'] as List;
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(apiDataProvider(path));
                    await ref.read(apiDataProvider(path).future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (rows.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Text('No people found.'),
                        ),
                      for (final row in rows) _person(row, me),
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
          ),
        ],
      ),
    );
  }

  Widget _person(dynamic row, int? me) {
    final int personId = _connections ? row['person_id'] : row['id'];
    final connectionId = _connections ? row['id'] : row['connection_id'];
    final status = _connections ? row['status'] : row['connection_status'];
    final incoming = status == 'pending' && row['requester_id'] != me;
    final following = row['following'] == 1 || row['following'] == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  userId: personId,
                  name: row['name'],
                  imageUrl: row['avatar_url'],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ProfileName(
                    userId: personId,
                    name: row['name'],
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            Text('${row['role']} • ${row['district'] ?? 'District not set'}'),
            if (status != null)
              Text(
                status == 'accepted'
                    ? 'Connected'
                    : incoming
                    ? 'Incoming request'
                    : 'Request sent',
              ),
            Wrap(
              spacing: 8,
              children: [
                if (status == 'accepted')
                  FilledButton.tonal(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ChatScreen(userId: personId, name: row['name']),
                      ),
                    ),
                    child: const Text('Message'),
                  ),
                if (connectionId == null)
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _action('POST', '/community/connections', {
                            'user_id': personId,
                          }),
                    child: const Text('Connect'),
                  ),
                if (incoming)
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _action(
                            'PUT',
                            '/community/connections/$connectionId',
                            {'action': 'accept'},
                          ),
                    child: const Text('Accept'),
                  ),
                if (connectionId != null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _action(
                            'DELETE',
                            '/community/connections/$connectionId',
                          ),
                    child: Text(
                      status == 'accepted'
                          ? 'Disconnect'
                          : incoming
                          ? 'Decline'
                          : 'Cancel request',
                    ),
                  ),
                if (!_connections)
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _action(
                            following ? 'DELETE' : 'PUT',
                            '/community/follows/$personId',
                          ),
                    child: Text(following ? 'Unfollow' : 'Follow'),
                  ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PostListScreen(
                        title: row['name'],
                        query: 'userId=$personId',
                      ),
                    ),
                  ),
                  child: const Text('Posts'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ReportScreen(userId: personId, name: row['name']),
                    ),
                  ),
                  child: const Text('Report'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ReportScreen extends ConsumerStatefulWidget {
  final int userId;
  final String name;
  const ReportScreen({super.key, required this.userId, required this.name});
  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _reason = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Report ${widget.name}')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _reason,
          maxLines: 6,
          maxLength: 1000,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'What happened?',
            border: OutlineInputBorder(),
          ),
        ),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  if (_reason.text.trim().isEmpty) {
                    showMessage(context, 'Please explain the issue');
                    return;
                  }
                  setState(() => _busy = true);
                  try {
                    await ref.read(apiClientProvider).post(
                      '/community/reports',
                      {'user_id': widget.userId, 'reason': _reason.text.trim()},
                    );
                    if (!context.mounted) return;
                    showMessage(context, 'Report sent for admin review');
                    Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) showMessage(context, e);
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          child: Text(_busy ? 'Submitting...' : 'Submit report'),
        ),
      ],
    ),
  );
}
