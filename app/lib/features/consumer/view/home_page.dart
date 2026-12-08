import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/home_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'create_subscription_page.dart';
import 'home_cards.dart';
import 'recharge_sheet.dart';
import 'skip_flow.dart';

/// Home tab: cutoff notice, tomorrow's delivery, wallet warning, streak, offers.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Worli Dairy')),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state.loading || state.error != null || state.profile == null) {
            return LoadingOrError(loading: state.loading, error: state.error);
          }
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, HomeState state) {
    final cubit = context.read<HomeCubit>();
    final hasPlan = state.activeSubs.isNotEmpty;
    final delivered = state.deliveredToday;
    final trial = state.trialOffer;
    final offers = state.liveOffers;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('${_greeting(state.now)}, ${state.profile!.name}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        if (delivered != null && !state.deliveredDismissed) ...[
          DeliveredCard(delivery: delivered, onDismiss: cubit.dismissDelivered),
          const SizedBox(height: 12),
        ],
        CutoffBanner(now: state.now, settings: state.settings),
        const SizedBox(height: 12),
        if (!hasPlan) _noPlan(context, trial) else ...[
          TomorrowCard(
            state: state,
            onSkip: () => skipTomorrowFlow(context, now: DateTime.now(), settings: state.settings, skip: cubit.skipDay),
            onAddOne: () => _addOne(context, state),
          ),
          if (state.lowBalance) ...[
            const SizedBox(height: 12),
            LowBalanceBanner(daysCovered: state.daysCovered, onRecharge: () => showRechargeSheet(context)),
          ],
          const SizedBox(height: 12),
          StreakCard(state: state, onClaim: (m) => _claim(context, m)),
          const SizedBox(height: 12),
          BottlesCard(due: state.profile!.bottlesDue),
        ],
        if (offers.isNotEmpty) ...[
          const SectionTitle('Offers for you'),
          OffersStrip(offers: offers),
        ],
      ],
    );
  }

  /// A new account: friendly empty state and the trial offer.
  Widget _noPlan(BuildContext context, Offer? trial) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            EmptyState(
              icon: Icons.water_drop_outlined,
              title: 'Fresh milk, every morning',
              text: 'You have no subscription yet. Start one and we deliver between 5 and 7 AM, in glass bottles.',
              buttonLabel: 'Start a subscription',
              onPressed: () => CreateSubscriptionPage.open(context),
            ),
            if (trial != null)
              InfoBanner(icon: Icons.local_offer, color: AppColors.gold, background: AppColors.goldLight, text: trialOfferText(trial)),
          ],
        ),
      ),
    );
  }

  Future<void> _addOne(BuildContext context, HomeState state) async {
    final lines = state.tomorrowLines;
    if (lines.isEmpty) return;
    final now = DateTime.now();
    final error = await context.read<HomeCubit>().addOneMore(lines.first.productId);
    if (!context.mounted) return;
    final day = prettyDay(firstEditableId(now, state.settings));
    showMsg(context, error ?? 'Added 1 extra ${lines.first.name} for $day. ${appliesText(now, state.settings)}');
  }

  Future<void> _claim(BuildContext context, int milestone) async {
    final error = await context.read<HomeCubit>().claimReward(milestone);
    if (!context.mounted) return;
    showMsg(context, error ?? 'Reward added to your wallet. Well done!');
  }

  String _greeting(DateTime now) {
    final hour = IstTime.toIst(now).hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
