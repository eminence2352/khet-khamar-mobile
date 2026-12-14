import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/providers/feed_provider.dart';
import '../model/user_profile.dart';
import '../providers/profile_providers.dart';
import 'profile_photo_sheet.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  final UserProfile profile;
  const EditProfileScreen({super.key, required this.profile});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _district = TextEditingController(text: widget.profile.district);
  bool _busy = false;
  @override
  void dispose() {
    _name.dispose();
    _district.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile')),
    body: AppContent(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: UserAvatar(
              name: widget.profile.name,
              imageUrl: ref.watch(myProfileProvider).valueOrNull?.avatarUrl,
              radius: 42,
              onTap: () => showProfilePhotoSheet(
                context,
                ref.read(myProfileProvider).valueOrNull ?? widget.profile,
              ),
            ),
          ),
          TextButton(
            onPressed: () => showProfilePhotoSheet(
              context,
              ref.read(myProfileProvider).valueOrNull ?? widget.profile,
            ),
            child: const Text('Change photo'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          TextField(
            controller: _district,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'District (optional)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    if (_name.text.trim().isEmpty) {
                      showMessage(context, 'Name is required');
                      return;
                    }
                    setState(() => _busy = true);
                    try {
                      await ref.read(apiClientProvider).put('/users/me', {
                        'name': _name.text.trim(),
                        'district': _district.text.trim(),
                      });
                      if (!context.mounted) return;
                      ref.invalidate(myProfileProvider);
                      ref.invalidate(myPostsProvider);
                      ref.invalidate(feedProvider);
                      ref.invalidate(apiDataProvider);
                      Navigator.pop(context);
                    } catch (e) {
                      if (context.mounted) showMessage(context, e);
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: Text(_busy ? 'Saving...' : 'Save changes'),
          ),
        ],
      ),
    ),
  );
}
