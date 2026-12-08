import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../cubit/profile_cubit.dart';

/// A compact row of three numbers: streak, total deliveries, bottles due.
class ProfileStats extends StatelessWidget {
  final ProfileState state;
  const ProfileStats({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _stat(Icons.local_fire_department, AppColors.gold, '${state.streak}', 'Day streak')),
        const SizedBox(width: 12),
        Expanded(child: _stat(Icons.local_shipping_outlined, AppColors.green, '${state.totalDeliveries}', 'Deliveries')),
        const SizedBox(width: 12),
        Expanded(child: _stat(Icons.recycling, AppColors.green, '${state.profile.bottlesDue}', 'Bottles due')),
      ],
    );
  }

  Widget _stat(IconData icon, Color color, String value, String label) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
