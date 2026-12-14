import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../providers/feed_provider.dart';

class SavePostButton extends ConsumerStatefulWidget {
  final int postId;
  final bool saved;
  const SavePostButton({super.key, required this.postId, required this.saved});
  @override
  ConsumerState<SavePostButton> createState() => _SavePostButtonState();
}

class _SavePostButtonState extends ConsumerState<SavePostButton>
    with SingleTickerProviderStateMixin {
  late bool _saved = widget.saved;
  bool _busy = false;
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: .78,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 20,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: .78,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 45,
    ),
  ]).animate(_motion);

  @override
  void didUpdateWidget(covariant SavePostButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_busy && oldWidget.saved != widget.saved) _saved = widget.saved;
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final before = _saved;
    setState(() {
      _busy = true;
      _saved = !before;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _motion.forward(from: 0);
    HapticFeedback.selectionClick();
    try {
      final api = ref.read(apiClientProvider);
      if (_saved) {
        await api.put('/posts/${widget.postId}/saved', {});
      } else {
        await api.delete('/posts/${widget.postId}/saved');
      }
      if (!mounted) return;
      ref.read(postChangeProvider.notifier).state = PostChange(
        id: widget.postId,
        saved: _saved,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = before);
      ref.read(postChangeProvider.notifier).state = PostChange(
        id: widget.postId,
        saved: before,
      );
      ScaffoldMessenger.of(context).clearSnackBars();
      showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(postChangeProvider, (_, change) {
      if (change?.id == widget.postId && change?.saved != null && !_busy) {
        setState(() => _saved = change!.saved!);
      }
    });
    return Semantics(
      toggled: _saved,
      label: _saved ? 'Remove saved post' : 'Save post',
      child: ScaleTransition(
        scale: _scale,
        child: IconButton(
          tooltip: _saved ? 'Remove from saved' : 'Save post',
          onPressed: _busy ? null : _toggle,
          style: IconButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.primary,
            disabledForegroundColor: Theme.of(context).colorScheme.primary,
          ),
          icon: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            child: Icon(
              _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              key: ValueKey(_saved),
            ),
          ),
        ),
      ),
    );
  }
}
