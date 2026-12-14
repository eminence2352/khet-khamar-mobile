import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:khet_khamar/core/widgets/glass_surface.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khet_khamar/core/providers/app_providers.dart';
import 'package:khet_khamar/core/widgets/app_motion.dart';
import 'package:khet_khamar/core/widgets/user_avatar.dart';
import 'package:khet_khamar/core/theme/app_theme.dart';
import 'package:khet_khamar/features/feed/widgets/save_post_button.dart';
import 'package:khet_khamar/features/feed/widgets/post_card.dart';
import 'package:khet_khamar/features/feed/providers/feed_provider.dart';
import 'package:khet_khamar/features/messages/providers/messages_provider.dart';
import 'package:khet_khamar/features/messages/widgets/message_button.dart';
import 'package:khet_khamar/features/messages/screens/chat_screen.dart';
import 'package:khet_khamar/features/messages/screens/inbox_screen.dart';
import 'package:khet_khamar/features/profile/screens/public_profile_screen.dart';
import 'package:khet_khamar/features/marketplace/screens/listing_detail.dart';

import 'navigation_test.dart' show FixtureClient;
import 'feed_sync_test.dart' show FakePosts, sample;

class InteractionClient extends FixtureClient {
  bool saved = false, failSave = false;
  int unread = 0, fetches = 0;
  Map<String, dynamic>? connection;
  final calls = <String>[];
  @override
  Future<dynamic> get(String path) async {
    calls.add(path);
    if (path == '/messages/unread') {
      fetches++;
      return {
        'unread': unread,
        'latest': unread == 0
            ? null
            : {
                'id': 42,
                'sender_id': 2,
                'name': 'Farmer',
                'content': 'Hello',
                'thread_id': 9,
              },
      };
    }
    if (path == '/users/2') {
      return {
        'id': 2,
        'name': 'Farmer',
        'district': 'Sylhet',
        'role': 'seller',
        'created_at': '2026-01-01',
        'post_count': 1,
        'listing_count': 1,
        'connection': connection,
      };
    }
    if (path == '/listings/5') {
      return {
        'id': 5,
        'seller_id': 2,
        'seller_name': 'Farmer',
        'seller_phone': 'test contact',
        'title': 'Fresh produce',
        'price': '50',
        'unit': 'kg',
        'district': 'Sylhet',
        'thana': 'Town',
        'status': 'active',
        'description': 'Test produce',
        'review_count': 0,
      };
    }
    if (path.startsWith('/messages/2')) {
      return {
        'messages': [],
        'can_send': true,
        'hasMore': false,
        'thread': {
          'id': 9,
          'listing_id': 5,
          'title': 'Fresh produce',
          'status': 'active',
        },
      };
    }
    if (path.startsWith('/messages?')) {
      return {
        'hasMore': false,
        'conversations': [
          {
            'id': 2,
            'name': 'Farmer',
            'last_message': 'Still available?',
            'unread': unread,
            'thread_id': 9,
            'listing_title': 'Fresh produce',
          },
        ],
      };
    }
    if (path.startsWith('/listings?')) {
      return {'listings': [], 'hasMore': false};
    }
    return super.get(path);
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    calls.add('PUT $path');
    if (path.endsWith('/saved')) {
      if (failSave) throw Exception('Could not save');
      saved = true;
    }
    if (path.startsWith('/community/connections/')) {
      connection = {'id': 7, 'status': 'accepted', 'requester_id': 2};
    }
    return {};
  }

  @override
  Future<dynamic> delete(String path) async {
    calls.add('DELETE $path');
    saved = false;
    connection = null;
    return {};
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    calls.add('POST $path');
    if (path == '/community/connections') {
      connection = {'id': 7, 'status': 'pending', 'requester_id': 1};
    }
    if (path == '/messages/marketplace/5') {
      return {'user_id': 2, 'thread_id': 9};
    }
    return {};
  }
}

Widget host(
  Widget child,
  InteractionClient client, {
  bool dark = false,
  double scale = 1,
  bool reduced = false,
}) => ProviderScope(
  overrides: [
    apiClientProvider.overrideWithValue(client),
    postApiProvider.overrideWithValue(FakePosts()),
  ],
  child: MaterialApp(
    theme: dark ? AppTheme.dark : AppTheme.light,
    navigatorObservers: [appRouteObserver],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduced,
      ),
      child: child!,
    ),
    home: child,
  ),
);
void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final font in ['Manrope', 'NotoSansBengali']) {
      await (FontLoader(
        font,
      )..addFont(rootBundle.load('assets/fonts/$font.ttf'))).load();
    }
  });
  testWidgets(
    'save visibly animates, toggles and rolls back a failed request',
    (tester) async {
      final client = InteractionClient();
      await tester.pumpWidget(
        host(
          const Scaffold(body: SavePostButton(postId: 1, saved: false)),
          client,
        ),
      );
      await tester.tap(find.byTooltip('Save post'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final motion = tester.widget<ScaleTransition>(
        find
            .descendant(
              of: find.byType(SavePostButton),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(motion.scale.value, isNot(1));
      expect(client.saved, true);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from saved'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove from saved'));
      await tester.pumpAndSettle();
      expect(client.saved, false);
      expect(find.byType(SnackBar), findsNothing);
      client.failSave = true;
      await tester.tap(find.byTooltip('Save post'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Save post'), findsOneWidget);
      expect(find.textContaining('Could not save'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'message badge polls in foreground, pauses in background and resets per session',
    (tester) async {
      final client = InteractionClient();
      await tester.pumpWidget(
        host(const Scaffold(body: MessageButton()), client),
      );
      await tester.pumpAndSettle();
      client.unread = 3;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Messages, 3 unread'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final before = client.fetches;
      await tester.pump(const Duration(seconds: 10));
      expect(client.fetches, before);
      client.unread = 0;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Messages'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MessageButton)),
      );
      container.read(sessionEpochProvider.notifier).state++;
      await tester.pumpAndSettle();
      expect(container.read(messagesProvider).unread, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'feed name and photo open public profile; connection request is actionable',
    (tester) async {
      final client = InteractionClient();
      await tester.pumpWidget(
        host(
          Scaffold(
            body: PostCard(post: sample(), onToggleLike: () {}),
          ),
          client,
        ),
      );
      await tester.pumpAndSettle();
      // sample author id is 1, so use a direct linked avatar for target 2 below.
      expect(find.byType(ProfileName), findsOneWidget);
      expect(
        tester.widget<UserAvatar>(find.byType(UserAvatar)).userId,
        isNotNull,
      );
      await tester.pumpWidget(
        host(
          const Scaffold(body: UserAvatar(userId: 2, name: 'Farmer')),
          client,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(UserAvatar));
      await tester.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      expect(find.text('Sylhet'), findsOneWidget);
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel request'), findsOneWidget);
      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      expect(find.text('Connect'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'seller CTA opens a listing chat with no connection; inbox labels it',
    (tester) async {
      final client = InteractionClient();
      await tester.pumpWidget(host(const ListingDetail(id: 5), client));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Message seller'));
      await tester.tap(find.text('Message seller'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(tester.widget<ChatScreen>(find.byType(ChatScreen)).threadId, 9);
      expect(find.text('Marketplace · About this item'), findsOneWidget);
      expect(client.calls, contains('/messages/2?thread_id=9'));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(host(const InboxScreen(), client));
      await tester.pumpAndSettle();
      expect(find.text('Marketplace · Fresh produce'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      'public profile and marketplace chat fit small screen large text, dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final client = InteractionClient()
          ..connection = {'id': 7, 'status': 'accepted', 'requester_id': 1};
        for (final screen in [
          const PublicProfileScreen(userId: 2),
          const ChatScreen(userId: 2, name: 'Farmer', threadId: 9),
          const InboxScreen(),
        ]) {
          await tester.pumpWidget(
            host(screen, client, dark: dark, scale: 2, reduced: true),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }
      },
    );
  }
  for (final entry in <String, Widget>{
    'public-profile': const PublicProfileScreen(userId: 2),
    'inbox': const InboxScreen(),
    'marketplace-chat': const ChatScreen(
      userId: 2,
      name: 'Farmer',
      threadId: 9,
    ),
  }.entries) {
    testWidgets('render interaction ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      debugDisableShadows = false;

      final capture = GlobalKey();
      final client = InteractionClient()
        ..unread = 2
        ..connection = {'id': 7, 'status': 'accepted', 'requester_id': 1};
      await tester.pumpWidget(
        host(
          RepaintBoundary(
            key: capture,
            child: AppBackdrop(child: entry.value),
          ),
          client,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('../artifacts/ui-review').create(recursive: true);
        await File('../artifacts/ui-review/${entry.key}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      debugDisableShadows = true;
      await tester.pumpWidget(const SizedBox());
    });
  }
}
