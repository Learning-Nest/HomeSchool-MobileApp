import 'package:homeschooling/models/plan.dart';

/// What the child's progress card says: how much of today's list is finished, and what comes next.
class TodayProgress {
  const TodayProgress({required this.done, required this.total, required this.moreNeeded});

  final int done;
  final int total;

  /// How many more to finish before new activities are released; 0 when that is already reached.
  final int moreNeeded;

  bool get hasSet => total > 0;
  bool get allDone => total > 0 && done >= total;
  double get ratio => total == 0 ? 0 : (done / total).clamp(0.0, 1.0).toDouble();
}

/// The server counts the newest set; the child is looking at a list that can also hold older unfinished
/// activities, and may have finished some that the server has not heard of yet. So the card never says
/// everything is done while the list still shows something to do, and it moves as soon as one is finished.
TodayProgress todayProgress(List<PlanItem> items, DailyProgress server) {
  if (server.total == 0) return const TodayProgress(done: 0, total: 0, moreNeeded: 0);
  final int finished = items.where((PlanItem i) => i.isCompleted).length;
  final int left = items.length - finished;
  final int done = finished > server.done ? finished : server.done;
  final int total = done + left > server.total ? done + left : server.total;
  final int more = server.moreNeeded < total - done ? server.moreNeeded : total - done;
  return TodayProgress(done: done, total: total, moreNeeded: more);
}
