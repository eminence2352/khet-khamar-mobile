import '../../profile/screens/public_profile_screen.dart';

import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/widgets/glass_surface.dart';

String categoryLabel(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

class ListingPrice extends StatelessWidget {
  final dynamic price;
  final String unit;
  const ListingPrice({super.key, required this.price, required this.unit});
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: 'BDT $price',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        TextSpan(
          text: ' / $unit',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}

class ListingAvailability extends StatelessWidget {
  final bool sold;
  const ListingAvailability({super.key, required this.sold});
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 5,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Icon(
        sold ? Icons.check_circle_outline : Icons.inventory_2_outlined,
        size: 16,
      ),
      Text(
        sold ? 'Sold' : 'Available',
        style: Theme.of(context).textTheme.labelMedium,
      ),
    ],
  );
}

/// Contained previews keep every part of product photos visible. The detail
/// screen renders the natural ratio; this list only decodes a thumbnail.
class ListingCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onTap;
  const ListingCard({super.key, required this.listing, required this.onTap});
  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: EdgeInsets.zero,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 350 ||
                MediaQuery.textScalerOf(context).scale(16) > 22;
            final image = ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: stacked ? double.infinity : 132,
                height: stacked ? 190 : 146,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: listing['image_url'] == null
                    ? Icon(
                        Icons.storefront_outlined,
                        size: 42,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : Image.network(
                        ApiConfig.imageUrl(listing['image_url']),
                        fit: BoxFit.contain,
                        cacheWidth:
                            ((stacked ? constraints.maxWidth : 132) *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round()
                                .clamp(1, 1200),
                        semanticLabel: '${listing['title']} photo',
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                            ? child
                            : const Center(
                                child: Icon(Icons.photo_outlined, size: 36),
                              ),
                        errorBuilder: (_, error, stack) => const Center(
                          child: Icon(Icons.broken_image_outlined, size: 36),
                        ),
                      ),
              ),
            );
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  listing['title'] ?? '',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ListingPrice(
                  price: listing['price'],
                  unit: listing['unit'] ?? '',
                ),
                const SizedBox(height: 10),
                Text(
                  listing['district'] ?? '',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (listing['seller_id'] != null)
                  ProfileName(
                    userId: listing['seller_id'],
                    name: listing['seller_name'],
                  )
                else
                  Text(listing['seller_name'] ?? ''),
                const SizedBox(height: 10),
                ListingAvailability(sold: listing['status'] == 'sold'),
              ],
            );
            return Padding(
              padding: const EdgeInsets.all(12),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [image, const SizedBox(height: 16), details],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        image,
                        const SizedBox(width: 16),
                        Expanded(child: details),
                      ],
                    ),
            );
          },
        ),
      ),
    ),
  );
}
