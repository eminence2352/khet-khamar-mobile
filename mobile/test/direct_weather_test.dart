import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khet_khamar/features/weather/services/weather_service.dart';

import 'redesign_test.dart' show forecastData;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'preset forecast bypasses app server, sends no token and caches results',
    () async {
      var calls = 0;
      final service = WeatherService(
        client: MockClient((request) async {
          calls++;
          expect(request.url.host, 'api.open-meteo.com');
          expect(request.headers.containsKey('authorization'), false);
          expect(request.url.queryParameters['timezone'], 'Asia/Dhaka');
          expect(request.url.queryParameters['latitude'], isNotEmpty);
          return http.Response(
            jsonEncode({
              ...forecastData(),
              'timezone': 'Asia/Dhaka',
              'utc_offset_seconds': 21600,
            }),
            200,
          );
        }),
      );
      addTearDown(service.close);
      expect((await service.forecast('Sylhet'))['location']['name'], 'Sylhet');
      await service.forecast('Sylhet');
      expect(calls, 1);
      service.clear('Sylhet');
      await service.forecast('Sylhet');
      expect(calls, 2);
    },
  );
  test(
    'upstream outage shows a retryable error without invented weather',
    () async {
      final service = WeatherService(
        client: MockClient((_) async => http.Response('{}', 502)),
      );
      addTearDown(service.close);
      await expectLater(
        service.forecast('Dhaka'),
        throwsA(
          predicate((e) => e.toString().contains('Weather is unavailable')),
        ),
      );
    },
  );
  test('incomplete upstream data is rejected', () async {
    final service = WeatherService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    addTearDown(service.close);
    await expectLater(
      service.forecast('Dhaka'),
      throwsA(predicate((e) => e.toString().contains('incomplete data'))),
    );
  });
}
