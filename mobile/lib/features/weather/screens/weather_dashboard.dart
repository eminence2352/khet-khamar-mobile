import 'package:flutter/material.dart';

import '../../../core/widgets/glass_surface.dart';
import '../models/weather_data.dart';
import '../widgets/hourly_chart.dart';
import '../widgets/weather_condition.dart';

class WeatherDashboard extends StatefulWidget {
  final Map<String, dynamic> data;
  const WeatherDashboard({super.key, required this.data});
  @override
  State<WeatherDashboard> createState() => _WeatherDashboardState();
}

class _WeatherDashboardState extends State<WeatherDashboard> {
  int _day = 0;
  @override
  void didUpdateWidget(WeatherDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data['location']?['name'] !=
            widget.data['location']?['name'] ||
        WeatherForecast(oldWidget.data).currentDate !=
            WeatherForecast(widget.data).currentDate) {
      _day = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final forecast = WeatherForecast(widget.data);
    final current = forecast.current;
    final days = forecast.dates;
    if (days.isEmpty) {
      return const AppEmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Forecast unavailable',
        message: 'Pull down to try again.',
      );
    }
    final day = _day.clamp(0, days.length - 1);
    final today = days[day] == forecast.currentDate;
    final code = today
        ? current['weather_code']
        : forecast.dailyValue('weather_code', day);
    final scheme = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          forecast.location['name']?.toString() ?? 'Your forecast',
          style: type.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          today
              ? 'Now · ${weatherClock(current['time'])}'
              : weatherDateLabel(days[day]),
          style: type.bodyLarge,
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final visual = WeatherCondition(
              code: code,
              isDay: !today || current['is_day'] != 0,
              size: 150,
            );
            final metric = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weatherValue(today ? current['temperature_2m'] : forecast.dailyValue('temperature_2m_max', day))}°',
                  style: type.displayLarge?.copyWith(
                    fontSize: 76,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -4,
                  ),
                ),
                Text(weatherLabel(code), style: type.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'High ${weatherValue(forecast.dailyValue('temperature_2m_max', day))}°  Low ${weatherValue(forecast.dailyValue('temperature_2m_min', day))}°',
                  style: type.bodyLarge,
                ),
              ],
            );
            if (constraints.maxWidth < 340 ||
                MediaQuery.textScalerOf(context).scale(16) > 22) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [visual, metric],
              );
            }
            return Row(
              children: [
                Expanded(child: metric),
                visual,
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        GlassSurface(
          child: Wrap(
            spacing: 22,
            runSpacing: 18,
            children: [
              if (today)
                _WeatherMetric(
                  icon: Icons.water_drop_outlined,
                  value: '${weatherValue(current['relative_humidity_2m'])}%',
                  label: 'Humidity',
                ),
              _WeatherMetric(
                icon: Icons.umbrella_outlined,
                value:
                    '${weatherValue(today ? current['precipitation'] : forecast.dailyValue('precipitation_sum', day), decimals: 1)} mm',
                label: today ? 'Rain now' : 'Daily rain',
              ),
              if (today)
                _WeatherMetric(
                  icon: Icons.air_rounded,
                  value: '${weatherValue(current['wind_speed_10m'])} km/h',
                  label: 'Wind',
                ),
              if (!today)
                _WeatherMetric(
                  icon: Icons.percent,
                  value:
                      '${weatherValue(forecast.dailyValue('precipitation_probability_max', day))}%',
                  label: 'Rain chance',
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('7-day forecast', style: type.titleLarge),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < days.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 112,
                    child: Semantics(
                      selected: day == i,
                      button: true,
                      label:
                          '${weatherDateLabel(days[i])}, ${weatherLabel(forecast.dailyValue('weather_code', i))}',
                      child: Material(
                        color: day == i
                            ? scheme.primaryContainer
                            : scheme.surface.withValues(alpha: .82),
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: ValueKey('weather-day-$i'),
                          onTap: () => setState(() => _day = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 16,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  days[i] == forecast.currentDate
                                      ? 'Today'
                                      : weatherDateLabel(days[i], short: true),
                                  style: type.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                WeatherCondition(
                                  code: forecast.dailyValue('weather_code', i),
                                  size: 46,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '${weatherValue(forecast.dailyValue('temperature_2m_max', i))}°',
                                  style: type.titleLarge,
                                ),
                                Text(
                                  '${weatherValue(forecast.dailyValue('temperature_2m_min', i))}°',
                                  style: type.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Hourly forecast', style: type.titleLarge),
        const SizedBox(height: 12),
        HourlyChart(forecast: forecast, date: days[day]),
        const SizedBox(height: 16),
        Text(
          'Updated ${weatherFetchedAt(forecast.fetchedAt)} · Asia/Dhaka',
          style: type.bodySmall,
        ),
        Text(
          'Open-Meteo (CC BY 4.0) · GeoNames location data',
          style: type.bodySmall,
        ),
        const SizedBox(height: 8),
        const SelectableText('https://open-meteo.com/'),
      ],
    );
  }
}

class _WeatherMetric extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _WeatherMetric({
    required this.icon,
    required this.value,
    required this.label,
  });
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 8),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: Theme.of(context).textTheme.titleMedium),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ],
  );
}
