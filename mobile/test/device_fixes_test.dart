import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khet_khamar/core/network/http_client.dart';
import 'package:khet_khamar/core/providers/app_providers.dart';
import 'package:khet_khamar/core/widgets/api_view.dart';
import 'package:khet_khamar/core/widgets/natural_image.dart';
import 'package:khet_khamar/features/community/screens/notifications_screen.dart';
import 'package:khet_khamar/features/community/screens/community_screen.dart';
import 'package:khet_khamar/features/community/widgets/notification_button.dart';
import 'package:khet_khamar/features/feed/screens/feed_screen.dart';
import 'package:khet_khamar/features/feed/screens/post_detail_screen.dart';
import 'package:khet_khamar/features/groups/screens/groups_screen.dart';
import 'package:khet_khamar/features/groups/screens/group_comments_screen.dart';
import 'package:khet_khamar/features/groups/screens/group_requests_screen.dart';

class DeviceFixtureApi extends ApiClient {
  int selfId = 2, notificationFetches = 0;
  bool joined = false, pending = false, liked = false;
  bool offline = false;
  final List<String> reads = [];
  final List<Map<String, dynamic>> notifications = [];
  final List<Map<String, dynamic>> comments = [];
  Map<String, dynamic>? createdGroup;
  Map<String, dynamic> get profile => {
    'id': selfId,
    'name': 'Fixture farmer',
    'email': 'fixture@example.invalid',
    'phone': '000',
    'district': 'Dhaka',
    'role': 'basic',
    'created_at': '2026-10-03T00:00:00Z',
  };
  void addNotification(int id) => notifications.insert(0, {
    'id': id,
    'message': 'Notification $id',
    'is_read': 0,
    'actor_name': 'Other farmer',
    'kind': 'role_request',
    'created_at': '2026-10-03T00:00:00Z',
    'post_id': null,
  });
  @override
  Future<dynamic> get(String path) async {
    reads.add(path);
    if (path.startsWith('/community/notifications')) {
      notificationFetches++;
      if (offline) throw ApiException('Connection unavailable');
      return {
        'notifications': notifications
            .map((r) => Map<String, dynamic>.from(r))
            .toList(),
        'unread': notifications.where((r) => r['is_read'] == 0).length,
        'hasMore': false,
      };
    }
    if (path == '/users/me') return profile;
    if (path == '/posts/42') {
      return {
        'id': 42,
        'user_id': 1,
        'author_name': 'Farmer asking for help',
        'content': 'My crops need help',
        'is_help_request': true,
        'images': [],
        'like_count': 0,
        'liked_by_me': false,
        'saved_by_me': false,
        'comment_count': 0,
        'created_at': '2026-10-14T00:00:00Z',
      };
    }
    if (path.startsWith('/posts')) return {'posts': [], 'hasMore': false};
    if (path.startsWith('/community/people')) {
      return {'people': [], 'hasMore': false};
    }
    if (path.startsWith('/community/connections')) {
      return {'connections': [], 'hasMore': false};
    }
    if (path.startsWith('/groups/7/posts/9/comments')) {
      return {
        'post': {
          'id': 9,
          'user_id': 1,
          'author_name': 'Group owner',
          'content': 'Farming tip',
        },
        'owner_id': 1,
        'joined': joined,
        'comments': comments,
        'hasMore': false,
      };
    }
    if (path.startsWith('/groups/7/requests')) {
      return {
        'requests': pending
            ? [
                {'id': 2, 'name': 'Applicant', 'role': 'basic'},
              ]
            : [],
        'hasMore': false,
      };
    }
    if (path.startsWith('/groups/7')) {
      return {
        'id': 7,
        'name': 'Private growers',
        'description': 'Farming together',
        'visibility': 'private',
        'owner_id': 1,
        'owner_name': 'Group owner',
        'member_count': joined ? 2 : 1,
        'joined': joined || selfId == 1,
        'can_view_posts': joined || selfId == 1,
        'request_status': pending ? 'pending' : null,
        'pending_requests': 1,
        'hasMore': false,
        'posts': joined || selfId == 1
            ? [
                {
                  'id': 9,
                  'user_id': 1,
                  'author_name': 'Group owner',
                  'content': 'Farming tip',
                  'like_count': liked ? 1 : 0,
                  'liked_by_me': liked,
                  'comment_count': comments.length,
                },
              ]
            : [],
      };
    }
    throw StateError('Unexpected GET $path');
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    if (path == '/community/notifications/read') {
      for (final row in notifications) {
        if (body['id'] == null || row['id'] == body['id']) {
          row['is_read'] = body['is_read'] == false ? 0 : 1;
        }
      }
    } else if (path == '/groups/7/membership') {
      pending = true;
    } else if (path == '/groups/7/requests/2') {
      pending = false;
      joined = body['action'] == 'accept';
    }
    return {};
  }

  @override
  Future<dynamic> delete(String path) async {
    if (path == '/groups/7/membership') {
      pending = false;
      joined = false;
    }
    if (path.startsWith('/community/notifications/')) {
      notifications.removeWhere(
        (r) => r['id'].toString() == path.split('/').last,
      );
    }
    return null;
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    if (path == '/groups/7/posts/9/like') liked = !liked;
    if (path == '/groups/7/posts/9/comments') {
      comments.insert(0, {
        'id': 1,
        'user_id': selfId,
        'author_name': 'Fixture farmer',
        'content': body['content'],
      });
    }
    if (path == '/groups') createdGroup = body;
    return {'id': 1};
  }
}

Widget host(DeviceFixtureApi api, Widget child) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(api)],
  child: MaterialApp(home: child),
);

void main() {
  testWidgets(
    'notifications arrive automatically, highlight unread rows and update the badge',
    (tester) async {
      final api = DeviceFixtureApi()..addNotification(1);
      await tester.pumpWidget(
        host(
          api,
          Scaffold(
            appBar: AppBar(actions: const [NotificationButton()]),
            body: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifications (1 unread)'), findsOneWidget);
      expect(
        tester
            .widget<Material>(find.byKey(const ValueKey('notification-1')))
            .color,
        isNot(Colors.transparent),
      );
      api.addNotification(2);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Notification 2'), findsOneWidget);
      expect(find.byTooltip('Notifications (2 unread)'), findsOneWidget);
      await tester.tap(find.byTooltip('Notification options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as read'));
      await tester.pumpAndSettle();
      expect(find.text('1 unread'), findsOneWidget);
      expect(
        tester
            .widget<Material>(find.byKey(const ValueKey('notification-2')))
            .color,
        Colors.transparent,
      );
      await tester.tap(find.byTooltip('Notification options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as unread'));
      await tester.pumpAndSettle();
      expect(find.text('2 unread'), findsOneWidget);
      await tester.tap(find.byTooltip('Notification options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove notification'));
      await tester.pumpAndSettle();
      expect(find.text('Notification 2'), findsNothing);
      expect(find.text('1 unread'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'notification polling pauses in background, resumes and recovers from offline',
    (tester) async {
      final api = DeviceFixtureApi()..addNotification(1);
      await tester.pumpWidget(host(api, const NotificationsScreen()));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final before = api.notificationFetches;
      await tester.pump(const Duration(seconds: 15));
      expect(api.notificationFetches, before);
      api.offline = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Connection unavailable'), findsOneWidget);
      expect(find.text('Notification 1'), findsOneWidget);
      api.offline = false;
      api.addNotification(2);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Connection unavailable'), findsNothing);
      expect(find.text('Notification 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      final stopped = api.notificationFetches;
      await tester.pump(const Duration(seconds: 10));
      expect(api.notificationFetches, stopped);
    },
  );
  testWidgets('help notification opens and highlights the full post', (
    tester,
  ) async {
    final api = DeviceFixtureApi()
      ..notifications.add({
        'id': 42,
        'message': 'A farmer is asking for expert help',
        'is_read': 0,
        'actor_name': 'Farmer asking for help',
        'kind': 'help_request',
        'created_at': '2026-10-14T00:00:00Z',
        'post_id': 42,
      });
    await tester.pumpWidget(host(api, const NotificationsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A farmer is asking for expert help'));
    await tester.pump();
    expect(find.byType(PostDetailScreen), findsOneWidget);
    expect(find.text('My crops need help'), findsOneWidget);
    expect(
      find.text('An expert’s help is requested on this post.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(AppBar, 'Comments'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('switching accounts clears old notification state', (
    tester,
  ) async {
    final api = DeviceFixtureApi()..addNotification(1);
    await tester.pumpWidget(host(api, const NotificationsScreen()));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NotificationsScreen)),
    );
    api.notifications.clear();
    container.read(sessionEpochProvider.notifier).state++;
    await tester.pumpAndSettle();
    expect(find.text('Notification 1'), findsNothing);
    expect(find.text('0 unread'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  for (final label in ['Discover people', 'My connections']) {
    testWidgets('$label icon opens its matching people tab', (tester) async {
      final api = DeviceFixtureApi();
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(host(api, const FeedScreen()));
      await tester.pumpAndSettle();
      await tester.tap(
        label == 'My connections'
            ? find.text('Connections')
            : find.byTooltip(label),
      );
      await tester.pumpAndSettle();
      final selected = tester
          .widget<SegmentedButton<CommunityTab>>(
            find.byType(SegmentedButton<CommunityTab>),
          )
          .selected;
      expect(selected, {
        label == 'Discover people'
            ? CommunityTab.discover
            : CommunityTab.connections,
      });
      expect(
        api.reads.any(
          (p) => label == 'Discover people'
              ? p.startsWith('/community/people')
              : p.contains('status=accepted'),
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'private group hides posts and members and supports request cancellation',
    (tester) async {
      final api = DeviceFixtureApi();
      await tester.pumpWidget(host(api, const GroupScreen(id: 7)));
      await tester.pumpAndSettle();
      expect(find.text('Members'), findsNothing);
      expect(find.text('Farming tip'), findsNothing);
      await tester.tap(find.text('Request to join'));
      await tester.pumpAndSettle();
      expect(api.pending, isTrue);
      expect(find.text('Cancel join request'), findsOneWidget);
      await tester.tap(find.text('Cancel join request'));
      await tester.pumpAndSettle();
      expect(api.pending, isFalse);
      expect(find.text('Request to join'), findsOneWidget);
      api.joined = true;
      ProviderScope.containerOf(tester.element(find.byType(GroupScreen)))
          .invalidate(apiDataProvider);
      await tester.pumpAndSettle();
      expect(find.text('Members'), findsOneWidget);
      expect(find.text('Farming tip'), findsOneWidget);
      await tester.ensureVisible(find.text('0 likes'));
      await tester.tap(find.text('0 likes'));
      await tester.pumpAndSettle();
      expect(find.text('1 likes'), findsOneWidget);
      await tester.ensureVisible(find.text('0 comments'));
      await tester.tap(find.text('0 comments'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupCommentsScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Useful advice');
      await tester.tap(find.byTooltip('Send comment'));
      await tester.pumpAndSettle();
      expect(find.text('Useful advice'), findsOneWidget);
      expect(api.comments.length, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('group creator can choose private visibility', (tester) async {
    final api = DeviceFixtureApi();
    await tester.pumpWidget(host(api, const GroupEditor()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Public'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Private').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Private growers');
    await tester.enterText(find.byType(TextField).at(1), 'Farming together');
    await tester.ensureVisible(find.text('Save group'));
    await tester.tap(find.text('Save group'));
    await tester.pumpAndSettle();
    expect(api.createdGroup?['visibility'], 'private');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('owner reviews and accepts a private-group request', (
    tester,
  ) async {
    final api = DeviceFixtureApi()
      ..selfId = 1
      ..pending = true;
    await tester.pumpWidget(host(api, const GroupScreen(id: 7)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join requests (1)'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupRequests), findsOneWidget);
    expect(find.text('Applicant'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(api.joined, isTrue);
    expect(find.text('No pending requests.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  for (final dimensions in [const Size(30, 40), const Size(40, 30)]) {
    testWidgets(
      'photo keeps ${dimensions.width}:${dimensions.height} aspect ratio',
      (tester) async {
        final bytes = await tester.runAsync(() async {
          final recorder = ui.PictureRecorder();
          Canvas(recorder).drawRect(
            Rect.fromLTWH(0, 0, dimensions.width, dimensions.height),
            Paint()..color = Colors.green,
          );
          final picture = recorder.endRecording();
          final image = await picture.toImage(
            dimensions.width.toInt(),
            dimensions.height.toInt(),
          );
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          picture.dispose();
          return data!.buffer.asUint8List();
        });
        final image = MemoryImage(bytes!);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: 300,
                    child: NaturalImage(image: image),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => precacheImage(
            tester.widget<Image>(find.byType(Image)).image,
            tester.element(find.byType(NaturalImage)),
          ),
        );
        await tester.pumpAndSettle();
        final size = tester.getSize(find.byType(Image));
        expect(size.width, 300);
        expect(
          size.height,
          closeTo(300 * dimensions.height / dimensions.width, 0.01),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
