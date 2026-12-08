import 'package:flutter/material.dart';

import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../cutoff_text.dart';

/// The cream notice box with a clock: when changes for tomorrow close.
class PlansNotice extends StatelessWidget {
  final DateTime now;
  final DairySettings settings;
  const PlansNotice({super.key, required this.now, required this.settings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(tomorrowLocked(now, settings) ? Icons.lock_clock : Icons.schedule, size: 26, color: AppColors.ink),
          const SizedBox(width: 14),
          Expanded(child: Text(cutoffMessage(now, settings), style: const TextStyle(fontSize: 16, height: 1.35, color: AppColors.ink))),
        ],
      ),
    );
  }
}
