import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/wallet_cubit.dart';
import 'checkout_dialog.dart';
import 'common.dart';

/// Opens the recharge bottom sheet. The wallet cubit is passed along because
/// sheets live outside the shell's widget tree.
void showRechargeSheet(BuildContext context) {
  final cubit = context.read<WalletCubit>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(value: cubit, child: const _RechargeSheet()),
  );
}

/// Amount chips, method, the offer you get BEFORE paying, then mock checkout.
class _RechargeSheet extends StatefulWidget {
  const _RechargeSheet();

  @override
  State<_RechargeSheet> createState() => _RechargeSheetState();
}

class _RechargeSheetState extends State<_RechargeSheet> {
  static const _chips = [500, 1000, 2000, 5000];
  static const _min = 100;
  static const _max = 50000;

  final _custom = TextEditingController();
  int _amount = 1000;
  bool _upi = true;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _pay(WalletState state, Offer? offer) async {
    final cubit = context.read<WalletCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CheckoutDialog(cubit: cubit, amount: _amount, isUpi: _upi, offer: offer),
    );
    if (paid != true) return;
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(bonus > 0
          ? '${rupees(_amount)} added, plus a ${rupees(bonus)} bonus. Thank you!'
          : '${rupees(_amount)} added to your wallet. Thank you!'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WalletCubit>().state;
    final offer = state.bestOffer(_amount, DateTime.now());
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    final valid = _amount >= _min && _amount <= _max;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recharge wallet', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in _chips)
                  ChoiceChip(
                    label: Text(rupees(a)),
                    selected: _amount == a && _custom.text.isEmpty,
                    onSelected: (_) => setState(() {
                      _custom.clear();
                      _amount = a;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _custom,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
              decoration: const InputDecoration(labelText: 'Or enter an amount', prefixText: '₹ ', helperText: 'Between ₹100 and ₹50,000'),
              onChanged: (v) => setState(() => _amount = int.tryParse(v) ?? 0),
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, icon: Icon(Icons.qr_code_2), label: Text('UPI')),
                ButtonSegment(value: false, icon: Icon(Icons.credit_card), label: Text('Card')),
              ],
              selected: {_upi},
              onSelectionChanged: (s) => setState(() => _upi = s.first),
            ),
            const SizedBox(height: 14),
            _offerBox(state, offer, bonus),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: valid ? () => _pay(state, offer) : null,
              child: Text(valid ? 'Pay ${rupees(_amount)}' : 'Enter an amount of ₹100 or more'),
            ),
          ],
        ),
      ),
    );
  }

  /// The saving, shown before the customer pays.
  Widget _offerBox(WalletState state, Offer? offer, int bonus) {
    if (offer != null && bonus > 0) {
      return InfoBanner(
        icon: Icons.local_offer,
        color: AppColors.gold,
        background: AppColors.goldLight,
        text: 'Offer: ${rupees(bonus)} bonus. You pay ${rupees(_amount)}, get ${rupees(_amount + bonus)}',
      );
    }
    // No offer yet: hint at the next one the customer could reach.
    final today = IstTime.todayId(DateTime.now());
    for (final o in state.offers.where((o) => o.type == OfferType.rechargeBonus)) {
      final canUse = OfferRules.canUse(o, today: today, timesUsed: state.usage[o.id] ?? 0, isNewCustomer: state.subs.isEmpty);
      if (canUse && o.minRecharge > _amount) {
        return InfoBanner(
          icon: Icons.local_offer_outlined,
          text: 'Recharge ${rupees(o.minRecharge)} or more and get a ${rupees(o.bonus)} bonus.',
        );
      }
    }
    return const SizedBox.shrink();
  }
}
