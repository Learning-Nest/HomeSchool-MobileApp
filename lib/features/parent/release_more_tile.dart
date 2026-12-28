import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

/// Settings switch: releases one more set of activities for the child now, then turns itself off again. Shown only
/// when LearnNest plans the days.
class ReleaseMoreTile extends ConsumerStatefulWidget {
  const ReleaseMoreTile({super.key, required this.child});

  final Child child;

  @override
  ConsumerState<ReleaseMoreTile> createState() => _ReleaseMoreTileState();
}

class _ReleaseMoreTileState extends ConsumerState<ReleaseMoreTile> {
  /// The switch is on only while the request is running, and cannot be pressed again until then.
  bool _busy = false;

  Future<void> _release() async {
    if (_busy) return;
    final Child child = widget.child;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final DailyStatus? status = await ref.read(dailyProvider.notifier).releaseMore(child.id);
    if (mounted) setState(() => _busy = false);
    final String message = status == null
        ? Str.releaseMoreFailed
        : status.reason == 'released'
            ? Str.releaseMoreDone(status.released.length, child.displayName)
            : Str.releaseMoreRefused(status.reason, child.displayName);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      key: const ValueKey<String>('settings-release-more'),
      secondary: const Icon(Icons.playlist_add),
      title: const Text(Str.releaseMoreTitle),
      subtitle: Text(Str.releaseMoreBody(widget.child.displayName)),
      value: _busy,
      onChanged: _busy ? null : (bool on) => on ? _release() : null,
    );
  }
}
