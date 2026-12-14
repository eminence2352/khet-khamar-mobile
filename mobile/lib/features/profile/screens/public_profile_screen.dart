import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/widgets/post_card.dart';
import '../../marketplace/screens/listing_detail.dart';
import '../../marketplace/screens/seller_reviews.dart';
import '../../marketplace/widgets/listing_card.dart';
import '../../messages/screens/chat_screen.dart';
import '../providers/profile_providers.dart';

void openPublicProfile(BuildContext context, int userId) => Navigator.of(
  context,
).push(MaterialPageRoute(builder: (_) => PublicProfileScreen(userId: userId)));

class ProfileName extends StatelessWidget {
  final int userId;
  final String name;
  final TextStyle? style;
  const ProfileName({
    super.key,
    required this.userId,
    required this.name,
    this.style,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'View $name profile',
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openPublicProfile(context, userId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          name,
          style: style ?? Theme.of(context).textTheme.titleMedium,
        ),
      ),
    ),
  );
}

class PublicProfileScreen extends ConsumerStatefulWidget {
  final int userId;
  const PublicProfileScreen({super.key, required this.userId});
  @override
  ConsumerState<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState extends ConsumerState<PublicProfileScreen> {
  bool _busy = false, _listings = false;
  int _listingPage = 1;
  String get _path => '/users/${widget.userId}';
  Future<void> _connect(Map<String, dynamic>? connection, int? me) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      if (connection == null) {
        await api.post('/community/connections', {'user_id': widget.userId});
      } else if (connection['status'] == 'pending' &&
          connection['requester_id'] != me) {
        await api.put('/community/connections/${connection['id']}', {
          'action': 'accept',
        });
      } else {
        if (connection['status'] == 'accepted' &&
            !await confirmDelete(context, 'connection')) {
          return;
        }
        await api.delete('/community/connections/${connection['id']}');
      }
      if (mounted) ref.invalidate(apiDataProvider);
    } catch (e) {
      if (mounted) {
        showMessage(context, e);
        ref.invalidate(apiDataProvider(_path));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value?.id;
    final posts = ref.watch(myPostsProvider(widget.userId));
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ApiView(
        path: _path,
        builder: (data) {
          final connection = data['connection'] == null
              ? null
              : Map<String, dynamic>.from(data['connection']);
          final connected = connection?['status'] == 'accepted';
          final own = me == widget.userId;
          final incoming =
              connection?['status'] == 'pending' &&
              connection?['requester_id'] != me;
          final seller = ['seller', 'admin'].contains(data['role']);
          return AppContent(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(apiDataProvider(_path));
                await ref
                    .read(myPostsProvider(widget.userId).notifier)
                    .loadFirstPage();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  GlassSurface(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: UserAvatar(
                            name: data['name'],
                            imageUrl: data['avatar_url'],
                            radius: 42,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          data['name'],
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            Text(
                              '${data['role']}'.toUpperCase(),
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if ((data['district'] ?? '').toString().isNotEmpty)
                              Text(data['district']),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${data['post_count']} posts · ${data['listing_count']} active listings',
                        ),
                        if (DateTime.tryParse('${data['created_at']}')
                            case final joined?)
                          Text(
                            'Member since ${joined.year}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (!own) ...[
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _connect(connection, me),
                                icon: Icon(
                                  connected
                                      ? Icons.check_circle_rounded
                                      : Icons.person_add_alt_1_rounded,
                                ),
                                label: Text(
                                  _busy
                                      ? 'Updating…'
                                      : connected
                                      ? 'Connected'
                                      : incoming
                                      ? 'Accept request'
                                      : connection != null
                                      ? 'Cancel request'
                                      : 'Connect',
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: connected
                                    ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatScreen(
                                            userId: widget.userId,
                                            name: data['name'],
                                          ),
                                        ),
                                      )
                                    : null,
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                ),
                                label: const Text('Message'),
                              ),
                              if (incoming)
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          setState(() => _busy = true);
                                          try {
                                            await ref
                                                .read(apiClientProvider)
                                                .delete(
                                                  '/community/connections/${connection!['id']}',
                                                );
                                            if (mounted) {
                                              ref.invalidate(apiDataProvider);
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              showMessage(context, e);
                                            }
                                          } finally {
                                            if (mounted) {
                                              setState(() => _busy = false);
                                            }
                                          }
                                        },
                                  child: const Text('Decline'),
                                ),
                            ],
                          ),
                          if (!connected)
                            const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: Text(
                                'Connect to send a personal message.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                        if (seller)
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SellerReviews(
                                  sellerId: widget.userId,
                                  sellerName: data['name'],
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.star_outline_rounded),
                            label: const Text('Seller reviews'),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Posts'),
                          selected: !_listings,
                          onSelected: (_) => setState(() => _listings = false),
                        ),
                        if (seller)
                          ChoiceChip(
                            label: const Text('Listings'),
                            selected: _listings,
                            onSelected: (_) => setState(() => _listings = true),
                          ),
                      ],
                    ),
                  ),
                  if (_listings)
                    ApiView(
                      path:
                          '/listings?sellerId=${widget.userId}&page=$_listingPage',
                      builder: (list) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            if ((list['listings'] as List).isEmpty)
                              const AppEmptyState(
                                icon: Icons.storefront_outlined,
                                title: 'No active listings',
                                message: 'New items will appear here.',
                              ),
                            for (final item in list['listings'])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ListingCard(
                                  listing: Map<String, dynamic>.from(item),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ListingDetail(id: item['id']),
                                    ),
                                  ),
                                ),
                              ),
                            PageControls(
                              page: _listingPage,
                              hasMore: list['hasMore'],
                              onChanged: (p) =>
                                  setState(() => _listingPage = p),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    if (posts.isLoading && posts.posts.isEmpty)
                      const Center(child: CircularProgressIndicator()),
                    if (posts.error != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(posts.error!),
                      ),
                    if (!posts.isLoading &&
                        posts.posts.isEmpty &&
                        posts.error == null)
                      const AppEmptyState(
                        icon: Icons.article_outlined,
                        title: 'No posts yet',
                        message:
                            'Posts shared with the community will appear here.',
                      ),
                    for (final post in posts.posts)
                      PostCard(
                        key: ValueKey(post.id),
                        post: post,
                        onToggleLike: () => ref
                            .read(myPostsProvider(widget.userId).notifier)
                            .toggleLike(post.id),
                      ),
                    if (posts.hasMore)
                      TextButton(
                        onPressed: posts.isLoadingMore
                            ? null
                            : () => ref
                                  .read(myPostsProvider(widget.userId).notifier)
                                  .loadNextPage(),
                        child: const Text('Load more'),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
