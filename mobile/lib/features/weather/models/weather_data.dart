/// Open-Meteo timestamps are Bangladesh wall-clock strings, not device times.
/// Keep them as strings for chart grouping and format the clock fields directly.
enum WeatherMetric {
  temperature('Temperature', 'temperature_2m', '°C'),
  rain('Rain', 'precipitation', 'mm'),
  wind('Wind', 'wind_speed_10m', 'km/h');

  const WeatherMetric(this.label, this.field, this.unit);
  final String label;
  final String field;
  final String unit;
}

String weatherLabel(dynamic code) {
  final value = (code as num?)?.toInt();
  if (value == 0) return 'Clear sky';
  if (value == 1) return 'Mostly clear';
  if (value == 2) return 'Partly cloudy';
  if (value == 3) return 'Overcast';
  if ([45, 48].contains(value)) return 'Fog';
  if ([51, 53, 55, 56, 57].contains(value)) return 'Drizzle';
  if ([61, 63, 65, 66, 67].contains(value)) return 'Rain';
  if ([80, 81, 82].contains(value)) return 'Rain showers';
  if ([71, 73, 75, 77, 85, 86].contains(value)) return 'Snow';
  if ([95, 96, 99].contains(value)) return 'Thunderstorms';
  return 'Conditions unavailable';
}

num? weatherNumber(dynamic value) =>
    value is num && value.isFinite ? value : null;

String weatherValue(dynamic value, {int decimals = 0}) {
  final number = weatherNumber(value);
  if (number == null) return '—';
  return number.toStringAsFixed(decimals);
}

String weatherClock(String? timestamp) {
  final match = RegExp(r'T(\d{2}):(\d{2})').firstMatch(timestamp ?? '');
  if (match == null) return 'Time unavailable';
  final hour = int.parse(match[1]!);
  final minute = match[2]!;
  return '${hour % 12 == 0 ? 12 : hour % 12}${minute == '00' ? '' : ':$minute'} ${hour < 12 ? 'AM' : 'PM'}';
}

String weatherDateLabel(String date, {bool short = false}) {
  final parsed = DateTime.tryParse('${date}T00:00:00Z');
  if (parsed == null) return date;
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  if (short) return weekdays[parsed.weekday - 1];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[parsed.weekday - 1]}, ${parsed.day} ${months[parsed.month - 1]}';
}

String weatherFetchedAt(String? iso) {
  final parsed = DateTime.tryParse(iso ?? '');
  if (parsed == null) return 'Unavailable';
  // Fetched_at is an actual UTC instant. Bangladesh is UTC+06:00 year-round.
  final dhaka = parsed.toUtc().add(const Duration(hours: 6)).toIso8601String();
  return '${weatherDateLabel(dhaka.substring(0, 10))}, ${weatherClock(dhaka)}';
}

class WeatherHour {
  const WeatherHour({required this.time, required this.value, this.chance});
  final String time;
  final num? value;
  final num? chance;
}

class WeatherForecast {
  WeatherForecast(Map<String, dynamic> data)
    : current = Map<String, dynamic>.from(data['current'] ?? {}),
      daily = Map<String, dynamic>.from(data['daily'] ?? {}),
      hourly = Map<String, dynamic>.from(data['hourly'] ?? {}),
      location = Map<String, dynamic>.from(data['location'] ?? {}),
      fetchedAt = data['fetched_at'] as String?;

  final Map<String, dynamic> current, daily, hourly, location;
  final String? fetchedAt;

  List<String> get dates =>
      (daily['time'] as List? ?? []).whereType<String>().toList();
  String? get currentDate => (current['time'] as String?)?.split('T').first;

  dynamic dailyValue(String field, int index) {
    final values = daily[field];
    return values is List && index >= 0 && index < values.length
        ? values[index]
        : null;
  }

  List<WeatherHour> hoursFor(String date, WeatherMetric metric) {
    final times = hourly['time'] as List? ?? [];
    final values = hourly[metric.field] as List? ?? [];
    final chances = hourly['precipitation_probability'] as List? ?? [];
    return [
      for (var i = 0; i < times.length; i++)
        if (times[i] is String && (times[i] as String).startsWith('${date}T'))
          WeatherHour(
            time: times[i],
            value: i < values.length ? weatherNumber(values[i]) : null,
            chance: i < chances.length ? weatherNumber(chances[i]) : null,
          ),
    ];
  }
}
