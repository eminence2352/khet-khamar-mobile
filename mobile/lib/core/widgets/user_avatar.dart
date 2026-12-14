import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../../features/profile/screens/public_profile_screen.dart';

/// One identity treatment across the app; Flutter's image cache reuses decoded photos.
class UserAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double radius;
  final VoidCallback? onTap;
  final int? userId;

  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 22,
    this.onTap,
    this.userId,
  });

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return words.isEmpty
        ? '?'
        : words.take(2).map((p) => p.characters.first).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final action =
        onTap ??
        (userId == null ? null : () => openPublicProfile(context, userId!));
    final photo = imageUrl?.trim();
    final fallback = Center(
      child: Text(
        _initials,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: radius * .67,
          fontWeight: FontWeight.w700,
          color: colors.onPrimaryContainer,
        ),
      ),
    );
    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: photo == null || photo.isEmpty
          ? fallback
          : Image.network(
              ApiConfig.imageUrl(photo),
              fit: BoxFit.cover,
              cacheWidth: (radius * 2 * MediaQuery.devicePixelRatioOf(context))
                  .ceil(),
              excludeFromSemantics: true,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : fallback,
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
    return Semantics(
      image: true,
      button: action != null,
      label: userId != null
          ? 'View $name profile'
          : onTap == null
          ? '$name profile photo'
          : 'Change profile photo',
      child: action == null
          ? ExcludeSemantics(child: avatar)
          : InkWell(
              onTap: action,
              customBorder: const CircleBorder(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: ExcludeSemantics(child: avatar),
                ),
              ),
            ),
    );
  }
}
