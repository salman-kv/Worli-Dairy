import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';
import '../cubit/plans_cubit.dart';
import '../cubit/sub_filters.dart';
import '../../../core/ist_time.dart';
import 'common.dart';
import 'create_subscription_page.dart';
import 'home_cards.dart';
import 'plans_addons.dart';
import 'plans_notice.dart';
import 'subscription_card.dart';

/// My plans (pushed from the Orders tab): Current / Past pills, the cutoff
/// notice, subscription cards and one-time add-ons.
class PlansPage extends StatefulWidget {
  const PlansPage({super.key});

  /// Opens "My plans" as its own screen. The cubit is passed along because
  /// pushed pages sit outside the shell's widget tree.
  static void open(BuildContext context) {
    final cubit = context.read<PlansCubit>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(value: cubit, child: const PlansPage()),
    ));
  }

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  bool _past = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlansCubit, PlansState>(
      builder: (context, state) {
        final loaded = !state.loading && state.error == null;
        return Scaffold(
          appBar: titleBar('My plans', back: true),
          // The button only shows once there is a subscription (the empty state has its own).
          floatingActionButton: loaded && !_past && state.activeSubs.isNotEmpty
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
    final live = liveSubs(state.subs, IstTime.todayId(state.now));
    final subs = _past ? [for (final s in state.subs) if (!live.contains(s)) s] : live;
    final trial = _past ? null : state.trialOffer;

    return ListView(
      // Extra space at the bottom so nothing hides behind the floating button.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        Row(
          children: [
            _pill('Current', !_past),
            const SizedBox(width: 12),
            _pill('Past', _past),
          ],
        ),
        const SizedBox(height: 16),
        PlansNotice(now: state.now, settings: state.settings),
        if (trial != null) ...[
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.local_offer,
            color: AppColors.gold,
            background: AppColors.goldLight,
            text: trialOfferText(trial),
            actionLabel: live.isEmpty ? 'Use this offer' : null,
            onAction: () => CreateSubscriptionPage.open(context),
          ),
        ],
        const SizedBox(height: 16),
        if (subs.isEmpty)
          Card(child: _empty(context))
        else
          for (final s in subs)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SubscriptionCard(sub: s, product: state.productById(s.productId), cubit: cubit, past: _past),
            ),
        if (!_past) PlansAddOns(state: state, cubit: cubit),
      ],
    );
  }

  Widget _pill(String label, bool selected) => ChoicePill(label: label, selected: selected, onTap: () => setState(() => _past = label == 'Past'));

  Widget _empty(BuildContext context) {
    if (_past) {
      return const CowEmpty(title: 'No past plans', text: 'Plans you cancel or finish will show up here.');
    }
    return CowEmpty(
      title: 'No active plans',
      text: 'Set up a plan and fresh milk arrives on your schedule.',
      buttonLabel: 'Browse products',
      onPressed: () => CreateSubscriptionPage.open(context),
    );
  }
}
