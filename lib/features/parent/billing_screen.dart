import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/models/billing.dart';
import 'package:homeschooling/state/billing_providers.dart';
import 'package:homeschooling/state/guardian_providers.dart';
import 'package:homeschooling/state/router_guard.dart';
import 'package:homeschooling/strings.dart';

/// Parents only (child mode cannot reach parent routes): current access, and the prepaid plans from Google Play.
class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _loadedPlans = false;

  Future<void> _startTrial() async {
    ref.read(guardianProvider.notifier).reset();
    await context.push(Routes.guardian);
    ref.invalidate(billingStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<BillingStatus?> billing = ref.watch(billingStatusProvider);
    final PurchaseState purchase = ref.watch(purchaseProvider);
    final BillingStatus? status = billing.value;

    if (status != null && !_loadedPlans) {
      _loadedPlans = true;
      Future<void>.microtask(() => ref.read(purchaseProvider.notifier).load(status));
    }

    return Scaffold(
      appBar: AppBar(title: const Text(Str.billingTitle)),
      body: SafeArea(
        child: status == null
            ? (billing.isLoading
                ? const LoadingView()
                : ErrorView(message: Str.errorGeneric, onRetry: () => ref.invalidate(billingStatusProvider)))
            : ListView(padding: const EdgeInsets.all(20), children: _content(status, purchase)),
      ),
    );
  }

  List<Widget> _content(BillingStatus status, PurchaseState purchase) {
    final ThemeData theme = Theme.of(context);
    final DateTime? end = status.accessEndsAt;
    return <Widget>[
      Text(Str.billingSummary(status.state, status.daysLeft(DateTime.now())), style: theme.textTheme.titleMedium),
      if (end != null && status.canUse && status.state != 'grace') ...<Widget>[
        const SizedBox(height: 4),
        Text(Str.billingEndsOn(friendlyDate(dateOnly(end.toLocal()), dateOnly(DateTime.now())))),
      ],
      const SizedBox(height: 8),
      const Text(Str.billingNoAutoRenew),
      const SizedBox(height: 20),
      if (status.trialEligible) ...<Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(Str.billingTrialOffer(status.trialDays)),
                const SizedBox(height: 12),
                FilledButton(onPressed: _startTrial, child: const Text(Str.billingStartTrial)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (purchase.loading) const LoadingView(),
      for (final PlanOption plan in purchase.plans)
        Card(
          child: ListTile(
            key: ValueKey<String>('plan-${plan.basePlanId}'),
            title: Text(Str.billingPlanName(plan.months)),
            subtitle: Text(plan.price),
            trailing: FilledButton(
              onPressed: purchase.busy ? null : () => ref.read(purchaseProvider.notifier).buy(plan, status),
              child: const Text(Str.billingBuy),
            ),
          ),
        ),
      if (purchase.notice != null) ...<Widget>[
        const SizedBox(height: 12),
        Text(Str.billingNotice(purchase.notice!.name)),
      ],
      if (purchase.error != null) ...<Widget>[
        const SizedBox(height: 12),
        Text(errorText(purchase.error!), style: TextStyle(color: theme.colorScheme.error)),
      ],
      const SizedBox(height: 20),
      Text(Str.billingFooter, style: theme.textTheme.bodySmall),
    ];
  }
}
