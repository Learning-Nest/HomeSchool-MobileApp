import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homeschooling/models/billing.dart';
import 'package:homeschooling/state/billing_providers.dart';
import 'package:homeschooling/state/router_guard.dart';
import 'package:homeschooling/strings.dart';

/// Reminder on parent screens: activities paused, or the free period / plan ends within a week.
class BillingBanner extends ConsumerWidget {
  const BillingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BillingStatus? status = ref.watch(billingStatusProvider).value;
    final DateTime now = DateTime.now();
    if (status == null || !status.needsAttention(now)) return const SizedBox.shrink();

    final ColorScheme c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        key: const ValueKey<String>('billing-banner'),
        color: c.tertiaryContainer,
        child: ListTile(
          leading: Icon(Icons.schedule, color: c.onTertiaryContainer),
          title: Text(Str.billingSummary(status.state, status.daysLeft(now)), style: TextStyle(color: c.onTertiaryContainer)),
          trailing: Icon(Icons.chevron_right, color: c.onTertiaryContainer),
          onTap: () => context.push(Routes.parentBilling),
        ),
      ),
    );
  }
}
