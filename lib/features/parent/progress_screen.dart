import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/parent/parent_scaffold.dart';
import 'package:homeschooling/features/results/results_tab.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/state/parent_view_providers.dart';
import 'package:homeschooling/strings.dart';

/// How the activities went, with practice again.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Child? child = ref.watch(parentViewedChildProvider);
    return ParentScaffold(
      currentPath: '/parent/progress',
      title: Str.progressTitle,
      body: child == null
          ? const EmptyView(message: Str.emptyGeneric, icon: Icons.face_outlined)
          : ResultsView(key: ValueKey<String>('results-${child.id}'), childId: child.id),
    );
  }
}
