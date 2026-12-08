import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/offer_rules.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/wallet_cubit.dart';

/// A pretend Razorpay test checkout. It collects a UPI id or a test card and
/// asks the wallet cubit to pay. Closes with true when the payment worked,
/// after a short success view. A card ending in 0000 is declined, like
/// Razorpay's failing test card (the dialog shakes and shows the reason).
class CheckoutDialog extends StatefulWidget {
  final WalletCubit cubit;
  final int amount;
  final bool isUpi;
  final Offer? offer;
  const CheckoutDialog({super.key, required this.cubit, required this.amount, required this.isUpi, this.offer});

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  final _upi = TextEditingController(text: 'success@razorpay');
  final _card = TextEditingController(text: '4111 1111 1111 1111');
  final _expiry = TextEditingController(text: '12/30');
  final _cvv = TextEditingController(text: '123');
  bool _busy = false;
  bool _done = false; // payment worked: show the success view for a moment
  int _shake = 0; // counts failures so each one shakes once
  String? _error;

  @override
  void dispose() {
    _upi.dispose();
    _card.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  void _fail(String message) => setState(() {
        _busy = false;
        _error = message;
        _shake++;
      });

  Future<void> _pay() async {
    final String method;
    if (widget.isUpi) {
      method = _upi.text.trim();
      if (!method.contains('@')) return _fail('Enter a valid UPI id, like name@bank');
    } else {
      method = _card.text.replaceAll(' ', '');
      if (method.length != 16) return _fail('Enter the 16 digit card number');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.cubit.recharge(widget.amount, method, widget.offer);
    if (!mounted) return;
    if (error != null) return _fail(error);
    setState(() {
      _busy = false;
      _done = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy && !_done,
      child: AlertDialog(
        title: _done ? null : _title(),
        content: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _done ? _success() : _form(),
        ),
        actions: _done
            ? null
            : [
                TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
                FilledButton(
                  onPressed: _busy ? null : _pay,
                  style: FilledButton.styleFrom(minimumSize: const Size(130, 50)),
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text('Pay ${rupees(widget.amount)}'),
                ),
              ],
      ),
    );
  }

  Widget _title() {
    return Row(
      children: [
        const Expanded(child: Text('Razorpay Checkout', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
        Chip(
          label: const Text('TEST MODE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          visualDensity: VisualDensity.compact,
          backgroundColor: AppColors.goldLight,
          side: BorderSide.none,
        ),
      ],
    );
  }

  /// A scaling check, the amount added and the bonus line.
  Widget _success() {
    final offer = widget.offer;
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, widget.amount);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: const CircleAvatar(radius: 38, backgroundColor: AppColors.success, child: Icon(Icons.check, size: 46, color: Colors.white)),
          ),
          const SizedBox(height: 16),
          Text('${rupees(widget.amount)} added',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.ink)),
          if (bonus > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('+ ${rupees(bonus)} bonus', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.success)),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// The form. It wobbles sideways once each time a payment fails.
  Widget _form() {
    return TweenAnimationBuilder<double>(
      key: ValueKey(_shake),
      tween: Tween(begin: _shake == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (_, t, child) => Transform.translate(offset: Offset(math.sin(t * math.pi * 5) * 9 * (1 - t), 0), child: child),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Worli Dairy wallet', style: TextStyle(color: AppColors.muted, fontSize: 16)),
            Text(rupees(widget.amount), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 16),
            if (widget.isUpi)
              TextField(controller: _upi, enabled: !_busy, decoration: const InputDecoration(labelText: 'UPI id'))
            else ...[
              TextField(
                controller: _card,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Card number'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: _expiry, enabled: !_busy, decoration: const InputDecoration(labelText: 'Expiry'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: _cvv, enabled: !_busy, obscureText: true, decoration: const InputDecoration(labelText: 'CVV'))),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(
              widget.isUpi
                  ? 'Test UPI id: success@razorpay. No real money is used.'
                  : 'Test card 4111 1111 1111 1111 works. A card ending 0000 is declined.',
              style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.35),
            ),
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
