import 'package:flutter/material.dart';
import 'package:homeschooling/strings.dart';

/// Said on the parent screens that would add or arrange activities, when LearnNest plans the days instead.
class ManagedBanner extends StatelessWidget {
  const ManagedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        key: const ValueKey<String>('managed-banner'),
        color: c.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.auto_awesome, color: c.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      Str.managedByLearnNest,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c.onSecondaryContainer),
                    ),
                    const SizedBox(height: 4),
                    Text(Str.managedByLearnNestBody, style: TextStyle(color: c.onSecondaryContainer)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
