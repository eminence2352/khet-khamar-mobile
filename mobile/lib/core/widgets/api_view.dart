import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

final apiDataProvider = FutureProvider.autoDispose.family<dynamic, String>((
  ref,
  path,
) {
  ref.watch(sessionEpochProvider);
  return ref.read(apiClientProvider).get(path);
});

class ApiView extends ConsumerWidget {
  final String path;
  final Widget Function(dynamic data) builder;
  const ApiView({super.key, required this.path, required this.builder});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(apiDataProvider(path))
        .when(
          data: builder,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(apiDataProvider(path)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
  }
}

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message.toString())));
}

Future<bool> confirmDelete(BuildContext context, String item) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete $item?'),
          content: const Text('This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;
}

class PageControls extends StatelessWidget {
  final int page;
  final bool hasMore;
  final ValueChanged<int> onChanged;
  const PageControls({
    super.key,
    required this.page,
    required this.hasMore,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        tooltip: 'Previous page',
        onPressed: page > 1 ? () => onChanged(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text('Page $page'),
      IconButton(
        tooltip: 'Next page',
        onPressed: hasMore ? () => onChanged(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}
