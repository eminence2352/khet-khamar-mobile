import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/glass_surface.dart';
import '../models/weather_data.dart';

class HourlyChart extends StatefulWidget {
  const HourlyChart({super.key, required this.forecast, required this.date});
  final WeatherForecast forecast;
  final String date;

  @override
  State<HourlyChart> createState() => _HourlyChartState();
}

class _HourlyChartState extends State<HourlyChart> {
  WeatherMetric _metric = WeatherMetric.temperature;
  int _hour = 0;

  @override
  void initState() {
    super.initState();
    _selectInitialHour();
  }

  @override
  void didUpdateWidget(HourlyChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date) _selectInitialHour();
  }

  void _selectInitialHour() {
    final current = widget.forecast.current['time'] as String? ?? '';
    _hour = widget.date == widget.forecast.currentDate
        ? int.tryParse(current.split('T').last.split(':').first) ?? 0
        : 0;
  }

  @override
  Widget build(BuildContext context) {
    final hours = widget.forecast.hoursFor(widget.date, _metric);
    final selected = hours.isEmpty ? 0 : _hour.clamp(0, hours.length - 1);
    final point = hours.isEmpty ? null : hours[selected];
    final color = _metric == WeatherMetric.temperature
        ? const Color(0xFFAA6417)
        : Theme.of(context).colorScheme.primary;
    final value =
        '${weatherValue(point?.value, decimals: _metric == WeatherMetric.rain ? 1 : 0)} ${_metric.unit}';
    return GlassSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            weatherDateLabel(widget.date),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final metric in WeatherMetric.values)
                ChoiceChip(
                  key: ValueKey('weather-metric-${metric.name}'),
                  label: Text(metric.label),
                  selected: _metric == metric,
                  onSelected: (_) => setState(() => _metric = metric),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (hours.isEmpty || hours.every((hour) => hour.value == null))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Hourly forecast unavailable for this day.'),
            )
          else ...[
            Semantics(
              liveRegion: true,
              child: Text(
                '${weatherClock(point!.time)} · $value',
                key: const ValueKey('selected-weather-hour'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (_metric == WeatherMetric.rain)
              Text('${weatherValue(point.chance)}% chance · preceding hour'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                void select(Offset position) {
                  final available = math.max(1.0, constraints.maxWidth - 24);
                  final index =
                      ((position.dx - 12) / available * (hours.length - 1))
                          .round()
                          .clamp(0, hours.length - 1);
                  if (index != _hour) setState(() => _hour = index);
                }

                return GestureDetector(
                  key: const ValueKey('weather-chart'),
                  onTapDown: (details) => select(details.localPosition),
                  onHorizontalDragUpdate: (details) =>
                      select(details.localPosition),
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, 124),
                      painter: _ForecastPainter(
                        hours: hours,
                        selected: selected,
                        color: color,
                        gridColor: Theme.of(context).colorScheme.outlineVariant,
                        includeZero: _metric != WeatherMetric.temperature,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  weatherClock(hours.first.time),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  weatherClock(hours.last.time),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
            Slider(
              key: const ValueKey('weather-hour-slider'),
              value: selected.toDouble(),
              max: math.max(1, hours.length - 1).toDouble(),
              divisions: math.max(1, hours.length - 1),
              label: '${weatherClock(point.time)} · $value',
              semanticFormatterCallback: (index) {
                final hour = hours[index.round().clamp(0, hours.length - 1)];
                return '${weatherClock(hour.time)}, ${weatherValue(hour.value, decimals: _metric == WeatherMetric.rain ? 1 : 0)} ${_metric.unit}';
              },
              onChanged: (value) => setState(() => _hour = value.round()),
            ),
            Text(
              _metric == WeatherMetric.rain
                  ? 'Precipitation in mm, including rain and snow.'
                  : 'Drag the chart to explore each hour.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Hourly details'),
              children: [
                for (var i = 0; i < hours.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: i == selected,
                    leading: i == selected
                        ? const Icon(Icons.check_circle_outline)
                        : null,
                    title: Text(
                      '${weatherClock(hours[i].time)} · ${weatherValue(hours[i].value, decimals: _metric == WeatherMetric.rain ? 1 : 0)} ${_metric.unit}',
                    ),
                    subtitle: _metric == WeatherMetric.rain
                        ? Text('${weatherValue(hours[i].chance)}% chance')
                        : null,
                    onTap: () => setState(() => _hour = i),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ForecastPainter extends CustomPainter {
  const _ForecastPainter({
    required this.hours,
    required this.selected,
    required this.color,
    required this.gridColor,
    required this.includeZero,
  });
  final List<WeatherHour> hours;
  final int selected;
  final Color color, gridColor;
  final bool includeZero;

  @override
  void paint(Canvas canvas, Size size) {
    final values = hours
        .map((hour) => hour.value?.toDouble())
        .whereType<double>()
        .toList();
    if (values.isEmpty) return;
    var low = values.reduce(math.min), high = values.reduce(math.max);
    if (includeZero) low = math.min(0, low);
    if (high - low < 1) high = low + 1;
    final area = Rect.fromLTRB(12, 10, size.width - 12, size.height - 10);
    Offset point(int index) => Offset(
      area.left + area.width * index / math.max(1, hours.length - 1),
      area.bottom -
          (hours[index].value!.toDouble() - low) / (high - low) * area.height,
    );
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .5)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = area.top + area.height * i / 2;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), gridPaint);
    }
    // Separate paths at missing values; never join a gap as invented data.
    var segment = <Offset>[];
    void drawSegment() {
      if (segment.isEmpty) return;
      final line = Path()..moveTo(segment.first.dx, segment.first.dy);
      for (final point in segment.skip(1)) {
        line.lineTo(point.dx, point.dy);
      }
      final fill = Path.from(line)
        ..lineTo(segment.last.dx, area.bottom)
        ..lineTo(segment.first.dx, area.bottom)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: .25),
              color.withValues(alpha: .02),
            ],
          ).createShader(area),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      if (segment.length == 1) {
        canvas.drawCircle(segment.first, 3, Paint()..color = color);
      }
      segment = [];
    }

    for (var i = 0; i < hours.length; i++) {
      if (hours[i].value == null) {
        drawSegment();
      } else {
        segment.add(point(i));
      }
    }
    drawSegment();
    if (hours[selected].value != null) {
      final active = point(selected);
      canvas.drawLine(
        Offset(active.dx, area.top),
        Offset(active.dx, area.bottom),
        Paint()
          ..color = color.withValues(alpha: .4)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(active, 7, Paint()..color = Colors.white);
      canvas.drawCircle(active, 4.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ForecastPainter oldDelegate) =>
      oldDelegate.hours != hours ||
      oldDelegate.selected != selected ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.includeZero != includeZero;
}
