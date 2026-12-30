import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/common/child_themed.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/common/subject_emoji.dart';
import 'package:homeschooling/features/common/theme_picker.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/results/child_results_screen.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/textbooks.dart';
import 'package:homeschooling/models/today.dart';
import 'package:homeschooling/state/child_mode_providers.dart';
import 'package:homeschooling/state/plan_providers.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/state/router_guard.dart';
import 'package:homeschooling/state/session_player_providers.dart';
import 'package:homeschooling/state/textbook_providers.dart';
import 'package:homeschooling/state/theme_providers.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';
import 'package:homeschooling/theme/theme_options.dart';

/// The child's whole world while the device is in child mode: today's plan and nothing else — no settings,
/// no navigation to parent screens. Leaving requires a grown-up's PIN (see `_switchProfile`).
class ChildHomeScreen extends ConsumerStatefulWidget {
  const ChildHomeScreen({super.key});

  @override
  ConsumerState<ChildHomeScreen> createState() => _ChildHomeScreenState();
}

class _ChildHomeScreenState extends ConsumerState<ChildHomeScreen> with WidgetsBindingObserver {
  String? _loadedForChildId;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  /// A device left open overnight should show the new day's activities when it is picked up again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final String? id = _loadedForChildId;
    if (state == AppLifecycleState.resumed && id != null) unawaited(_refresh(id));
  }

  /// Asks LearnNest to release today's activities (a no-op when a grown-up plans by hand, or when it already did
  /// today), then loads Today. A failed release never blocks Today.
  Future<void> _refresh(String childId) async {
    await ref.read(dailyProvider.notifier).sync(childId);
    if (!mounted) return;
    await ref.read(todayProvider.notifier).load(childId, auth: AuthKind.child);
  }

  /// Back from an activity: ask again how far the set has got. Today's list is only reloaded when that released
  /// something new, so an activity finished offline is not shown as unfinished again.
  Future<void> _afterActivity(String childId) async {
    if (!mounted) return;
    ref.invalidate(nextUpProvider(childId));
    await ref.read(dailyProvider.notifier).sync(childId);
    if (!mounted) return;
    if (ref.read(dailyProvider).status?.released.isNotEmpty ?? false) {
      await ref.read(todayProvider.notifier).load(childId, auth: AuthKind.child);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ActiveChildState active = ref.watch(activeChildProvider);
    final Child? child = active.child;

    if (child != null && _loadedForChildId != child.id) {
      _loadedForChildId = child.id;
      Future<void>.microtask(() => _refresh(child.id));
    }

    final ThemeOption option = ref.watch(themeSettingsProvider.select((ThemeSettings t) => t.forChild(child?.id)));

    return PopScope(
      canPop: false,
      child: ChildThemed(
        child: Scaffold(
          appBar: AppBar(
            title: Text(child == null ? Str.appName : Str.greeting(dayPart(DateTime.now()), child.displayName)),
            automaticallyImplyLeading: false,
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('child-theme-button'),
                icon: const Icon(Icons.palette_rounded),
                tooltip: Str.themeButtonTooltip,
                onPressed: child == null ? null : () => _pickTheme(context, ref, child.id, option.id),
              ),
              IconButton(
                icon: const Icon(Icons.swap_horiz),
                tooltip: Str.backToParent,
                onPressed: () => _switchProfile(context, ref),
              ),
            ],
          ),
          body: SafeArea(
            child: _body(active, child == null ? null : Padding(
                    padding: EdgeInsets.zero,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilledButton.tonalIcon(
                            key: const ValueKey<String>('child-theme-bar'),
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: () => _pickTheme(context, ref, child.id, option.id),
                            icon: Alive(kind: aliveKindFor(option.id), amount: 0.5, child: Text(option.emoji, style: const TextStyle(fontSize: 22))),
                            label: Text(Str.themeCurrent(option.name)),
                          ),
                          FilledButton.tonalIcon(
                            key: const ValueKey<String>('child-results-button'),
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: () => _openResults(child.id),
                            icon: const Alive(kind: AliveKind.twinkle, child: Text('\u2B50', style: TextStyle(fontSize: 22))),
                            label: const Text(Str.myResults),
                          ),
                        ],
                      ),
                    ),
                  )),
          ),
        ),
      ),
    );
  }

  Future<void> _openResults(String childId) async {
    // A plain route, not go_router: child mode only allows the child home and the player there.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext _) => ChildResultsScreen(childId: childId)),
    );
    // Back from results: practice may have been added to today.
    if (mounted) await ref.read(todayProvider.notifier).load(childId, auth: AuthKind.child);
  }

  void _pickTheme(BuildContext context, WidgetRef ref, String childId, String currentId) {
    showThemePicker(
      context,
      title: Str.themeChooseKid,
      selectedId: currentId,
      onSelected: (String id) => ref.read(themeSettingsProvider.notifier).setChild(childId, id),
    );
  }

  Widget _body(ActiveChildState active, Widget? pills) {
    // The theme and results buttons scroll away with the list; on screens without a list they stay on top.
    Widget wrap(Widget w) => pills == null
        ? w
        : Column(
            children: <Widget>[
              Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: Align(alignment: Alignment.centerLeft, child: pills)),
              Expanded(child: w),
            ],
          );
    if (active.busy || active.child == null) return wrap(const LoadingView());
    final TodayState today = ref.watch(todayProvider);
    if (today.loading && today.items.isEmpty) return wrap(const LoadingView());
    if (today.error != null && today.items.isEmpty) {
      return wrap(ErrorView.fromException(
        today.error!,
        onRetry: () => _refresh(active.child!.id),
      ));
    }
    // Textbook order: what the child can do next in the textbooks a parent chose. Any failure just leaves this
    // empty, so the screen shows today's plan exactly as before.
    final String childId = active.child!.id;
    final List<NextUpItem> upNext = ref.watch(nextUpProvider(childId)).asData?.value ?? const <NextUpItem>[];
    final Set<String> planned = today.items.map((PlanItem i) => i.activity.id).toSet();
    final List<NextUpItem> extra = upNext.where((NextUpItem n) => !planned.contains(n.activity.id)).toList();
    // LearnNest's own plan: how far through the current set, and why nothing new arrived when that is so.
    final DailyState daily = ref.watch(dailyProvider);
    final DailyStatus? status = daily.childId == childId && daily.isSystem ? daily.status : null;
    final TodayProgress? progress = status == null ? null : todayProgress(today.items, status.progress);
    final bool hasHeader = progress != null && progress.hasSet;
    if (today.items.isEmpty && extra.isEmpty) {
      // Finished is not the same as nothing planned: keep the count on screen and say so.
      if (progress != null && progress.allDone && status!.reason != 'paused') {
        return wrap(_EmptyToday(message: Str.allDoneToday, header: _ProgressHeader(progress: progress)));
      }
      return wrap(_EmptyToday(message: status == null ? Str.noActivitiesToday : _statusMessage(status)));
    }

    final int planCount = today.items.length;
    final int lead = (hasHeader ? 1 : 0) + (pills == null ? 0 : 1);
    final int total = lead + planCount + (extra.isEmpty ? 0 : extra.length + 1);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(nextUpProvider(childId));
        await _refresh(childId);
      },
      // The bar stays on screen so that it is plain there is more below.
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: total,
        itemBuilder: (BuildContext context, int rawIndex) {
          if (pills != null && rawIndex == 0) return Padding(padding: const EdgeInsets.only(bottom: 12), child: Align(alignment: Alignment.centerLeft, child: pills));
          if (hasHeader && rawIndex == (pills == null ? 0 : 1)) return _ProgressHeader(progress: progress, hasMore: extra.isNotEmpty);
          final int index = rawIndex - lead;
          if (index < planCount) {
            return _ActivityCard(item: today.items[index], index: index, onBack: () => _afterActivity(childId));
          }
          final int k = index - planCount;
          if (k == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                progress != null && progress.allDone ? Str.moreToTryTitle : Str.upNextTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            );
          }
          return _NextUpCard(item: extra[k - 1], index: planCount + k, onBack: () => _afterActivity(childId));
        },
        ),
      ),
    );
  }

  String _statusMessage(DailyStatus status) {
    final String? reason = status.reason;
    if (reason == 'paused' && status.pausedUntil != null) return Str.dailyPausedUntil(friendlyDate(status.pausedUntil!, dateOnly(DateTime.now())));
    if (reason == null || reason == 'released' || reason == 'already_released_today') return Str.noActivitiesToday;
    return Str.dailyReason(reason);
  }

  Future<void> _switchProfile(BuildContext context, WidgetRef ref) async {
    final String? token = await context.push<String>(Routes.pinVerify);
    if (token == null || !context.mounted) return;
    final bool ok = await ref.read(activeChildProvider.notifier).exitToParentMode(token);
    if (ok && context.mounted) context.go(Routes.profiles);
  }
}

/// "Today: 3 of 5 done" with a bar, and what is still needed before new activities come.
class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.progress, this.hasMore = false});

  final TodayProgress progress;

  /// Whether there are activities under the list that can still be tried.
  final bool hasMore;

  String get _hint {
    if (progress.allDone) return hasMore ? Str.dailyAllDoneMore : Str.dailyAllDone;
    if (progress.moreNeeded > 0) return Str.dailyMoreNeeded(progress.moreNeeded);
    return Str.dailyUnlockedLeft(progress.total - progress.done);
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette palette = KidPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const ValueKey<String>('daily-progress'),
        color: palette.paper,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: OnPaper(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  Str.dailyProgress(progress.done, progress.total),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: palette.tileText, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress.ratio, minHeight: 10, borderRadius: BorderRadius.circular(6)),
                const SizedBox(height: 8),
                Text(_hint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday({this.message = Str.noActivitiesToday, this.header});

  final String message;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (header != null) header!,
            Text(p.mascot, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends ConsumerWidget {
  const _ActivityCard({required this.item, required this.index, required this.onBack});

  final PlanItem item;
  final int index;
  final Future<void> Function() onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool done = item.isCompleted;
    final KidPalette p = KidPalette.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: p.paper.withValues(alpha: 0.8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: done ? null : () => _start(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(16),
          // Dark themes have light default text: OnPaper keeps the card readable on its light background.
          child: OnPaper(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.tile(index), shape: BoxShape.circle),
                  child: done
                      ? Icon(Icons.check_rounded, size: 34, color: p.tileText)
                      : Alive(kind: AliveKind.pulse, phase: index * 0.17, amount: 0.7, child: Text(subjectEmoji(item.activity.subjectCode), style: const TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 12),
                // The title column gets all the remaining width; the button sits under the text (not beside it)
                // so a long title never gets squeezed into a sliver on a narrow phone.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.activity.title,
                        key: ValueKey<String>('activity-title-${item.id}'),
                        // Theme.of(context) here is the screen's (light-on-dark) theme, not OnPaper's, so set the ink explicitly.
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text('${item.activity.durationMin} min'),
                      if (item.isPractice || item.carryOver) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: <Widget>[
                            if (item.isPractice) Chip(key: ValueKey<String>('practice-tag-${item.id}'), label: const Text(Str.practiceTag), visualDensity: VisualDensity.compact),
                            if (item.carryOver && !item.isPractice) Chip(key: ValueKey<String>('earlier-tag-${item.id}'), label: const Text(Str.fromEarlier), visualDensity: VisualDensity.compact),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (done)
                        const Text('\u2B50 ${Str.activityDone}', style: TextStyle(fontWeight: FontWeight.w800))
                      else
                        FilledButton(
                          key: ValueKey<String>('activity-start-${item.id}'),
                          onPressed: () => _start(context, ref),
                          child: Text(item.status == 'in_progress' ? Str.continueActivity : Str.startActivity),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final Child? child = ref.read(activeChildProvider).child;
    if (child == null) return;
    ref.read(playerProvider.notifier).open(
          childId: child.id,
          summary: item.activity,
          planItemId: item.id,
        );
    await context.push('${Routes.player}/${item.activity.id}');
    await onBack();
  }
}

/// An activity from the child's textbook path (no parent plan item behind it).
class _NextUpCard extends ConsumerWidget {
  const _NextUpCard({required this.item, required this.index, required this.onBack});

  final NextUpItem item;
  final int index;
  final Future<void> Function() onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final KidPalette p = KidPalette.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: p.paper.withValues(alpha: 0.8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _start(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: OnPaper(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.tile(index), shape: BoxShape.circle),
                  child: Alive(kind: AliveKind.pulse, phase: index * 0.17, amount: 0.7, child: Text(subjectEmoji(item.activity.subjectCode), style: const TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.activity.title,
                        key: ValueKey<String>('next-up-title-${item.activity.id}'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text('${item.activity.durationMin} min'),
                      const SizedBox(height: 8),
                      FilledButton(
                        key: ValueKey<String>('next-up-start-${item.activity.id}'),
                        onPressed: () => _start(context, ref),
                        child: Text(item.attempted ? Str.retry : Str.startActivity),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final Child? child = ref.read(activeChildProvider).child;
    if (child == null) return;
    ref.read(playerProvider.notifier).open(childId: child.id, summary: item.activity);
    await context.push('${Routes.player}/${item.activity.id}');
    // Back from the player: the finished activity drops off this list and the count is asked for again.
    await onBack();
  }
}
