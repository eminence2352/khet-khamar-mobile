import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A fixed, inexpensive background. Scrolling surfaces do not run blur filters.
class AppBackdrop extends StatelessWidget {
  final Widget child;
  const AppBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF142A43), Color(0xFF0C1422), Color(0xFF163354)]
              : const [Color(0xFFE8F3FF), Color(0xFFF1F5FC), Color(0xFFC6E0FA)],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.9, -.95),
            radius: .85,
            colors: [
              dark ? const Color(0x123F718E) : const Color(0x70F6D9C9),
              dark ? const Color(0x003F718E) : const Color(0x00F6D9C9),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Glass appearance through fill, a light rim and one soft shadow, without
/// a BackdropFilter for each cell in a scrolling list.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final BorderRadius borderRadius;
  final bool frosted;
  const GlassSurface({
    super.key,
    required this.child,
    this.frosted = false,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final opaque =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final surface = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  Color(opaque ? 0xFF263B53 : 0xDA263B53),
                  Color(opaque ? 0xFF18293E : 0xF018293E),
                ]
              : [
                  Color(opaque ? 0xFFFFFFFF : 0xDDFFFFFF),
                  Color(
                    opaque ? 0xFFF5F9FE : (frosted ? 0x99EDF5FF : 0xE8F5F9FE),
                  ),
                ],
        ),
        border: Border.all(
          color: dark ? const Color(0xFF486079) : const Color(0xFFFDFEFF),
        ),
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x40101D2D) : const Color(0x18385F94),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
    return Padding(
      padding: margin,
      child: frosted && !opaque
          ? ClipRRect(
              borderRadius: borderRadius,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: surface,
              ),
            )
          : surface,
    );
  }
}

class AppContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const AppContent({super.key, required this.child, this.maxWidth = 720});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 42, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}
