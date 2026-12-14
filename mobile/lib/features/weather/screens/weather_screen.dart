import '../services/weather_service.dart';
import '../../messages/widgets/message_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../models/weather_locations.dart';
import 'weather_dashboard.dart';
import '../../feed/screens/create_post_screen.dart';

class WeatherScreen extends ConsumerStatefulWidget {
  const WeatherScreen({super.key});
  @override
  ConsumerState<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends ConsumerState<WeatherScreen> {
  String _division = 'Dhaka';
  String _selected = 'Dhaka';
  bool _custom = false;

  Future<void> _searchOtherPlace() async {
    String query = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Find another town'),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Town in Bangladesh'),
          onChanged: (value) => query = value,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (query.trim().isNotEmpty) Navigator.pop(context, query.trim());
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
    if (name != null && mounted) {
      setState(() {
        _selected = name;
        _custom = true;
      });
    }
  }

  Widget _locationPicker(List<WeatherPlace> places) {
    final divisions = places.map((place) => place.division).toSet().toList();
    final localPlaces = places
        .where((place) => place.division == _division)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final division = DropdownButtonFormField<String>(
              key: ValueKey('weather-division-$_division'),
              initialValue: _division,
              isExpanded: true,
              menuMaxHeight: 320,
              decoration: const InputDecoration(labelText: 'Division'),
              items: [
                for (final name in divisions)
                  DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _division = value;
                    _selected = places
                        .firstWhere((place) => place.division == value)
                        .name;
                    _custom = false;
                  });
                }
              },
            );
            final city = DropdownButtonFormField<String>(
              key: ValueKey('weather-city-$_division-$_selected'),
              initialValue: _custom ? null : _selected,
              isExpanded: true,
              menuMaxHeight: 320,
              decoration: const InputDecoration(labelText: 'City / district'),
              hint: Text(
                _custom ? _selected : 'Choose a place',
                overflow: TextOverflow.ellipsis,
              ),
              items: [
                for (final place in localPlaces)
                  DropdownMenuItem(
                    value: place.name,
                    child: Text(
                      place.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selected = value;
                    _custom = false;
                  });
                }
              },
            );
            if (constraints.maxWidth < 350 ||
                MediaQuery.textScalerOf(context).scale(16) > 22) {
              return Column(
                children: [division, const SizedBox(height: 16), city],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: division),
                const SizedBox(width: 12),
                Expanded(child: city),
              ],
            );
          },
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _searchOtherPlace,
            icon: const Icon(Icons.search, size: 20),
            label: const Text('Find another town'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final forecast = ref.watch(weatherProvider(_selected));
    final places = ref.watch(weatherLocationsProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Weather & news'),
          actions: const [MessageButton()],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Weather'),
              Tab(text: 'News & resources'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: () async {
                ref.read(weatherServiceProvider).clear(_selected);
                ref.invalidate(weatherProvider(_selected));
                try {
                  await ref.read(weatherProvider(_selected).future);
                } catch (_) {
                  /* Error shown below. */
                }
              },
              child: AppContent(
                child: ListView(
                  key: const PageStorageKey('weather-forecast'),
                  padding: const EdgeInsets.all(20),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _locationPicker(places),
                    const SizedBox(height: 12),
                    forecast.when(
                      data: (data) => WeatherDashboard(data: data),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => Column(
                        children: [
                          Text(error.toString(), textAlign: TextAlign.center),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(weatherProvider(_selected)),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const NewsFeed(),
          ],
        ),
      ),
    );
  }
}

class NewsFeed extends ConsumerStatefulWidget {
  const NewsFeed({super.key});
  @override
  ConsumerState<NewsFeed> createState() => _NewsFeedState();
}

class _NewsFeedState extends ConsumerState<NewsFeed> {
  int _page = 1;
  @override
  Widget build(BuildContext context) {
    final path = '/news?page=$_page';
    return ApiView(
      path: path,
      builder: (data) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(apiDataProvider(path));
          await ref.read(apiDataProvider(path).future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if ((data['articles'] as List).isEmpty)
              const Text('No articles yet.'),
            for (final article in data['articles'])
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article['kind'] == 'resource' ? 'RESOURCE' : 'NEWS',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        article['title'],
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(article['summary']),
                      const SizedBox(height: 8),
                      Text(article['source_name']),
                      if (article['published_at'] != null)
                        Text(
                          article['published_at'].toString().split('T').first,
                        ),
                      SelectableText(article['source_url']),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy source link'),
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: article['source_url']),
                              );
                              if (context.mounted) {
                                showMessage(context, 'Source link copied');
                              }
                            },
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.share),
                            label: const Text('Share to feed'),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CreatePostScreen(
                                  initialContent:
                                      '${article['title']}\n\n${article['summary']}\n\nSource: ${article['source_url']}',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            PageControls(
              page: _page,
              hasMore: data['hasMore'],
              onChanged: (p) => setState(() => _page = p),
            ),
          ],
        ),
      ),
    );
  }
}
