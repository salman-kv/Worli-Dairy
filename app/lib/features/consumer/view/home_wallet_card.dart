import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../cubit/home_cubit.dart';

/// Wallet balance at the top of Home. It turns amber when the balance is low
/// and red when it is negative, so the warning is part of the card itself.
class HomeWalletCard extends StatelessWidget {
  final HomeState state;
  final VoidCallback onRecharge;
  const HomeWalletCard({super.key, required this.state, required this.onRecharge});

  @override
  Widget build(BuildContext context) {
    final balance = state.profile?.balance ?? 0;
    final negative = balance < 0;
    final low = !negative && state.lowBalance;

    final background = negative ? AppColors.red : (low ? AppColors.gold : AppColors.green);
    final textColor = low ? AppColors.ink : Colors.white;
    final quiet = low ? AppColors.ink.withValues(alpha: 0.75) : Colors.white70;
    final buttonColor = low ? AppColors.ink : AppColors.gold;
    final buttonText = low ? Colors.white : AppColors.ink;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Wallet balance', style: TextStyle(color: quiet, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(rupees(balance), style: TextStyle(color: textColor, fontSize: 34, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_message(negative, low), style: TextStyle(color: quiet, fontSize: 14, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: onRecharge,
              style: FilledButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: buttonText,
                minimumSize: const Size(0, 48),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Recharge'),
            ),
          ],
        ),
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
