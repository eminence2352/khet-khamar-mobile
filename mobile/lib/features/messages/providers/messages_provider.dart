import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/http_client.dart';
import '../../../core/providers/app_providers.dart';

// Set only by the visible chat route. Keeps alerts/read receipts out of hidden chats.
final activeConversation = ValueNotifier<String?>(null);
String conversationKey(int userId, int? threadId) =>
    '$userId:${threadId ?? 'personal'}';

class MessageSummary {
  final int unread;
  final Map<String, dynamic>? latest;
  final bool initialized;
  const MessageSummary({
    this.unread = 0,
    this.latest,
    this.initialized = false,
  });
}

final messagesProvider =
    StateNotifierProvider.autoDispose<MessagesNotifier, MessageSummary>((ref) {
      ref.watch(sessionEpochProvider);
      return MessagesNotifier(ref.read(apiClientProvider));
    });

class MessagesNotifier extends StateNotifier<MessageSummary>
    with WidgetsBindingObserver {
  final ApiClient api;
  Timer? _timer;
  Future<void>? _pending;
  MessagesNotifier(this.api) : super(const MessageSummary()) {
    WidgetsBinding.instance.addObserver(this);
    final phase = WidgetsBinding.instance.lifecycleState;
    if (phase == null || phase == AppLifecycleState.resumed) _start();
  }
  void _start() {
    _timer?.cancel();
    unawaited(refresh());
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(refresh()),
    );
  }

  Future<void> refresh() =>
      _pending ??= _fetch().whenComplete(() => _pending = null);
  Future<void> _fetch() async {
    try {
      final result = await api.get('/messages/unread');
      if (!mounted) return;
      state = MessageSummary(
        unread: (result['unread'] as num).toInt(),
        latest: result['latest'] == null
            ? null
            : Map<String, dynamic>.from(result['latest']),
        initialized: true,
      );
    } catch (_) {
      /* Keep the last count. The inbox offers visible retry on failure. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
