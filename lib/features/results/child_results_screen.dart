import 'package:flutter/material.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/features/common/child_themed.dart';
import 'package:homeschooling/features/results/results_tab.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/strings.dart';

/// "My results": the child's own stars per subject or week. Tapping a row shows the activities, and the child can add
/// some back to today to practise (at most as many as the family's settings allow).
class ChildResultsScreen extends StatelessWidget {
  const ChildResultsScreen({super.key, required this.childId});

  final String childId;

  @override
  Widget build(BuildContext context) {
    return ChildThemed(
      child: Scaffold(
        appBar: AppBar(title: const Text(Str.myResults)),
        body: SafeArea(
          child: ResultsView(
            childId: childId,
            auth: AuthKind.child,
            kid: true,
            groups: const <ResultGroup>[ResultGroup.subject, ResultGroup.week],
          ),
        ),
      ),
    );
  }
}
