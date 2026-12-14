import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_surface.dart';

final appRouteObserver = RouteObserver<ModalRoute<void>>();

/// Short spatial transitions; system reduced-motion settings disable movement.
class AppPageTransitions extends PageTransitionsBuilder {
  const AppPageTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final canvas = AppBackdrop(child: child);
    if (MediaQuery.disableAnimationsOf(context)) return canvas;
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.055, 0),
          end: Offset.zero,
        ).animate(curved),
        child: canvas,
      ),
    );
  }
}

class PressFeedback extends StatefulWidget {
  final Widget child;
  const PressFeedback({super.key, required this.child});
  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _pressed = true),
    onPointerUp: (_) => setState(() => _pressed = false),
    onPointerCancel: (_) => setState(() => _pressed = false),
    child: AnimatedScale(
      scale: _pressed ? .97 : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

class LiquidNavigation extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const LiquidNavigation({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    const labels = ['Feed', 'Market', 'Weather', 'Profile'];
    const icons = [
      Icons.home_outlined,
      Icons.storefront_outlined,
      Icons.wb_sunny_outlined,
      Icons.person_outline_rounded,
    ];
    const filled = [
      Icons.home_rounded,
      Icons.storefront_rounded,
      Icons.wb_sunny_rounded,
      Icons.person_rounded,
    ];
    final scheme = Theme.of(context).colorScheme;
    final height =
        64.0 + (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(0, 28);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            AnimatedPositioned(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: constraints.maxWidth / 4 * selected + 4,
              top: 4,
              bottom: 4,
              width: constraints.maxWidth / 4 - 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scheme.primary.withValues(alpha: .20),
                      scheme.primary.withValues(alpha: .09),
                    ],
                  ),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: .15),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == selected,
                      child: PressFeedback(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(28),
                          onTap: () {
                            if (i != selected) HapticFeedback.selectionClick();
                            onChanged(i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                child: Icon(
                                  i == selected ? filled[i] : icons[i],
                                  key: ValueKey('$i:${i == selected}'),
                                  color: i == selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == selected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: i == selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
