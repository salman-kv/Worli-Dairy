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
import 'entrance.dart';

/// "Rs 1,500 added: ..." text shown after a successful recharge.
String rechargeSuccessText(int amount, int bonus) => bonus > 0
    ? '${rupees(amount + bonus)} added: ${rupees(amount)} + ${rupees(bonus)} bonus'
    : '${rupees(amount)} added to your wallet';

/// The add-money form used inline on the Wallet tab and inside the recharge
/// sheet: offers box, amount pills, amount field, UPI or card, then the mock
/// Razorpay checkout. Calls [onPaid] with the amount and bonus once paid.
class RechargeForm extends StatefulWidget {
  final int? initialAmount;
  final void Function(int amount, int bonus) onPaid;
  const RechargeForm({super.key, this.initialAmount, required this.onPaid});

  @override
  State<RechargeForm> createState() => _RechargeFormState();
}

class _RechargeFormState extends State<RechargeForm> {
  static const _presets = [1000, 2000, 5000];
  static const _min = 100;
  static const _max = 50000;

  late final TextEditingController _field;
  int _amount = 1000;
  bool _upi = true;

  @override
  void initState() {
    super.initState();
    final start = widget.initialAmount;
    if (start != null && start > 0) _amount = start;
    _field = TextEditingController(text: '$_amount');
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _pick(int a) => setState(() {
        _amount = a;
        _field.text = '$a';
      });

  Future<void> _pay(Offer? offer) async {
    final cubit = context.read<WalletCubit>();
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    final amount = _amount;
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CheckoutDialog(cubit: cubit, amount: amount, isUpi: _upi, offer: offer),
    );
    if (paid == true) widget.onPaid(amount, bonus);
  }

  /// Recharge offers this customer can use today.
  List<Offer> _usable(WalletState state) {
    final today = IstTime.todayId(DateTime.now());
    return [
      for (final o in state.offers)
        if (o.type == OfferType.rechargeBonus &&
            OfferRules.canUse(o, today: today, timesUsed: state.usage[o.id] ?? 0, isNewCustomer: state.subs.isEmpty))
          o,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WalletCubit>().state;
    final offer = state.bestOffer(_amount, DateTime.now());
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, _amount);
    final valid = _amount >= _min && _amount <= _max;
    final showError = !valid && _field.text.isNotEmpty;
    final usable = _usable(state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (usable.isNotEmpty) ...[_offersBox(usable), const SizedBox(height: 16)],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _presets.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: _pill(state, _presets[i])),
            ],
          ],
        ),
        const SizedBox(height: 20),
        const Text('Amount (₹)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.ink)),
        const SizedBox(height: 8),
        TextField(
          controller: _field,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
          onChanged: (v) => setState(() => _amount = int.tryParse(v) ?? 0),
        ),
        const SizedBox(height: 8),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 14, color: showError ? AppColors.red : AppColors.muted),
          child: Text(_limitText(showError)),
        ),
        _nudge(usable),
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
        FadeSwitch(
          switchKey: '${offer?.id}-$bonus',
          child: offer != null && bonus > 0
              ? Padding(padding: const EdgeInsets.only(bottom: 16), child: _saving(offer, bonus))
              : const SizedBox.shrink(),
        ),
        FilledButton(
          onPressed: valid ? () => _pay(offer) : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          child: Text(valid ? 'Pay ${rupees(_amount)}' : _amount > _max ? 'Enter ₹50,000 or less' : 'Enter an amount of ₹100 or more'),
        ),
      ],
    );
  }

  /// The line under the amount field. It turns red when the amount is out of range.
  String _limitText(bool showError) {
    if (!showError) return 'Between ₹100 and ₹50,000';
    return _amount > _max ? 'The most you can add at once is ₹50,000' : 'The least you can add is ₹100';
  }

  Widget _pill(WalletState state, int a) {
    final offer = state.bestOffer(a, DateTime.now());
    final b = offer == null ? 0 : OfferRules.rechargeBonus(offer, a);
    return AnimatedPill(
      label: rupees(a),
      subtitle: b > 0 ? '+${rupees(b)} extra' : 'No bonus',
      selected: _amount == a,
      onTap: () => _pick(a),
    );
  }

  /// The live offers in a bordered gift box.
  Widget _offersBox(List<Offer> offers) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line, width: 1.2)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.card_giftcard, color: AppColors.success, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final o in offers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text('Get ${rupees(o.bonus)} extra on top-ups of ${rupees(o.minRecharge)} or more',
                        style: const TextStyle(fontSize: 16, height: 1.3, color: AppColors.ink)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "Add Rs X more to get Rs Y extra." for the nearest offer not yet reached.
  Widget _nudge(List<Offer> usable) {
    Offer? next;
    for (final o in usable) {
      if (o.minRecharge > _amount && (next == null || o.minRecharge < next.minRecharge)) next = o;
    }
    if (next == null || _amount <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text('Add ${rupees(next.minRecharge - _amount)} more to get ${rupees(next.bonus)} extra.',
          style: const TextStyle(fontSize: 16, color: AppColors.muted)),
    );
  }

  /// The saving, in a cream box, before the customer pays.
  Widget _saving(Offer offer, int bonus) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.local_offer_outlined, color: AppColors.ink, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You save ${rupees(bonus)} with ${offer.name}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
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
}
