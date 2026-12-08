import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../../../models/money.dart';
import '../cubit/home_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'complaint_sheet.dart';
import 'create_subscription_page.dart';
import 'entrance.dart';
import 'skeleton.dart';
import 'home_cards.dart';
import 'home_header.dart';
import 'home_wallet_card.dart';
import 'offer_cards.dart';
import 'recharge_sheet.dart';
import 'skip_flow.dart';
import 'streak_card.dart';
import 'today_card.dart';

/// Home tab: wallet, today, tomorrow, streak and offers.
class HomePage extends StatelessWidget {
  /// Switches the app to the Wallet tab (the shell owns the tabs).
  final VoidCallback onOpenWallet;
  const HomePage({super.key, required this.onOpenWallet});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) => LoadSwitcher(
            loading: state.loading,
            skeleton: const HomeSkeleton(),
            builder: (context) => state.error != null || state.profile == null
                ? LoadingOrError(loading: false, error: state.error)
                : _content(context, state),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, HomeState state) {
    final cubit = context.read<HomeCubit>();
    final hasPlan = state.activeSubs.isNotEmpty;
    final trial = state.trialOffer;
    // A new customer sees the trial offer in the welcome card, so keep it out of the strip.
    final offers = [for (final o in state.usableOffers) if (hasPlan || o.id != trial?.id) o];
    final today = state.todayStatus;

    // Each main card fades in a little after the one above it.
    var step = 0;
    Widget card(Widget child) => Padding(padding: const EdgeInsets.only(bottom: 16), child: enter(step++, child));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        card(HomeHeader(greeting: _greeting(state.now), name: state.profile!.name)),
        card(HomeWalletCard(state: state, onRecharge: () => _recharge(context))),
        if (state.lowBalance || (state.profile?.balance ?? 0) < 0)
          card(LowBalanceBanner(daysCovered: state.daysCovered, onRecharge: () => _recharge(context))),
        if (!hasPlan)
          card(_welcome(context, trial))
        else ...[
          card(TodayCard(info: today, settings: state.settings, onComplain: () => _complain(context))),
          card(TomorrowCard(
            state: state,
            onSkip: () => skipTomorrowFlow(context, now: DateTime.now(), settings: state.settings, skip: cubit.skipDay),
            onAddOne: () => _addOne(context, state),
          )),
          card(StreakCard(state: state, onClaim: (m) => _claim(context, m))),
          card(BottlesCard(due: state.profile!.bottlesDue)),
        ],
        if (offers.isNotEmpty)
          card(Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Offers for you', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 14),
                  OffersStrip(offers: offers, onTap: (o) => _openOffer(context, o)),
                ],
              ),
            ),
          )),
      ],
    );
  }

  /// A new account: a friendly welcome, one big button and the trial offer.
  Widget _welcome(BuildContext context, Offer? trial) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            EmptyState(
              icon: Icons.water_drop_outlined,
              title: 'Welcome to Worli Dairy',
              text: 'Fresh milk in glass bottles, at your door between 5 and 7 AM. Start a subscription and we take care of the rest.',
              buttonLabel: 'Start your first subscription',
              onPressed: () => CreateSubscriptionPage.open(context),
            ),
            if (trial != null)
              InfoBanner(
                icon: Icons.local_offer,
                color: AppColors.gold,
                background: AppColors.goldLight,
                text: trialOfferText(trial),
                actionLabel: 'Use this offer',
                onAction: () => CreateSubscriptionPage.open(context),
              ),
          ],
        ),
      ),
    );
  }

  /// Opens the Wallet tab and the recharge sheet on top of it.
  void _recharge(BuildContext context, {int? amount}) {
    onOpenWallet();
    showRechargeSheet(context, amount: amount);
  }

  /// A recharge offer opens the recharge sheet with its minimum amount. The trial offer opens Create subscription.
  void _openOffer(BuildContext context, Offer offer) {
    if (offer.type == OfferType.trialPrice) {
      CreateSubscriptionPage.open(context);
    } else {
      _recharge(context, amount: offer.minRecharge);
    }
  }

  void _complain(BuildContext context) =>
      showComplaintSheet(context, context.read<ProfileCubit>(), type: ComplaintType.missed);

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
