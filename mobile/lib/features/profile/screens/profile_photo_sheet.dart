import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/utils/mime_detector.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/providers/feed_provider.dart';
import '../model/user_profile.dart';
import '../providers/profile_providers.dart';

typedef ProfilePhotoPicker = Future<XFile?> Function();
final profilePhotoPickerProvider = Provider<ProfilePhotoPicker>((ref) {
  return () => ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 88,
  );
});

Future<void> showProfilePhotoSheet(BuildContext context, UserProfile profile) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ProfilePhotoSheet(profile: profile),
  );
}

class ProfilePhotoSheet extends ConsumerStatefulWidget {
  final UserProfile profile;
  const ProfilePhotoSheet({super.key, required this.profile});

  @override
  ConsumerState<ProfilePhotoSheet> createState() => _ProfilePhotoSheetState();
}

class _ProfilePhotoSheetState extends ConsumerState<ProfilePhotoSheet> {
  XFile? _selected;
  String? _mimeType;
  String? _error;
  bool _busy = false;
  bool _picking = false;

  Future<void> _choose() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await ref.read(profilePhotoPickerProvider)();
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Choose a photo smaller than 5 MB.');
      }
      final mime = await detectImageMimeType(file.path);
      if (mime == null) {
        throw const FormatException('Choose a JPEG, PNG or WebP photo.');
      }
      if (mounted) {
        setState(() {
          _selected = file;
          _mimeType = mime;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Could not open that photo. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save({bool remove = false}) async {
    if (_busy || (!remove && _selected == null)) return;
    if (remove) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remove profile photo?'),
          content: const Text('Your initials will appear in its place.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep photo'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    final session = ref.read(sessionEpochProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(userApiProvider);
      if (remove) {
        await api.removePhoto();
      } else {
        await api.uploadPhoto(_selected!.path, _mimeType!);
      }
      if (!mounted || session != ref.read(sessionEpochProvider)) return;
      ref.invalidate(myProfileProvider);
      ref.invalidate(myPostsProvider);
      ref.invalidate(feedProvider);
      ref.invalidate(apiDataProvider);
      showMessage(
        context,
        remove ? 'Profile photo removed' : 'Profile photo updated',
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          4,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Profile photo',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            Center(
              child: selected == null
                  ? UserAvatar(
                      name: widget.profile.name,
                      imageUrl: widget.profile.avatarUrl,
                      radius: 64,
                    )
                  : ClipOval(
                      child: Image.file(
                        File(selected.path),
                        width: 128,
                        height: 128,
                        fit: BoxFit.cover,
                        cacheWidth:
                            (128 * MediaQuery.devicePixelRatioOf(context))
                                .ceil(),
                        semanticLabel: 'New profile photo preview',
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(
                              width: 128,
                              height: 128,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              selected == null
                  ? 'Let your community recognize you.'
                  : 'This is how your photo will appear.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_busy) ...[
              const LinearProgressIndicator(
                semanticsLabel: 'Updating profile photo',
              ),
              const SizedBox(height: 16),
            ],
            if (selected != null) ...[
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(_busy ? 'Saving photo…' : 'Use this photo'),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: _busy || _picking ? null : _choose,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _picking
                    ? 'Opening gallery…'
                    : selected == null
                    ? 'Choose from gallery'
                    : 'Choose another photo',
              ),
            ),
            if (selected == null && widget.profile.avatarUrl != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _busy ? null : () => _save(remove: true),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove photo'),
              ),
            ],
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            const SizedBox(height: 4),
            Text(
              'JPEG, PNG or WebP · Up to 5 MB',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
