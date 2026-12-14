import '../../messages/widgets/message_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';

import '../model/user_profile.dart';
import '../providers/profile_providers.dart';
import '../../feed/widgets/post_card.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';
import 'profile_photo_sheet.dart';
import '../../messages/screens/inbox_screen.dart';
import '../../groups/screens/groups_screen.dart';
import '../../community/screens/community_screen.dart';
import '../../community/screens/notifications_screen.dart';
import '../../feed/screens/post_list_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final profile = ref.read(myProfileProvider).value;
    if (profile == null) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(myPostsProvider(profile.id).notifier).loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Widget? _roleChip(BuildContext context, String role) {
    String label;
    switch (role) {
      case 'seller':
        label = 'Seller';
        break;
      case 'expert':
        label = 'Expert';
        break;
      default:
        return null; // basic (and admin, which doesn't use this app) gets no chip
    }
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          const MessageButton(),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
        ],
      ),
      body: AppContent(
        child: profileAsync.when(
          data: (profile) => _ProfileBody(
            profile: profile,
            scrollController: _scrollController,
            roleChip: _roleChip(context, profile.role),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Failed to load profile: $error'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(myProfileProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final UserProfile profile;
  final ScrollController scrollController;
  final Widget? roleChip;

  const _ProfileBody({
    required this.profile,
    required this.scrollController,
    required this.roleChip,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsState = ref.watch(myPostsProvider(profile.id));

    if (postsState.error != null && postsState.posts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ProfileHeader(profile: profile, roleChip: roleChip),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text('Failed to load posts: ${postsState.error}'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref
                      .read(myPostsProvider(profile.id).notifier)
                      .loadFirstPage(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final showLoadingOnly = postsState.isLoading && postsState.posts.isEmpty;
    final showEmptyMessage = !showLoadingOnly && postsState.posts.isEmpty;
    final contentCount = showLoadingOnly || showEmptyMessage
        ? 1
        : postsState.posts.length + (postsState.hasMore ? 1 : 0);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(myPostsProvider(profile.id).notifier).loadFirstPage();
        ref.invalidate(myProfileProvider);
      },
      child: ListView.builder(
        controller: scrollController,
        key: const PageStorageKey('profile-scroll'),
        padding: const EdgeInsets.only(bottom: 24),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: 1 + contentCount, // +1 for header
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ProfileHeader(profile: profile, roleChip: roleChip);
          }

          final postIndex = index - 1;

          if (showLoadingOnly) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (showEmptyMessage) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No posts yet')),
            );
          }

          if (postIndex >= postsState.posts.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: postsState.error == null
                    ? const CircularProgressIndicator()
                    : TextButton.icon(
                        onPressed: () => ref
                            .read(myPostsProvider(profile.id).notifier)
                            .loadNextPage(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try loading more posts'),
                      ),
              ),
            );
          }

          final post = postsState.posts[postIndex];
          return PostCard(
            post: post,
            onToggleLike: () => ref
                .read(myPostsProvider(profile.id).notifier)
                .toggleLike(post.id),
          );
        },
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final Widget? roleChip;

  const _ProfileHeader({required this.profile, required this.roleChip});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GlassSurface(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      UserAvatar(
                        name: profile.name,
                        imageUrl: profile.avatarUrl,
                        radius: 48,
                        onTap: () => showProfilePhotoSheet(context, profile),
                      ),
                      Positioned(
                        right: -8,
                        bottom: -8,
                        child: IconButton.filled(
                          tooltip: 'Change photo',
                          onPressed: () =>
                              showProfilePhotoSheet(context, profile),
                          icon: const Icon(Icons.camera_alt_outlined, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  profile.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (profile.district?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    profile.district!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                if (roleChip != null) Center(child: roleChip!),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(profile: profile),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassSurface(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                _ActionTile(
                  icon: Icons.bookmark_border,
                  label: 'Saved Posts',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PostListScreen(
                        title: 'Saved posts',
                        query: 'saved=true',
                      ),
                    ),
                  ),
                ),
                _ActionTile(
                  icon: Icons.chat_bubble_outline,
                  label: 'Messages',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InboxScreen()),
                  ),
                ),
                _ActionTile(
                  icon: Icons.groups_outlined,
                  label: 'Groups',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GroupsScreen()),
                  ),
                ),
                _ActionTile(
                  icon: Icons.notifications_none,
                  label: 'Notifications',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
                _ActionTile(
                  icon: Icons.person_add_alt,
                  label: 'Community',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CommunityScreen()),
                  ),
                ),
                _ActionTile(
                  icon: Icons.help_outline,
                  label: 'Help & Support',
                  onTap: () => showDialog(
                    context: context,
                    builder: (context) => const AlertDialog(
                      title: Text('Using Khet-Khamar'),
                      content: Text(
                        'Share farming questions in the feed. Enable Ask experts when you need help. Connect with farmers through Community. Apply for seller or expert access in Settings. Report problematic accounts from Community. The laptop API and database must stay running during local testing.',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Posts',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;

  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
    );
  }
}
