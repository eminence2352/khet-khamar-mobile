import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../feed/providers/feed_provider.dart';
import '../model/user_profile.dart';

final myProfileProvider = FutureProvider<UserProfile>((ref) {
  ref.watch(sessionEpochProvider);
  return ref.read(userApiProvider).getMe();
});

final myPostsProvider = StateNotifierProvider.autoDispose
    .family<FeedNotifier, FeedState, int>((ref, userId) {
      ref.watch(sessionEpochProvider);
      final notifier = FeedNotifier(
        ref.read(postApiProvider),
        ref,
        userId: userId,
      );
      ref.listen(postChangeProvider, (_, change) {
        if (change != null) notifier.applyChange(change);
      });
      return notifier;
    });
