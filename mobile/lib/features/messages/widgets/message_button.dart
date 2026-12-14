import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/messages_provider.dart';
import '../screens/inbox_screen.dart';

class MessageButton extends ConsumerWidget {
  const MessageButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(messagesProvider.select((s) => s.unread));
    return IconButton(
      tooltip: unread > 0 ? 'Messages, $unread unread' : 'Messages',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const InboxScreen()),
      ),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          child: Icon(
            unread > 0
                ? Icons.chat_bubble_rounded
                : Icons.chat_bubble_outline_rounded,
            key: ValueKey(unread > 0),
          ),
        ),
      ),
    );
  }
}
