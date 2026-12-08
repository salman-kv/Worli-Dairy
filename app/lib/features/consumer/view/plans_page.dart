import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import 'common.dart';
import 'create_subscription_page.dart';
import 'home_cards.dart';
import 'plan_actions.dart';
import 'product_grid.dart';
import 'subscription_card.dart';

/// Plans tab: my subscriptions, one-time extras, and the product catalogue.
class PlansPage extends StatelessWidget {
  const PlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlansCubit, PlansState>(
      builder: (context, state) {
        final loaded = !state.loading && state.error == null;
        return Scaffold(
          appBar: AppBar(title: const Text('Plans')),
          // The button only shows once there is a subscription (the empty state has its own).
          floatingActionButton: loaded && state.activeSubs.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: () => CreateSubscriptionPage.open(context),
                  icon: const Icon(Icons.add),
                  label: const Text('New subscription'),
                )
              : null,
          body: loaded ? _content(context, state) : LoadingOrError(loading: state.loading, error: state.error),
        );
      },
    );
  }

  Widget _content(BuildContext context, PlansState state) {
    final cubit = context.read<PlansCubit>();
    final subs = state.activeSubs;
    final trial = state.trialOffer;

    return ListView(
      // Extra space at the bottom so nothing hides behind the floating button.
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        CutoffBanner(now: state.now, settings: state.settings),
        if (trial != null) ...[
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.local_offer,
            color: AppColors.gold,
            background: AppColors.goldLight,
            text: trialOfferText(trial),
            actionLabel: subs.isEmpty ? 'Use this offer' : null,
            onAction: () => CreateSubscriptionPage.open(context),
          ),
        ],
        const SectionTitle('My subscriptions'),
        if (subs.isEmpty)
          Card(
            child: EmptyState(
              icon: Icons.water_drop_outlined,
              title: 'No subscriptions yet',
              text: 'Get fresh milk at your door every morning. Pick a product below or start one now.',
              buttonLabel: 'Start your first subscription',
              onPressed: () => CreateSubscriptionPage.open(context),
            ),
          )
        else
          for (final s in subs)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SubscriptionCard(sub: s, product: state.productById(s.productId), cubit: cubit),
            ),
        SectionTitle(
          'One-time add-ons',
          trailing: TextButton.icon(onPressed: () => showAddOnSheet(context, cubit), icon: const Icon(Icons.add), label: const Text('Add')),
        ),
        _addOns(context, state, cubit),
        const SectionTitle('Explore products'),
        ProductGrid(state: state),
      ],
    );
  }

  /// Extra items already booked, each with a Remove button while still editable.
  Widget _addOns(BuildContext context, PlansState state, PlansCubit cubit) {
    final addOns = state.upcomingAddOns;
    if (addOns.isEmpty) {
      return const EmptyHint(icon: Icons.add_shopping_cart, text: 'Need something extra, like one more curd? Tap Add, or pick a product below.');
    }
    return Column(
      children: [
        for (final a in addOns)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.add_shopping_cart, color: AppColors.green),
                title: Text('${a.qty} x ${state.productById(a.productId)?.title ?? 'Item'}'),
                subtitle: Text('Only for ${prettyDay(a.day)}'),
                trailing: TextButton(onPressed: () => _remove(context, cubit, a), child: const Text('Remove')),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _remove(BuildContext context, PlansCubit cubit, AddOn a) async {
    final error = await cubit.removeAddOn(a);
    if (context.mounted) showMsg(context, error ?? 'Add-on removed.');
  }
}
