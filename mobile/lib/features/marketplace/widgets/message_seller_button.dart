import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/app_motion.dart';
import '../../messages/screens/chat_screen.dart';

class MessageSellerButton extends ConsumerStatefulWidget {
  final int listingId;
  final String sellerName;
  const MessageSellerButton({
    super.key,
    required this.listingId,
    required this.sellerName,
  });
  @override
  ConsumerState<MessageSellerButton> createState() =>
      _MessageSellerButtonState();
}

class _MessageSellerButtonState extends ConsumerState<MessageSellerButton> {
  bool _busy = false;
  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .post('/messages/marketplace/${widget.listingId}', {});
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            userId: result['user_id'],
            name: widget.sellerName,
            threadId: result['thread_id'],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PressFeedback(
    child: FilledButton.icon(
      onPressed: _busy ? null : _open,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chat_bubble_outline_rounded),
      label: Text(_busy ? 'Opening conversation…' : 'Message seller'),
    ),
  );
}
