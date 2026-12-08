import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format.dart';
import '../../../../core/theme.dart';
import '../../../../models/money.dart';
import '../../cubit/plans_cubit.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_state.dart';
import '../common.dart';
import '../recharge_sheet.dart';
import 'review_parts.dart';
import 'summary_sentence.dart';

/// Step 6: the sentence, the choices (tap one to change it), the price and
/// how the customer will pay.
class ReviewStep extends StatelessWidget {
  final WizardState state;
  const ReviewStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<PlansCubit>().state;
    final cubit = context.read<SubscriptionWizardCubit>();
    final quote = state.quote!;
    final trial = plans.trialOffer;
    final settings = plans.settings;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SummarySentence(state: state, fontSize: 18),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip(icon: Icons.calendar_month_outlined, text: '${prettyDay(state.startDay!)} → ${prettyDay(state.endDay!)}'),
              InfoChip(icon: Icons.local_drink_outlined, text: '${quote.bottles} bottles'),
              InfoChip(icon: Icons.local_shipping_outlined, text: 'by ${clock(settings.lockoutHour, settings.lockoutMinute)}'),
            ],
          ),
          const SizedBox(height: 18),
          _rows(cubit),
          if (trial != null) ...[
            const SizedBox(height: 14),
            _trialBanner(trial),
          ],
          const SectionTitle('Price'),
          PriceCard(state: state),
          const SectionTitle('How you will pay'),
          _payCard(context, plans, trial),
        ],
      ),
    );
  }

  Widget _rows(SubscriptionWizardCubit cubit) {
    final plan = state.length!;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ReviewRow(label: 'How often', value: state.frequencyTitle, onTap: () => cubit.edit(0)),
          const Divider(),
          ReviewRow(label: 'Bottles', value: '${state.qty} × ${state.product.unit} each time', onTap: () => cubit.edit(1)),
          const Divider(),
          ReviewRow(label: 'Plan length', value: '${plan.title} · ${plan.discountPct}% off', onTap: () => cubit.edit(2)),
          const Divider(),
          ReviewRow(label: 'Starts', value: prettyDay(state.startDay!), onTap: () => cubit.edit(3)),
          const Divider(),
          ReviewRow(label: 'Deliver to', value: 'Home · ${state.address}', onTap: () => cubit.edit(4)),
        ],
      ),
    );
  }

  Widget _trialBanner(Offer offer) {
    final t = state.trialSaving(offer);
    return InfoBanner(
      icon: Icons.local_offer,
      color: AppColors.gold,
      background: AppColors.goldLight,
      text: 'First ${offer.trialDays} days at ${rupees(offer.trialDayPrice)}/day, you save ${rupees(t.saving)}'
          '${t.deliveries < offer.trialDays ? ' (${t.deliveries} deliveries in that time)' : ''}.',
    );
  }

  /// The wallet pays each delivery when it is made. A short balance is a
  /// gentle warning with a Recharge button; it never blocks subscribing.
  Widget _payCard(BuildContext context, PlansState plans, Offer? trial) {
    final balance = plans.profile?.balance ?? 0;
    final week = state.firstWeekBill(trial);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.navyLight.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nothing to pay today. Each delivery is paid from your wallet when it arrives, about ${rupees(state.perWeek)} a week '
                  '(${rupees(state.quote!.total)} in all).', style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
              const SizedBox(height: 8),
              Text('Wallet balance: ${rupees(balance)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.navy)),
              const SizedBox(height: 4),
              const Text('Skip a day, pause or cancel any time and that day costs nothing.', style: TextStyle(fontSize: 14, color: AppColors.muted)),
            ],
          ),
        ),
        if (balance < week) ...[
          const SizedBox(height: 12),
          InfoBanner(
            icon: Icons.account_balance_wallet_outlined,
            color: AppColors.gold,
            background: AppColors.goldLight,
            text: 'Your wallet may not cover the first 7 days (about ${rupees(week)}). You can still subscribe; recharge so your deliveries do not stop.',
            actionLabel: 'Recharge',
            onAction: () => showRechargeSheet(context),
          ),
        ],
      ],
    );
  }
}
