import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../cubit/home_cubit.dart';
import 'wallet_balance_card.dart';

/// Wallet balance at the top of Home, in the same navy gradient as the Wallet
/// tab with a gold Recharge button. It turns red when the balance is negative.
class HomeWalletCard extends StatelessWidget {
  final HomeState state;
  final VoidCallback onRecharge;
  const HomeWalletCard({super.key, required this.state, required this.onRecharge});

  @override
  Widget build(BuildContext context) {
    final balance = state.profile?.balance ?? 0;
    final negative = balance < 0;
    final low = !negative && state.lowBalance;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: negative ? walletGradientRed : walletGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('WALLET BALANCE',
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 2)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUp(value: balance, format: rupees, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                Text(_message(negative, low),
                    style: TextStyle(color: low ? AppColors.goldLight : Colors.white70, fontSize: 15, height: 1.3)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: onRecharge,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.ink,
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Recharge'),
          ),
        ],
      ),
    );
  }

  String _message(bool negative, bool low) {
    if (negative) return 'Please recharge so your deliveries do not stop.';
    if (state.costPerDay <= 0) return 'Used only when milk is delivered.';
    final days = state.daysCovered;
    final covers = 'Covers about $days ${days == 1 ? 'day' : 'days'} of milk';
    return low ? '$covers. Recharge soon.' : covers;
  }
}
