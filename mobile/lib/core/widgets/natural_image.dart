import 'package:flutter/material.dart';

/// Full-width photo with its original aspect ratio; never crops the content.
class NaturalImage extends StatelessWidget {
  final ImageProvider image;
  final BorderRadius borderRadius;
  const NaturalImage({
    super.key,
    required this.image,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ClipRRect(
      borderRadius: borderRadius,
      child: Image(
        image: constraints.maxWidth.isFinite
            ? ResizeImage.resizeIfNeeded(
                (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                    .clamp(1, 2048)
                    .round(),
                null,
                image,
              )
            : image,
        width: double.infinity,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, synchronous) =>
            synchronous || frame != null
            ? child
            : const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              ),
        errorBuilder: (_, error, stack) => const SizedBox(
          height: 120,
          child: Center(child: Icon(Icons.broken_image_outlined)),
        ),
      ),
    ),
  );
}
