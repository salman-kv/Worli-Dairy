import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/wallet_cubit.dart';

/// A pretend Razorpay test checkout. It collects a UPI id or a test card and
/// asks the wallet cubit to pay. Closes with true when the payment worked.
/// A card ending in 0000 is declined, like Razorpay's failing test card.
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
  String? _error;

  @override
  void dispose() {
    _upi.dispose();
    _card.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final String method;
    if (widget.isUpi) {
      method = _upi.text.trim();
      if (!method.contains('@')) return setState(() => _error = 'Enter a valid UPI id, like name@bank');
    } else {
      method = _card.text.replaceAll(' ', '');
      if (method.length != 16) return setState(() => _error = 'Enter the 16 digit card number');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.cubit.recharge(widget.amount, method, widget.offer);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Row(
          children: [
            const Expanded(child: Text('Razorpay Checkout', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
            Chip(label: const Text('TEST MODE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)), visualDensity: VisualDensity.compact, backgroundColor: AppColors.goldLight, side: BorderSide.none),
          ],
        ),
        content: SingleChildScrollView(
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
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ),
        actions: [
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
}
