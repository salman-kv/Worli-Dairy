import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/streak_rules.dart';
import '../../../core/theme.dart';
import '../cubit/home_cubit.dart';

/// White streak card with progress to the next milestone. Reached milestones
/// look earned (gold with a check); the rest are greyed. Claim buttons stay.
class StreakCard extends StatelessWidget {
  final HomeState state;
  final Future<void> Function(int milestone) onClaim;
  const StreakCard({super.key, required this.state, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final streak = state.streak;
    final next = StreakRules.next(streak);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 52, height: 52, decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.local_fire_department, color: AppColors.gold, size: 30)),
                const SizedBox(width: 12),
                Text('$streak', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(width: 12),
                const Expanded(child: Text('delivery streak', style: TextStyle(fontSize: 18, color: AppColors.muted))),
              ],
            ),
            const SizedBox(height: 12),
            if (next != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (streak / next).clamp(0, 1).toDouble(),
                  minHeight: 10,
                  backgroundColor: AppColors.tile,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text('${next - streak} more ${next - streak == 1 ? 'delivery' : 'deliveries'} to the $next-day reward '
                  '(${rupees(StreakRules.milestones[next]!)})', style: const TextStyle(fontSize: 16, color: AppColors.ink)),
            ] else
              const Text('You have reached every milestone. Wonderful!', style: TextStyle(fontSize: 16, color: AppColors.ink)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final m in StreakRules.milestones.keys) _milestone(m, streak >= m)],
            ),
            for (final m in state.unclaimed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton.icon(
                  onPressed: () => onClaim(m),
                  icon: const Icon(Icons.card_giftcard),
                  label: Text('Claim ${rupees(StreakRules.milestones[m]!)} reward ($m-day streak)'),
                ),
              ),
            const SizedBox(height: 12),
            const Text('A vacation pause keeps your streak safe. Only a failed payment resets it.',
                style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.35)),
          ],
        ),
      ),
    );
  }

  /// A milestone chip: filled gold with a check when reached, grey when not.
  Widget _milestone(int days, bool reached) {
    return Chip(
      avatar: Icon(reached ? Icons.check_circle : Icons.lock_outline, size: 18, color: reached ? AppColors.ink : AppColors.muted),
      label: Text('$days days'),
      labelStyle: TextStyle(fontWeight: FontWeight.w700, color: reached ? AppColors.ink : AppColors.muted),
      backgroundColor: reached ? AppColors.gold : AppColors.tile,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
