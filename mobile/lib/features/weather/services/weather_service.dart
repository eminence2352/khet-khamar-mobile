import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/http_client.dart' show ApiException;

final weatherServiceProvider = Provider<WeatherService>((ref) {
  final service = WeatherService();
  ref.onDispose(service.close);
  return service;
});
final weatherProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, name) => ref.watch(weatherServiceProvider).forecast(name),
    );

/// Public, keyless weather requests never carry the app's login token.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  final _cache = <String, ({DateTime expires, Map<String, dynamic> data})>{};
  void close() => _client.close();
  void clear(String name) => _cache.remove(name.trim().toLowerCase());
  static const currentFields = [
    'temperature_2m',
    'relative_humidity_2m',
    'precipitation',
    'weather_code',
    'wind_speed_10m',
    'is_day',
  ];
  static const dailyFields = [
    'temperature_2m_max',
    'temperature_2m_min',
    'precipitation_sum',
    'precipitation_probability_max',
    'weather_code',
  ];
  static const hourlyFields = [
    'temperature_2m',
    'precipitation',
    'precipitation_probability',
    'wind_speed_10m',
    'weather_code',
  ];

  Future<Map<String, dynamic>> _json(Uri uri) async {
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw const FormatException();
      return Map<String, dynamic>.from(jsonDecode(response.body));
    } catch (_) {
      throw ApiException(
        'Weather is unavailable. Check your internet connection and retry.',
      );
    }
  }

  Future<Map<String, dynamic>> forecast(String name) async {
    final key = name.trim().toLowerCase();
    if (key.isEmpty || key.length > 100) {
      throw ApiException('Enter a Bangladesh town or district.');
    }
    final cached = _cache[key];
    if (cached != null && cached.expires.isAfter(DateTime.now())) {
      return cached.data;
    }
    final catalogue = jsonDecode(
      await rootBundle.loadString('assets/data/weather_locations.json'),
    );
    Map<String, dynamic>? place;
    for (final item in catalogue['locations']) {
      if ((item['name'] as String).toLowerCase() == key) {
        place = Map<String, dynamic>.from(item);
        break;
      }
    }
    if (place == null) {
      final geo = await _json(
        Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
          'name': name.trim(),
          'count': '10',
          'language': 'en',
          'format': 'json',
          'countryCode': 'BD',
        }),
      );
      for (final item in geo['results'] as List? ?? []) {
        if (item['country_code'] == 'BD' &&
            (item['feature_code'] as String? ?? '').startsWith('PPL')) {
          place = Map<String, dynamic>.from(item);
          break;
        }
      }
    }
    if (place == null) {
      throw ApiException(
        'No matching Bangladesh location. Try a nearby town or district.',
      );
    }
    final data = await _json(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${place['latitude']}',
        'longitude': '${place['longitude']}',
        'current': currentFields.join(','),
        'daily': dailyFields.join(','),
        'hourly': hourlyFields.join(','),
        'timezone': 'Asia/Dhaka',
        'forecast_days': '7',
        'timeformat': 'iso8601',
        'temperature_unit': 'celsius',
        'precipitation_unit': 'mm',
        'wind_speed_unit': 'kmh',
      }),
    );
    _validate(data);
    data.addAll({
      'location': {
        'name': place['name'],
        'district': place['sourceDistrict'] ?? place['admin2'],
        'division': place['division'] ?? place['admin1'],
      },
      'fetched_at': DateTime.now().toUtc().toIso8601String(),
      'source': 'Open-Meteo',
      'source_url': 'https://open-meteo.com/',
    });
    if (_cache.length >= 100) _cache.remove(_cache.keys.first);
    _cache[key] = (
      expires: DateTime.now().add(const Duration(minutes: 10)),
      data: data,
    );
    return data;
  }

  static void _validate(Map<String, dynamic> data) {
    Never fail() => throw ApiException(
      'Weather service returned incomplete data. Please retry.',
    );
    bool number(dynamic value) =>
        value == null || value is num && value.isFinite;
    final current = data['current'];
    if (data['timezone'] != 'Asia/Dhaka' ||
        data['utc_offset_seconds'] != 21600 ||
        current is! Map ||
        current['time'] is! String ||
        currentFields.any(
          (f) => !current.containsKey(f) || !number(current[f]),
        )) {
      fail();
    }
    for (final section in ['daily', 'hourly']) {
      final values = data[section];
      final count = section == 'daily' ? 7 : 168;
      final fields = section == 'daily' ? dailyFields : hourlyFields;
      if (values is! Map ||
          values['time'] is! List ||
          (values['time'] as List).length != count) {
        fail();
      }
      if (fields.any(
        (f) =>
            values[f] is! List ||
            (values[f] as List).length != count ||
            !(values[f] as List).every(number),
      )) {
        fail();
      }
      DateTime? previous;
      for (final stamp in values['time']) {
        if (stamp is! String) fail();
        final parsed = DateTime.tryParse(
          section == 'daily' ? '${stamp}T00:00:00+06:00' : '$stamp+06:00',
        );
        if (parsed == null ||
            previous != null &&
                parsed.difference(previous).inHours !=
                    (section == 'daily' ? 24 : 1)) {
          fail();
        }
        previous = parsed;
      }
    }
  }
}
