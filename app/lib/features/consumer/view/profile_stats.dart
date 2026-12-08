import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../cubit/profile_cubit.dart';

/// "Your deliveries": three numbers in a white card, each in a warm grey tile:
/// day streak, total deliveries and bottles due.
class ProfileStats extends StatelessWidget {
  final ProfileState state;
  const ProfileStats({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Your deliveries',
      child: Row(
        children: [
          Expanded(child: _stat(Icons.local_fire_department, AppColors.gold, state.streak, 'Day streak')),
          const SizedBox(width: 10),
          Expanded(child: _stat(Icons.local_shipping_outlined, AppColors.navy, state.totalDeliveries, 'Delivered')),
          const SizedBox(width: 10),
          Expanded(child: _stat(Icons.recycling, AppColors.navy, state.profile.bottlesDue, 'Bottles due')),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, Color color, int value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 4),
          CountUp(value: value, format: (v) => '$v', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink)),
          FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
        ],
      ),
    );
  }
}
