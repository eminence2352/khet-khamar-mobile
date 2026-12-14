import 'package:flutter/material.dart';

import '../models/weather_data.dart';

/// Composes the existing Material icon family rather than downloading large
/// decorative weather bitmaps. The condition and day/night come from the API.
class WeatherCondition extends StatelessWidget {
  const WeatherCondition({
    super.key,
    required this.code,
    this.isDay = true,
    this.size = 120,
  });
  final dynamic code;
  final bool isDay;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = (code as num?)?.toInt();
    final clear = value == 0 || value == 1;
    final partial = value == 2;
    final storm = [95, 96, 99].contains(value);
    final snow = [71, 73, 75, 77, 85, 86].contains(value);
    final fog = [45, 48].contains(value);
    final wet = [
      51,
      53,
      55,
      56,
      57,
      61,
      63,
      65,
      66,
      67,
      80,
      81,
      82,
    ].contains(value);
    final known =
        value != null && weatherLabel(value) != 'Conditions unavailable';
    final blue = Theme.of(context).colorScheme.primary;
    final cloud = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFB7D9EF)
        : const Color(0xFFE8F6FF);
    return Semantics(
      label: '${weatherLabel(code)}${clear && !isDay ? ', night' : ''}',
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!known)
                Icon(Icons.cloud_off_outlined, size: size * .62, color: blue),
              if (clear || partial)
                Positioned(
                  top: partial ? size * .04 : size * .15,
                  right: partial ? size * .02 : size * .15,
                  child: Icon(
                    isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                    size: size * .7,
                    color: isDay
                        ? const Color(0xFFE7AD38)
                        : const Color(0xFF809FCC),
                    shadows: [
                      Shadow(
                        color: const Color(0xFFE7AD38).withValues(alpha: .2),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                ),
              if (known && !clear)
                Positioned(
                  left: size * .04,
                  top: partial ? size * .27 : size * .12,
                  child: Icon(
                    fog ? Icons.foggy : Icons.cloud_rounded,
                    size: size * .85,
                    color: cloud,
                    shadows: [
                      Shadow(
                        color: blue.withValues(alpha: .35),
                        offset: const Offset(0, 5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                ),
              if (wet || storm || snow)
                Positioned(
                  bottom: size * .06,
                  child: Icon(
                    storm
                        ? Icons.bolt_rounded
                        : snow
                        ? Icons.ac_unit_rounded
                        : Icons.water_drop_rounded,
                    size: size * .33,
                    color: storm ? const Color(0xFFE7AD38) : blue,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
