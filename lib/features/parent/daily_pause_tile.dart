import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

const int _kMaxPauseDays = 90;

/// Settings row for a holiday or a break: no new activities are released until the chosen date. What is already
/// planned stays. Shown only when LearnNest plans the days.
class DailyPauseTile extends ConsumerStatefulWidget {
  const DailyPauseTile({super.key, required this.child});

  final Child child;

  @override
  ConsumerState<DailyPauseTile> createState() => _DailyPauseTileState();
}

class _DailyPauseTileState extends ConsumerState<DailyPauseTile> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(dailyProvider.notifier).refreshStatus(widget.child.id));
  }

  @override
  void didUpdateWidget(DailyPauseTile old) {
    super.didUpdateWidget(old);
    if (old.child.id != widget.child.id) {
      Future<void>.microtask(() => ref.read(dailyProvider.notifier).refreshStatus(widget.child.id));
    }
  }

  Future<void> _choose() async {
    final DateTime today = dateOnly(DateTime.now());
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: addDays(today, 7),
      firstDate: today,
      lastDate: addDays(today, _kMaxPauseDays),
      helpText: Str.dailyPauseUntil,
    );
    if (picked == null || !mounted) return;
    await _apply(dateOnly(picked));
  }

  Future<void> _apply(DateTime? until) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await ref.read(dailyProvider.notifier).pause(widget.child.id, until);
    if (!ok) messenger.showSnackBar(const SnackBar(content: Text(Str.errorGeneric)));
  }

  @override
  Widget build(BuildContext context) {
    final DailyState daily = ref.watch(dailyProvider);
    final DailyStatus? status = daily.childId == widget.child.id ? daily.status : null;
    final DateTime? until = status?.pausedUntil ?? widget.child.pausedUntil;
    final DateTime today = dateOnly(DateTime.now());
    final bool paused = until != null && !until.isBefore(today);
    return ListTile(
      key: const ValueKey<String>('settings-daily-pause'),
      leading: const Icon(Icons.beach_access_outlined),
      title: const Text(Str.dailyPauseTitle),
      subtitle: Text(paused ? Str.dailyPausedUntil(friendlyDate(until!, today)) : Str.dailyPauseBody),
      trailing: paused
          ? TextButton(
              key: const ValueKey<String>('daily-resume'),
              onPressed: () => _apply(null),
              child: const Text(Str.dailyResume),
            )
          : null,
      onTap: _choose,
    );
  }
}
