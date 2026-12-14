import '../../profile/screens/public_profile_screen.dart';
import '../widgets/message_seller_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../core/widgets/natural_image.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/providers/profile_providers.dart';
import '../widgets/listing_card.dart';
import 'listing_editor.dart';
import 'seller_reviews.dart';

class ListingDetail extends ConsumerWidget {
  final int id;
  const ListingDetail({super.key, required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Listing')),
    body: ApiView(
      path: '/listings/$id',
      builder: (data) {
        final listing = Map<String, dynamic>.from(data);
        final own =
            ref.watch(myProfileProvider).value?.id == listing['seller_id'];
        return SingleChildScrollView(
          child: AppContent(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (listing['image_url'] != null)
                    NaturalImage(
                      image: NetworkImage(
                        ApiConfig.imageUrl(listing['image_url']),
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    listing['title'],
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  ListingPrice(price: listing['price'], unit: listing['unit']),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      Text(
                        '${listing['district']} · ${listing['thana']}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      ListingAvailability(sold: listing['status'] == 'sold'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'About this item',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(listing['description']),
                  const SizedBox(height: 24),
                  GlassSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Sold by',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            UserAvatar(
                              userId: listing['seller_id'],
                              name: listing['seller_name'],
                              imageUrl: listing['seller_avatar_url'],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ProfileName(
                                userId: listing['seller_id'],
                                name: listing['seller_name'],
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (!own) ...[
                          MessageSellerButton(
                            listingId: id,
                            sellerName: listing['seller_name'],
                          ),
                          const SizedBox(height: 12),
                        ],
                        SelectableText(listing['seller_phone']),
                        TextButton.icon(
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy phone number'),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: listing['seller_phone']),
                            );
                            if (context.mounted) {
                              showMessage(context, 'Phone number copied');
                            }
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.star_outline),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SellerReviews(
                                sellerId: listing['seller_id'],
                                sellerName: listing['seller_name'],
                              ),
                            ),
                          ),
                          label: Text(
                            'Seller reviews (${listing['review_count']})',
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (own) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ListingEditor(listing: listing),
                        ),
                      ),
                      label: const Text('Edit listing'),
                    ),
                    TextButton(
                      onPressed: () async {
                        if (!await confirmDelete(context, 'listing') ||
                            !context.mounted) {
                          return;
                        }
                        try {
                          await ref
                              .read(apiClientProvider)
                              .delete('/listings/$id');
                          if (!context.mounted) return;
                          ref.invalidate(apiDataProvider);
                          Navigator.pop(context);
                        } catch (e) {
                          if (context.mounted) showMessage(context, e);
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      child: const Text('Delete listing'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
