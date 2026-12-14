import '../../../core/widgets/app_motion.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../profile/screens/public_profile_screen.dart';
import '../../marketplace/screens/listing_detail.dart';
import '../providers/messages_provider.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../profile/providers/profile_providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final int userId;
  final int? threadId;
  final String name;
  const ChatScreen({
    super.key,
    required this.userId,
    required this.name,
    this.threadId,
  });
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver, RouteAware {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  Timer? _timer;
  bool _loading = false,
      _sending = false,
      _initial = true,
      _hasOlder = false,
      _canSend = false;
  String? _error;
  int? _lastFetched;
  Map<String, dynamic>? _thread;
  bool _visible = true;
  String get _key => conversationKey(widget.userId, widget.threadId);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) appRouteObserver.subscribe(this, route);
  }

  @override
  void didPush() {
    _visible = true;
    activeConversation.value = _key;
  }

  @override
  void didPopNext() {
    _visible = true;
    activeConversation.value = _key;
    _load();
    _startTimer();
  }

  @override
  void didPushNext() {
    _visible = false;
    _timer?.cancel();
    if (activeConversation.value == _key) activeConversation.value = null;
  }

  @override
  void didPop() {
    _visible = false;
    if (activeConversation.value == _key) activeConversation.value = null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_visible) {
        activeConversation.value = _key;
        _load();
        _startTimer();
      }
    } else {
      _timer?.cancel();
      if (activeConversation.value == _key) activeConversation.value = null;
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    if (activeConversation.value == _key) activeConversation.value = null;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool older = false}) async {
    if (_loading || !_visible) return;
    _loading = true;
    final initial = _initial;
    final atBottom = !_scroll.hasClients || _scroll.position.extentAfter < 100;
    final oldOffset = _scroll.hasClients ? _scroll.offset : 0.0;
    final oldExtent = _scroll.hasClients
        ? _scroll.position.maxScrollExtent
        : 0.0;
    final cursor = older && _messages.isNotEmpty
        ? '?before=${_messages.first['id']}'
        : _lastFetched == null
        ? ''
        : '?after=$_lastFetched';
    try {
      final api = ref.read(apiClientProvider);
      final scope = widget.threadId == null
          ? ''
          : '${cursor.isEmpty ? '?' : '&'}thread_id=${widget.threadId}';
      final data = await api.get('/messages/${widget.userId}$cursor$scope');
      if (!mounted) return;
      final ids = _messages.map((m) => m['id']).toSet();
      final incoming = (data['messages'] as List)
          .map((m) => Map<String, dynamic>.from(m))
          .where((m) => !ids.contains(m['id']))
          .toList();
      setState(() {
        if (older) {
          _messages.insertAll(0, incoming);
        } else {
          _messages.addAll(incoming);
          if ((data['messages'] as List).isNotEmpty) {
            _lastFetched = data['messages'].last['id'];
          }
        }
        _messages.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
        if (initial || older) _hasOlder = data['hasMore'];
        _canSend = data['can_send'];
        _thread = data['thread'] == null
            ? null
            : Map<String, dynamic>.from(data['thread']);
        _initial = false;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        if (older) {
          _scroll.jumpTo(
            (oldOffset + _scroll.position.maxScrollExtent - oldExtent).clamp(
              0.0,
              _scroll.position.maxScrollExtent,
            ),
          );
        } else if (atBottom) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
      if (_lastFetched != null &&
          _visible &&
          (WidgetsBinding.instance.lifecycleState == null ||
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed)) {
        await api.put('/messages/${widget.userId}/read', {
          'through_id': _lastFetched,
          'thread_id': widget.threadId,
        });
        if (mounted) await ref.read(messagesProvider.notifier).refresh();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      _loading = false;
    }
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final result = await ref.read(apiClientProvider).post(
        '/messages/${widget.userId}',
        {'content': content, 'thread_id': widget.threadId},
      );
      if (!mounted) return;
      setState(() {
        if (!_messages.any((m) => m['id'] == result['id'])) {
          _messages.add(Map<String, dynamic>.from(result));
        }
        _messages.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
        _text.clear();
      });
      ref.invalidate(apiDataProvider);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).value?.id;
    return Scaffold(
      appBar: AppBar(
        title: ProfileName(userId: widget.userId, name: widget.name),
      ),
      body: Column(
        children: [
          if (_thread != null)
            GlassSurface(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(
                  Icons.storefront_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(
                  _thread!['title'],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _thread!['status'] == 'deleted'
                      ? 'Marketplace · Listing removed'
                      : _thread!['status'] == 'sold'
                      ? 'Marketplace · Sold'
                      : 'Marketplace · About this item',
                ),
                trailing: _thread!['listing_id'] == null
                    ? null
                    : const Icon(Icons.chevron_right_rounded),
                onTap: _thread!['listing_id'] == null
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ListingDetail(id: _thread!['listing_id']),
                        ),
                      ),
              ),
            ),
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              actions: [
                TextButton(
                  onPressed: () => _load(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          if (_initial && _error == null) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                if (_hasOlder)
                  TextButton(
                    onPressed: () => _load(older: true),
                    child: const Text('Load older messages'),
                  ),
                if (!_initial && _messages.isEmpty)
                  const Center(child: Text('Start the conversation.')),
                for (final m in _messages)
                  Align(
                    alignment: m['sender_id'] == me
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * .78,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: m['sender_id'] == me
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m['content'],
                            style: TextStyle(
                              color: m['sender_id'] == me
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            m['created_at']
                                .toString()
                                .replaceFirst('T', ' ')
                                .substring(0, 16),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: m['sender_id'] == me
                                      ? Theme.of(context).colorScheme.onPrimary
                                            .withValues(alpha: .8)
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!_initial && !_canSend)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                widget.threadId == null
                    ? 'Connect with this person to send messages.'
                    : 'Messaging is unavailable for this account.',
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      enabled: _canSend && !_sending,
                      maxLength: 2000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Message',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Send',
                    onPressed: _canSend && !_sending ? _send : null,
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
