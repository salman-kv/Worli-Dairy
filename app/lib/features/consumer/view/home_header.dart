import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';

/// White card at the top of Home: the logo, an initial avatar and the greeting.
class HomeHeader extends StatelessWidget {
  final String greeting;
  final String name;
  const HomeHeader({super.key, required this.greeting, required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrandLogo(height: 40),
                const Spacer(),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.navyLight,
                  child: Text(initial, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.navy)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('$greeting, $name', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
