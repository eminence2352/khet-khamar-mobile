import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../profile/providers/profile_providers.dart';

class SellerReviews extends ConsumerStatefulWidget {
  final int sellerId;
  final String sellerName;
  const SellerReviews({
    super.key,
    required this.sellerId,
    required this.sellerName,
  });
  @override
  ConsumerState<SellerReviews> createState() => _SellerReviewsState();
}

class _SellerReviewsState extends ConsumerState<SellerReviews> {
  int _page = 1;
  Future<void> _edit(Map? mine) async {
    final controller = TextEditingController(text: mine?['content'] ?? '');
    int rating = mine?['rating'] ?? 5;
    bool busy = false;
    final api = ref.read(apiClientProvider);
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Your seller review'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: rating,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Rating',
                    prefixIcon: Icon(Icons.star_outline),
                  ),
                  items: List.generate(
                    5,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('${i + 1} stars'),
                    ),
                  ),
                  onChanged: busy
                      ? null
                      : (v) => setDialogState(() => rating = v!),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  enabled: !busy,
                  maxLength: 1000,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Your experience',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (controller.text.trim().isEmpty) {
                        showMessage(context, 'Write a review first');
                        return;
                      }
                      setDialogState(() => busy = true);
                      try {
                        await api.put(
                          '/sellers/${widget.sellerId}/reviews/me',
                          {'rating': rating, 'content': controller.text.trim()},
                        );
                        if (!context.mounted) return;
                        ref.invalidate(apiDataProvider);
                        Navigator.pop(context);
                      } catch (e) {
                        if (context.mounted) {
                          showMessage(context, e);
                          setDialogState(() => busy = false);
                        }
                      }
                    },
              child: Text(busy ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
    // The dialog may still be animating out; dispose after its transition.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Seller reviews')),
    body: ApiView(
      path: '/sellers/${widget.sellerId}/reviews?page=$_page',
      builder: (data) => SingleChildScrollView(
        child: AppContent(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.sellerName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                GlassSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 36,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data['average'] == null
                            ? 'No rating yet'
                            : '${double.parse(data['average'].toString()).toStringAsFixed(1)} / 5',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text('${data['count']} reviews'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (ref.watch(myProfileProvider).value?.id !=
                    widget.sellerId) ...[
                  FilledButton.icon(
                    icon: const Icon(Icons.rate_review_outlined),
                    onPressed: () => _edit(data['mine']),
                    label: Text(
                      data['mine'] == null
                          ? 'Write review'
                          : 'Edit your review',
                    ),
                  ),
                  if (data['mine'] != null)
                    TextButton(
                      onPressed: () async {
                        if (!await confirmDelete(context, 'review') ||
                            !context.mounted) {
                          return;
                        }
                        try {
                          await ref
                              .read(apiClientProvider)
                              .delete('/sellers/${widget.sellerId}/reviews/me');
                          if (mounted) ref.invalidate(apiDataProvider);
                        } catch (e) {
                          if (context.mounted) showMessage(context, e);
                        }
                      },
                      child: const Text('Delete your review'),
                    ),
                ],
                const SizedBox(height: 12),
                for (final review in data['reviews'])
                  GlassSurface(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review['reviewer_name'],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          label: '${review['rating']} out of 5 stars',
                          child: ExcludeSemantics(
                            child: Wrap(
                              children: [
                                for (int i = 1; i <= 5; i++)
                                  Icon(
                                    i <= review['rating']
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 20,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(review['content']),
                      ],
                    ),
                  ),
                if ((data['reviews'] as List).isEmpty)
                  const AppEmptyState(
                    icon: Icons.rate_review_outlined,
                    title: 'No reviews yet',
                    message: 'Reviews from buyers will appear here.',
                  ),
                PageControls(
                  page: _page,
                  hasMore: data['hasMore'],
                  onChanged: (p) => setState(() => _page = p),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
