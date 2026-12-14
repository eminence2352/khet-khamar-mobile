import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/http_client.dart';
import '../../../core/providers/app_providers.dart';

class NotificationState {
  final List<Map<String, dynamic>> items;
  final int unread, page;
  final bool loading, hasMore;
  final String? error;
  const NotificationState({
    this.items = const [],
    this.unread = 0,
    this.page = 1,
    this.loading = true,
    this.hasMore = false,
    this.error,
  });
}

final notificationsProvider =
    StateNotifierProvider.autoDispose<NotificationsNotifier, NotificationState>(
      (ref) {
        ref.watch(sessionEpochProvider);
        return NotificationsNotifier(ref.read(apiClientProvider));
      },
    );

class NotificationsNotifier extends StateNotifier<NotificationState>
    with WidgetsBindingObserver {
  final ApiClient api;
  final Duration interval;
  Timer? _timer;
  Future<void>? _pending;
  int _revision = 0;
  NotificationsNotifier(this.api, {this.interval = const Duration(seconds: 5)})
    : super(const NotificationState()) {
    WidgetsBinding.instance.addObserver(this);
    final phase = WidgetsBinding.instance.lifecycleState;
    if (phase == null || phase == AppLifecycleState.resumed) _start();
  }
  void _start() {
    _timer?.cancel();
    unawaited(refresh());
    _timer = Timer.periodic(interval, (_) => unawaited(refresh()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) _start();
  }

  Future<void> refresh() {
    if (!mounted) return Future.value();
    return _pending ??= _fetch().whenComplete(() => _pending = null);
  }

  Future<void> _fetch() async {
    final revision = _revision, page = state.page;
    try {
      final data = await api.get('/community/notifications?page=$page');
      if (!mounted || revision != _revision) return;
      state = NotificationState(
        items: (data['notifications'] as List)
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
        unread: (data['unread'] as num).toInt(),
        page: page,
        hasMore: data['hasMore'] == true,
        loading: false,
      );
    } catch (e) {
      if (!mounted || revision != _revision) return;
      state = NotificationState(
        items: state.items,
        unread: state.unread,
        page: page,
        hasMore: state.hasMore,
        loading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> setPage(int page) async {
    await _pending;
    if (!mounted) return;
    _revision++;
    state = NotificationState(page: page, unread: state.unread);
    await refresh();
  }

  Future<void> markRead({int? id, bool read = true}) async {
    await api.put('/community/notifications/read', {'id': id, 'is_read': read});
    if (!mounted) return;
    _revision++;
    var unread = state.unread;
    final items = state.items.map((row) {
      if (id != null && row['id'] != id) return row;
      final wasRead = row['is_read'] == 1 || row['is_read'] == true;
      if (wasRead != read) unread += read ? -1 : 1;
      return {...row, 'is_read': read ? 1 : 0};
    }).toList();
    if (id == null && read) unread = 0;
    state = NotificationState(
      items: items,
      unread: unread < 0 ? 0 : unread,
      page: state.page,
      hasMore: state.hasMore,
      loading: false,
    );
  }

  Future<void> remove(int id) async {
    await api.delete('/community/notifications/$id');
    if (!mounted) return;
    _revision++;
    final removedUnread = state.items
        .where(
          (row) =>
              row['id'] == id && row['is_read'] != 1 && row['is_read'] != true,
        )
        .length;
    state = NotificationState(
      items: state.items.where((row) => row['id'] != id).toList(),
      unread: (state.unread - removedUnread).clamp(0, 1 << 30),
      page: state.page,
      hasMore: state.hasMore,
      loading: false,
    );
    await _pending;
    if (mounted) await refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
