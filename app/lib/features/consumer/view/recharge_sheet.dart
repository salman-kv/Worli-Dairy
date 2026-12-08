import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../cubit/wallet_cubit.dart';
import 'entrance.dart';
import 'wallet_recharge_form.dart';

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

/// The shared add-money form in a bottom sheet. After paying it shows what
/// was credited and closes by itself.
class _RechargeSheet extends StatefulWidget {
  final int? initialAmount;
  const _RechargeSheet({this.initialAmount});

  @override
  State<_RechargeSheet> createState() => _RechargeSheetState();
}

class _RechargeSheetState extends State<_RechargeSheet> {
  // Set once the payment worked, so the success view keeps showing the same numbers.
  int? _paidAmount;
  int _paidBonus = 0;

  void _paid(int amount, int bonus) {
    if (!mounted) return;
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
      child: FadeSwitch(
        switchKey: _paidAmount != null,
        child: _paidAmount != null ? _success(_paidAmount!, _paidBonus) : _form(),
      ),
    );
  }

  Widget _form() {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Add money', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 16),
          RechargeForm(initialAmount: widget.initialAmount, onPaid: _paid),
        ],
      ),
    );
  }

  /// What was credited, with a big animated check.
  Widget _success(int amount, int bonus) {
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
            backgroundColor: AppColors.navy,
            child: Icon(Icons.check, size: 56, color: Colors.white),
          ),
        ),
        const SizedBox(height: 20),
        Text(rechargeSuccessText(amount, bonus),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 6),
        const Text('Thank you! Your deliveries are covered.', style: TextStyle(color: AppColors.muted, fontSize: 16)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}
