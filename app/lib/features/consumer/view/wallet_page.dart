import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../cubit/sub_filters.dart';
import '../cubit/wallet_cubit.dart';
import 'common.dart';
import 'plans_page.dart';
import 'wallet_activity.dart';
import 'wallet_balance_card.dart';
import 'wallet_recharge_form.dart';

/// Wallet tab: balance, my plans, add money (inline, mock Razorpay checkout),
/// AutoPay note and the recent activity statement.
class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// After a recharge, show the newest lines at the top.
  void _scrollToTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar('Wallet'),
      body: BlocConsumer<WalletCubit, WalletState>(
        listenWhen: (before, after) => before.rechargeCount != after.rechargeCount,
        listener: (context, state) => _scrollToTop(),
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, WalletState state) {
    final plans = liveSubs(state.subs, state.today).length;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        WalletBalanceCard(balance: state.balance, daysCovered: state.daysCovered),
        if (state.lowBalance) ...[
          const SizedBox(height: 16),
          LowBalanceBanner(daysCovered: state.daysCovered),
        ],
        if (state.totalSaved > 0) ...[
          const SizedBox(height: 16),
          _savedBox(state.totalSaved),
        ],
        const SizedBox(height: 16),
        _plansRow(context, plans),
        const SizedBox(height: 16),
        _addMoney(context),
        const SizedBox(height: 16),
        _autoPay(),
        const SizedBox(height: 16),
        WalletActivityCard(state: state),
      ],
    );
  }

  /// "My plans   N active": opens the plans screen.
  Widget _plansRow(BuildContext context, int active) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => PlansPage.open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Row(
            children: [
              const Icon(Icons.repeat, size: 28, color: AppColors.ink),
              const SizedBox(width: 18),
              const Expanded(child: Text('My plans', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: AppColors.ink))),
              Text('$active active', style: const TextStyle(fontSize: 16, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addMoney(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add money', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 8),
            const Text('Each delivery is paid from your wallet when it is delivered.',
                style: TextStyle(fontSize: 17, height: 1.4, color: AppColors.muted)),
            const SizedBox(height: 18),
            RechargeForm(onPaid: (amount, bonus) => showMsg(context, rechargeSuccessText(amount, bonus))),
          ],
        ),
      ),
    );
  }

  Widget _autoPay() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.bolt, size: 28, color: AppColors.ink),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AutoPay', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  SizedBox(height: 4),
                  Text('Coming soon. Top up automatically when your balance runs low.',
                      style: TextStyle(fontSize: 16, height: 1.4, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "You saved Rs X with offers and rewards so far."
  Widget _savedBox(int saved) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.savings_outlined, color: AppColors.ink, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text('You saved ${rupees(saved)} with offers and rewards so far',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }
}
