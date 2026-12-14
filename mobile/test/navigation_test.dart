import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khet_khamar/core/network/http_client.dart';
import 'package:khet_khamar/core/providers/app_providers.dart';
import 'package:khet_khamar/features/profile/screens/profile_screen.dart';
import 'package:khet_khamar/features/marketplace/screens/listing_editor.dart';
import 'package:khet_khamar/features/feed/screens/create_post_screen.dart';
import 'package:khet_khamar/features/community/screens/community_screen.dart';

class FixtureClient extends ApiClient {
  @override
  Future<dynamic> get(String path) async {
    if (path == '/users/me') {
      return {
        'id': 1,
        'name': 'Fixture Farmer',
        'email': 'fixture@example.invalid',
        'phone': '000',
        'district': 'Dhaka',
        'role': 'seller',
        'created_at': '2026-09-20T00:00:00Z',
      };
    }
    if (path.startsWith('/posts')) return {'posts': [], 'hasMore': false};
    if (path.startsWith('/messages/')) {
      return {'messages': [], 'can_send': true, 'hasMore': false};
    }
    if (path.startsWith('/messages')) {
      return {'conversations': [], 'hasMore': false};
    }
    if (path.startsWith('/groups')) return {'groups': [], 'hasMore': false};
    if (path.startsWith('/community/notifications')) {
      return {'notifications': [], 'unread': 0, 'hasMore': false};
    }
    if (path.startsWith('/community/people')) {
      return {
        'people': [
          {
            'id': 2,
            'name': 'Connected Farmer',
            'role': 'basic',
            'district': 'Dhaka',
            'connection_id': 3,
            'connection_status': 'accepted',
            'requester_id': 1,
            'following': 0,
          },
        ],
        'hasMore': false,
      };
    }
    return {};
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> body) async => {};
}

Widget host(Widget child) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(FixtureClient())],
  child: MaterialApp(home: child),
);
void main() {
  for (final item in {
    'Edit Profile': 'Edit profile',
    'Saved Posts': 'Saved posts',
    'Messages': 'Messages',
    'Groups': 'Groups',
    'Notifications': 'Notifications',
    'Community': 'Community',
  }.entries) {
    testWidgets('profile opens ${item.key}', (tester) async {
      await tester.pumpWidget(host(const ProfileScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(item.key));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item.key));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, item.value), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('accepted connection exposes working chat navigation', (
    tester,
  ) async {
    await tester.pumpWidget(host(const CommunityScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Connected Farmer'), findsOneWidget);
    expect(find.byTooltip('Send'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('listing form validates required fields before saving', (
    tester,
  ) async {
    await tester.pumpWidget(host(const ListingEditor()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save listing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save listing'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('What are you selling?'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('post composer fits a small viewport with keyboard visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(host(const CreatePostScreen()));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
