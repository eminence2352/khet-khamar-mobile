import 'package:khet_khamar/features/weather/services/weather_service.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:khet_khamar/core/config/api_config.dart';
import 'package:khet_khamar/core/providers/app_providers.dart';
import 'package:khet_khamar/core/theme/app_theme.dart';
import 'package:khet_khamar/core/widgets/glass_surface.dart';
import 'package:khet_khamar/features/auth/screens/login_screen.dart';
import 'package:khet_khamar/features/community/screens/community_screen.dart';
import 'package:khet_khamar/features/feed/providers/feed_provider.dart';
import 'package:khet_khamar/features/marketplace/screens/marketplace_screen.dart';
import 'package:khet_khamar/features/profile/api/user_api.dart';
import 'package:khet_khamar/features/profile/model/user_profile.dart';
import 'package:khet_khamar/features/profile/screens/profile_screen.dart';
import 'package:khet_khamar/features/profile/screens/profile_photo_sheet.dart';
import 'package:khet_khamar/features/settings/screens/server_screen.dart';
import 'package:khet_khamar/features/weather/models/weather_data.dart';
import 'package:khet_khamar/features/weather/widgets/hourly_chart.dart';
import 'package:khet_khamar/features/weather/screens/weather_screen.dart';
import 'package:khet_khamar/main.dart' show NavShell;

import 'feed_sync_test.dart' show FakePosts;
import 'navigation_test.dart' show FixtureClient;

class DesignClient extends FixtureClient {
  final requests = <String>[];
  @override
  Future<dynamic> get(String path) async {
    requests.add(path);
    if (path.startsWith('/weather')) {
      final data = forecastData();
      data['location'] = {
        'name': Uri.parse(path).queryParameters['district'] ?? 'Dhaka',
      };
      return data;
    }
    if (path.startsWith('/news')) return {'articles': [], 'hasMore': false};
    if (path.startsWith('/listings')) {
      return {
        'hasMore': false,
        'listings': [
          {
            'id': 1,
            'title': 'Fresh vegetables from our farm',
            'price': '80',
            'unit': 'kg',
            'district': 'Dhaka',
            'seller_name': 'Farmer Rahim',
            'status': 'active',
          },
        ],
      };
    }
    return super.get(path);
  }
}

Map<String, dynamic> forecastData() => {
  'location': {'name': 'Dhaka'},
  'fetched_at': '2026-10-08T06:00:00Z',
  'current': {
    'time': '2026-10-08T12:00',
    'temperature_2m': 31,
    'weather_code': 2,
    'is_day': 1,
    'relative_humidity_2m': 76,
    'precipitation': 0.2,
    'wind_speed_10m': 11,
  },
  'daily': {
    'time': [
      for (var i = 8; i < 15; i++) '2026-10-${i.toString().padLeft(2, '0')}',
    ],
    'weather_code': [2, 61, 95, 0, 1, 3, 71],
    'temperature_2m_max': [31, 30, 29, 32, 33, 30, 25],
    'temperature_2m_min': [25, 24, 24, 25, 26, 24, 20],
    'precipitation_sum': [1, 5, 8, 0, 0, 1, 2],
    'precipitation_probability_max': [40, 70, 85, 0, 0, 40, 60],
  },
  'hourly': {
    'time': [
      for (var d = 8; d < 15; d++)
        for (var h = 0; h < 24; h++)
          '2026-10-${d.toString().padLeft(2, '0')}T${h.toString().padLeft(2, '0')}:00',
    ],
    'temperature_2m': [
      for (var i = 0; i < 168; i++) 24 + (12 - (i % 24 - 12).abs()) / 2,
    ],
    'precipitation': [for (var i = 0; i < 168; i++) i % 5 == 0 ? .8 : 0],
    'precipitation_probability': List.filled(168, 45),
    'wind_speed_10m': List.filled(168, 11),
    'weather_code': List.filled(168, 2),
  },
};

final capture = GlobalKey();
Widget designHost(Widget child, {double scale = 1, DesignClient? client}) =>
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(client ?? DesignClient()),
        postApiProvider.overrideWithValue(FakePosts()),
        weatherProvider.overrideWith(
          (ref, name) async => Map<String, dynamic>.from(
            await (client ?? DesignClient()).get(
              '/weather?district=${Uri.encodeQueryComponent(name)}',
            ),
          ),
        ),
      ],
      child: RepaintBoundary(
        key: capture,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: AppBackdrop(child: child!),
          ),
          home: child,
        ),
      ),
    );

class PhotoApi extends UserApi {
  PhotoApi() : super(DesignClient());
  int uploads = 0;
  @override
  Future<void> uploadPhoto(String path, String mimeType) async {
    uploads++;
    if (uploads == 1) throw Exception('Temporary upload failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final name in ['Manrope', 'NotoSansBengali']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name.ttf'))).load();
    }
  });
  final screens = <String, Widget>{
    'home': const NavShell(),
    'market': const MarketplaceScreen(),
    'profile': const ProfileScreen(),
    'login': const LoginScreen(),
    'community': const CommunityScreen(),
    'server': const ServerScreen(),
    'weather': const WeatherScreen(),
  };
  for (final scale in [1.0, 2.0]) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} fits 320dp at ${scale}x text', (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(designHost(entry.value, scale: scale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().isNotEmpty) {
          await tester.drag(scrollables.first, const Offset(0, -450));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets('division and town dropdowns request their own forecasts', (
    tester,
  ) async {
    final client = DesignClient();
    await tester.pumpWidget(designHost(const WeatherScreen(), client: client));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('weather-division-Dhaka')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sylhet').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sylhet').last);
    await tester.pumpAndSettle();
    expect(client.requests, contains('/weather?district=Sylhet'));
    await tester.tap(find.byKey(const ValueKey('weather-city-Sylhet-Sylhet')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sreemangal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sreemangal').last);
    await tester.pumpAndSettle();
    expect(client.requests, contains('/weather?district=Sreemangal'));
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(800, 1000), const Size(740, 360)]) {
    testWidgets('screens fit wide or landscape $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final screen in screens.values) {
        await tester.pumpWidget(designHost(screen, scale: 1.3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
  testWidgets(
    'hourly chart switches metric and keeps missing values distinct',
    (tester) async {
      final data = forecastData();
      await tester.pumpWidget(
        designHost(
          Scaffold(
            body: SingleChildScrollView(
              child: HourlyChart(
                forecast: WeatherForecast(data),
                date: '2026-10-08',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('12 PM · 30 °C'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('weather-metric-rain')));
      await tester.pumpAndSettle();
      expect(find.text('12 PM · 0.0 mm'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('weather-metric-wind')));
      await tester.pumpAndSettle();
      expect(find.text('12 PM · 11 km/h'), findsOneWidget);
      final partial = WeatherForecast({
        'hourly': {
          'time': ['2026-10-09T00:00'],
          'temperature_2m': [null],
        },
      });
      expect(
        partial.hoursFor('2026-10-09', WeatherMetric.temperature).single.value,
        isNull,
      );
      expect(weatherLabel(71), 'Snow');
      expect(weatherClock('2026-10-08T00:00'), '12 AM');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('photo preview survives upload failure and can be retried', (
    tester,
  ) async {
    final api = PhotoApi();
    final profile = UserProfile(
      id: 1,
      name: 'Farmer',
      email: 'demo@example.invalid',
      phone: '',
      district: 'Dhaka',
      role: 'basic',
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(DesignClient()),
          userApiProvider.overrideWithValue(api),
          profilePhotoPickerProvider.overrideWithValue(
            () async => XFile('assets/brand/app-icon.png'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showProfilePhotoSheet(context, profile),
                child: const Text('Open photo'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open photo'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Choose from gallery'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Use this photo'), findsOneWidget);
    await tester.tap(find.text('Use this photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Temporary upload failure'), findsOneWidget);
    expect(api.uploads, 1);
    await tester.tap(find.text('Use this photo'));
    await tester.pumpAndSettle();
    expect(api.uploads, 2);
    expect(find.text('Profile photo'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  test('local HTTP accepts real private IP addresses only', () {
    expect(ApiConfig.isLocalHost('192.168.0.128'), isTrue);
    expect(ApiConfig.isLocalHost('172.31.5.1'), isTrue);
    expect(ApiConfig.isLocalHost('192.168.example.com'), isFalse);
    expect(ApiConfig.isLocalHost('172.32.0.1'), isFalse);
  });
  for (final name in ['home', 'market', 'profile', 'weather', 'login']) {
    testWidgets('render $name for visual review', (tester) async {
      debugDisableShadows = false;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(designHost(screens[name]!));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('../artifacts/ui-review').create(recursive: true);
        await File('../artifacts/ui-review/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      debugDisableShadows = true;
      await tester.pumpWidget(const SizedBox());
    });
  }
}
