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
/// sheets live outside the shell's widget tree. [amount] pre-fills the amount
/// (used when the customer taps an offer).
void showRechargeSheet(BuildContext context, {int? amount}) {
  final cubit = context.read<WalletCubit>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(value: cubit, child: _RechargeSheet(initialAmount: amount)),
  );
}

/// Amount chips, method, the offer you get BEFORE paying, then mock checkout.
/// After paying it shows what was credited and closes by itself.
class _RechargeSheet extends StatefulWidget {
  final int? initialAmount;
  const _RechargeSheet({this.initialAmount});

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

  // Set once the payment worked, so the success view keeps showing the same numbers.
  int? _paidAmount;
  int _paidBonus = 0;

  @override
  void initState() {
    super.initState();
    final start = widget.initialAmount;
    if (start != null && start > 0) {
      _amount = start;
      if (!_chips.contains(start)) _custom.text = '$start';
    }
  }

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _pay(Offer? offer) async {
    final cubit = context.read<WalletCubit>();
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    final amount = _amount;
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CheckoutDialog(cubit: cubit, amount: amount, isUpi: _upi, offer: offer),
    );
    if (paid != true || !mounted) return;
    setState(() {
      _paidAmount = amount;
      _paidBonus = bonus;
    });
    // Close by itself after a moment (the Done button closes it sooner).
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: _paidAmount != null ? _success(_paidAmount!, _paidBonus) : _form(),
    );
  }

  Widget _form() {
    final state = context.watch<WalletCubit>().state;
    final offer = state.bestOffer(_amount, DateTime.now());
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    final valid = _amount >= _min && _amount <= _max;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recharge wallet', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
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
          const SizedBox(height: 16),
          TextField(
            controller: _custom,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
            decoration: const InputDecoration(labelText: 'Or enter an amount', prefixText: '₹ ', helperText: 'Between ₹100 and ₹50,000'),
            onChanged: (v) => setState(() => _amount = int.tryParse(v) ?? 0),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, icon: Icon(Icons.qr_code_2), label: Text('UPI')),
              ButtonSegment(value: false, icon: Icon(Icons.credit_card), label: Text('Card')),
            ],
            selected: {_upi},
            onSelectionChanged: (s) => setState(() => _upi = s.first),
          ),
          const SizedBox(height: 16),
          _offerBox(state, offer, bonus),
          FilledButton(
            onPressed: valid ? () => _pay(offer) : null,
            child: Text(valid ? 'Pay ${rupees(_amount)}' : 'Enter an amount of ₹100 or more'),
          ),
        ],
      ),
    );
  }

  /// The saving, shown in a highlighted box before the customer pays.
  Widget _offerBox(WalletState state, Offer? offer, int bonus) {
    if (offer != null && bonus > 0) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.goldLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold, width: 1.5),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_offer, color: AppColors.gold, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You save ${rupees(bonus)} with ${offer.name}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text('Pay ${rupees(_amount)}, get ${rupees(_amount + bonus)} in your wallet.',
                      style: const TextStyle(fontSize: 15, color: AppColors.ink)),
                ],
              ),
            ),
          ],
        ),
      );
    }
    // No offer yet: hint at the next one the customer could reach.
    final today = IstTime.todayId(DateTime.now());
    for (final o in state.offers.where((o) => o.type == OfferType.rechargeBonus)) {
      final canUse = OfferRules.canUse(o, today: today, timesUsed: state.usage[o.id] ?? 0, isNewCustomer: state.subs.isEmpty);
      if (canUse && o.minRecharge > _amount) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: InfoBanner(
            icon: Icons.local_offer_outlined,
            text: 'Recharge ${rupees(o.minRecharge)} or more and get a ${rupees(o.bonus)} bonus.',
          ),
        );
      }
    }
    return const SizedBox.shrink();
  }

  /// What was credited, with a big animated check.
  Widget _success(int amount, int bonus) {
    final text = bonus > 0
        ? '${rupees(amount + bonus)} added: ${rupees(amount)} + ${rupees(bonus)} bonus'
        : '${rupees(amount)} added to your wallet';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, value, child) => Transform.scale(scale: value, child: child),
          child: const CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.green,
            child: Icon(Icons.check, size: 56, color: Colors.white),
          ),
        ),
        const SizedBox(height: 20),
        Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Thank you! Your deliveries are covered.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}
