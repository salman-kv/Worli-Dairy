import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';

/// The deep navy gradient used by the wallet cards on Home and Wallet.
const walletGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1B2A6B), Color(0xFF0F1646)],
);

/// Same gradient in red, for a negative balance on Home.
const walletGradientRed = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFB3392B), Color(0xFF7C1F16)],
);

/// Big navy wallet card on the Wallet tab: balance, days covered, a
/// "Secure and safe" pill and the milk bottle photo in a circle on the right.
class WalletBalanceCard extends StatelessWidget {
  final int balance;
  final int daysCovered;
  const WalletBalanceCard({super.key, required this.balance, required this.daysCovered});

  @override
  Widget build(BuildContext context) {
    final negative = balance < 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 196,
        decoration: const BoxDecoration(gradient: walletGradient),
        child: Stack(
          children: [
            Positioned(
              right: -44,
              top: 8,
              bottom: 8,
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipOval(
                  child: Container(
                    color: const Color(0xFFFBF1E3),
                    child: const FadeInAsset('assets/images/p_milk_pasteurised.jpg'),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Row(
                children: [
                  Expanded(child: _text(negative)),
                  const SizedBox(width: 96),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _text(bool negative) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('WALLET BALANCE',
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 2)),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: CountUp(
              value: balance,
              format: rupees,
              style: TextStyle(
                color: negative ? const Color(0xFFFF9C8F) : Colors.white,
                fontSize: 46,
                fontWeight: FontWeight.w600,
                height: 1.1,
              )),
        ),
        if (daysCovered > 0)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('Covers about $daysCovered ${daysCovered == 1 ? 'day' : 'days'} of milk',
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, size: 18, color: AppColors.navy),
              SizedBox(width: 8),
              Text('Secure and safe', style: TextStyle(color: AppColors.navy, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
