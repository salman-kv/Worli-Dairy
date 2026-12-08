import 'package:flutter/material.dart';

import '../../../core/order_rules.dart';
import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../cubit/calendar_cubit.dart';
import '../cubit/calendar_day.dart';
import '../text_helpers.dart';

/// Dark brown used for paused / skipped days (matches the app's legend).
const pausedBrown = Color(0xFF5C4413);

/// How one calendar day looks: a label, an icon and its colours.
class DayStatus {
  final String label;
  final IconData icon;
  final Color color; // dot and text colour
  final Color background; // soft box colour
  const DayStatus(this.label, this.icon, this.color, this.background);
}

/// Works out the status to show for [day], or null when nothing happens that day.
/// Upcoming days are "Confirmed" once the order is packed, otherwise "Scheduled".
DayStatus? dayStatus(DayInfo info, String day, CalendarState state) {
  switch (info.kind) {
    case DayKind.delivered:
      final r = info.record;
      final at = r == null ? null : (r.serverAt ?? r.clientAt);
      return DayStatus(at == null ? 'Delivered' : 'Delivered at ${timeOnly(at)}', Icons.check_circle, AppColors.success, AppColors.successLight);
    case DayKind.skipped:
      return const DayStatus('Skipped', Icons.event_busy, pausedBrown, AppColors.goldLight);
    case DayKind.notDelivered:
      return const DayStatus('Delivery problem', Icons.error_outline, AppColors.red, AppColors.redLight);
    case DayKind.upcoming:
      if (day == IstTime.todayId(state.now)) {
        return const DayStatus('Out for delivery today', Icons.local_shipping_outlined, AppColors.navy, AppColors.navyLight);
      }
      final open = OrderRules.canEditDay(state.now, IstTime.parseDay(day), state.settings);
      return open
          ? const DayStatus('Scheduled', Icons.schedule, AppColors.periwinkle, AppColors.navyLight)
          : const DayStatus('Confirmed', Icons.inventory_2_outlined, AppColors.navy, AppColors.navyLight);
    case DayKind.none:
      return null;
  }
}
