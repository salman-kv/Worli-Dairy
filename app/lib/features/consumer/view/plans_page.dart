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
import 'subscription_card.dart';

/// Plans tab: my subscriptions, extras, and the product catalogue.
class PlansPage extends StatelessWidget {
  const PlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plans')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => CreateSubscriptionPage.open(context),
        icon: const Icon(Icons.add),
        label: const Text('New subscription'),
      ),
      body: BlocBuilder<PlansCubit, PlansState>(
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, PlansState state) {
    final cubit = context.read<PlansCubit>();
    final subs = state.activeSubs;
    final trial = state.trialOffer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        CutoffBanner(now: state.now, settings: state.settings),
        if (trial != null) ...[
          const SizedBox(height: 12),
          InfoBanner(icon: Icons.local_offer, color: AppColors.gold, background: AppColors.goldLight, text: trialOfferText(trial)),
        ],
        const SectionTitle('My subscriptions'),
        if (subs.isEmpty)
          EmptyState(
            icon: Icons.water_drop_outlined,
            title: 'No subscriptions yet',
            text: 'Pick a product below, or start a new subscription.',
            buttonLabel: 'New subscription',
            onPressed: () => CreateSubscriptionPage.open(context),
          )
        else
          for (final s in subs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SubscriptionCard(sub: s, product: state.productById(s.productId), cubit: cubit),
            ),
        SectionTitle(
          'One-time add-ons',
          trailing: TextButton.icon(onPressed: () => showAddOnSheet(context, cubit), icon: const Icon(Icons.add), label: const Text('Add')),
        ),
        _addOns(context, state, cubit),
        const SectionTitle('Product catalogue'),
        for (final p in state.activeProducts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(p.unit),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(rupees(p.price), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.green)),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => CreateSubscriptionPage.open(context, product: p),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                      child: const Text('Subscribe'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Extra items already booked, each with a Remove button while still editable.
  Widget _addOns(BuildContext context, PlansState state, PlansCubit cubit) {
    final addOns = state.upcomingAddOns;
    if (addOns.isEmpty) {
      return const Text('Need something extra, like one more curd? Tap Add.', style: TextStyle(color: AppColors.muted));
    }
    return Column(
      children: [
        for (final a in addOns)
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_shopping_cart, color: AppColors.green),
              title: Text('${a.qty} x ${state.productById(a.productId)?.title ?? 'Item'}'),
              subtitle: Text('Only for ${prettyDay(a.day)}'),
              trailing: TextButton(onPressed: () => _remove(context, cubit, a), child: const Text('Remove')),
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
