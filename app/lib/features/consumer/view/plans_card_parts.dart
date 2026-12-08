import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/ist_time.dart';
import '../../../core/schedule_rules.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';

/// Small round-cornered thumbnail of the product (a soft tile when unknown).
class PlanThumb extends StatelessWidget {
  final Product? product;
  const PlanThumb({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 76,
        height: 76,
        child: p == null
            ? const ColoredBox(color: AppColors.tile, child: Icon(Icons.water_drop_outlined, color: AppColors.muted))
            : ProductPhoto(product: p, height: 76),
      ),
    );
  }
}

/// A small coloured pill such as "Active", "Paused" or "Ended".
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  const StatusChip({super.key, required this.label, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

/// The next day (from tomorrow, within 60 days) this subscription delivers, or null.
String? nextDeliveryDay(Subscription s, DateTime now) {
  final start = IstTime.parseDay(IstTime.tomorrowId(now));
  for (var i = 0; i < 60; i++) {
    final day = IstTime.dayId(IstTime.addDays(start, i));
    if (ScheduleRules.qtyOn(s, day) > 0) return day;
  }
  return null;
}
