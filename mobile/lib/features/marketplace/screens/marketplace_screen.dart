import '../../messages/widgets/message_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../profile/providers/profile_providers.dart';
import '../widgets/listing_card.dart';
import 'listing_detail.dart';
import 'listing_editor.dart';

class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});
  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '', _district = '';
  String? _category;
  bool _mine = false;
  int _page = 1;

  String get _path => Uri(
    path: '/listings',
    queryParameters: {
      'page': '$_page',
      'mine': '$_mine',
      if (_query.isNotEmpty) 'q': _query,
      'category': ?_category,
      if (_district.isNotEmpty) 'district': _district,
    },
  ).toString();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _searchListings() => setState(() {
    _query = _search.text.trim();
    _page = 1;
  });

  Future<void> _showFilters() async {
    String? category = _category;
    bool mine = _mine;
    final district = TextEditingController(text: _district);
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: AppContent(
            maxWidth: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Find what you need',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                DropdownButtonFormField<String>(
                  initialValue: category ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('All categories'),
                    ),
                    ...listingCategories.map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(categoryLabel(c)),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      update(() => category = value == '' ? null : value),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: district,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'District',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('My listings'),
                  subtitle: const Text('Includes sold items'),
                  value: mine,
                  onChanged: (value) => update(() => mine = value),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Show listings'),
                ),
                TextButton(
                  onPressed: () {
                    district.clear();
                    update(() {
                      category = null;
                      mine = false;
                    });
                  },
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final selectedDistrict = district.text.trim();
    // Keep the controller alive until the closing sheet has finished animating.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    district.dispose();
    if (applied != true || !mounted) return;
    setState(() {
      _category = category;
      _district = selectedDistrict;
      _mine = mine;
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(myProfileProvider).value?.role;
    final path = _path;
    final result = ref.watch(apiDataProvider(path));
    final filters = [
      if (_category != null) categoryLabel(_category!),
      if (_district.isNotEmpty) _district,
      if (_mine) 'My listings',
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marketplace'),
        actions: const [MessageButton()],
      ),
      floatingActionButton: ['seller', 'admin'].contains(role)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ListingEditor()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Sell'),
            )
          : null,
      body: AppBackdrop(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(apiDataProvider(path));
            await ref.read(apiDataProvider(path).future);
          },
          child: CustomScrollView(
            key: const PageStorageKey('marketplace-scroll'),
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: AppContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _search,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _searchListings(),
                                decoration: InputDecoration(
                                  hintText: 'Search the market',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: IconButton(
                                    tooltip: 'Search',
                                    onPressed: _searchListings,
                                    icon: const Icon(Icons.arrow_forward),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Filter listings',
                              onPressed: _showFilters,
                              icon: Badge(
                                isLabelVisible: filters.isNotEmpty,
                                label: Text('${filters.length}'),
                                child: const Icon(Icons.tune),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          _mine ? 'Your listings' : 'From the community',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (filters.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              for (final filter in filters)
                                Chip(label: Text(filter)),
                              TextButton(
                                onPressed: () => setState(() {
                                  _category = null;
                                  _district = '';
                                  _mine = false;
                                  _page = 1;
                                }),
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              ...result.when(
                loading: () => [
                  const SliverToBoxAdapter(
                    child: AppContent(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: LinearProgressIndicator(),
                      ),
                    ),
                  ),
                ],
                error: (error, _) => [
                  SliverToBoxAdapter(
                    child: AppContent(
                      child: AppEmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Could not load listings',
                        message: error.toString(),
                        action: FilledButton(
                          onPressed: () =>
                              ref.invalidate(apiDataProvider(path)),
                          child: const Text('Retry'),
                        ),
                      ),
                    ),
                  ),
                ],
                data: (data) {
                  final listings = data['listings'] as List;
                  return [
                    if (listings.isEmpty)
                      const SliverToBoxAdapter(
                        child: AppContent(
                          child: AppEmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No listings yet',
                            message:
                                'Try another search or change your filters.',
                          ),
                        ),
                      ),
                    SliverList.builder(
                      itemCount: listings.length,
                      itemBuilder: (context, index) {
                        final item = Map<String, dynamic>.from(listings[index]);
                        return AppContent(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: ListingCard(
                              listing: item,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ListingDetail(id: item['id']),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    SliverToBoxAdapter(
                      child: AppContent(
                        child: PageControls(
                          page: _page,
                          hasMore: data['hasMore'],
                          onChanged: (page) {
                            setState(() => _page = page);
                            if (_scroll.hasClients) _scroll.jumpTo(0);
                          },
                        ),
                      ),
                    ),
                  ];
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}
