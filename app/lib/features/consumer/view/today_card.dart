import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../cubit/today_status.dart';
import '../text_helpers.dart';

/// Today's delivery: delivered (green), not delivered (red, with a complaint
/// button), on its way, or no delivery.
class TodayCard extends StatelessWidget {
  final TodayInfo info;
  final DairySettings settings;
  final VoidCallback onComplain;
  const TodayCard({super.key, required this.info, required this.settings, required this.onComplain});

  @override
  Widget build(BuildContext context) {
    final (icon, color, background, title) = _style();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Today', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title, style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w600, height: 1.3)),
                  ),
                ],
              ),
            ),
            if (info.kind != TodayKind.none) ..._items(),
            if (info.kind == TodayKind.notDelivered) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onComplain,
                icon: const Icon(Icons.report_problem_outlined),
                label: const Text('Raise a complaint'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  (IconData, Color, Color, String) _style() {
    switch (info.kind) {
      case TodayKind.delivered:
        final at = info.deliveredAt;
        return (Icons.check_circle, AppColors.success, AppColors.successLight, at == null ? 'Delivered' : 'Delivered at ${timeOnly(at)}');
      case TodayKind.notDelivered:
        final why = info.reason.isEmpty ? '' : ': ${info.reason}';
        return (Icons.cancel_outlined, AppColors.red, AppColors.redLight, 'Not delivered$why');
      case TodayKind.onTheWay:
        final before = clock(settings.lockoutHour, settings.lockoutMinute);
        return (Icons.local_shipping_outlined, AppColors.ink, AppColors.goldLight, 'On its way, expected before $before');
      case TodayKind.none:
        return (Icons.event_available_outlined, AppColors.muted, AppColors.tile, 'No delivery today');
    }
  }

  /// Today's items and the total (or a note that nothing was charged).
  List<Widget> _items() {
    final charged = info.kind != TodayKind.notDelivered;
    return [
      const SizedBox(height: 12),
      for (final OrderLine l in info.lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(child: Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 17, color: AppColors.ink))),
              if (charged) Text(rupees(l.total), style: const TextStyle(fontSize: 17, color: AppColors.ink)),
            ],
          ),
        ),
      if (charged) ...[
        const Divider(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(info.kind == TodayKind.delivered ? 'Charged' : 'Total', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ),
            Text(rupees(info.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.rust)),
          ],
        ),
      ] else
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('You were not charged for this day.', style: TextStyle(color: AppColors.muted)),
        ),
    ];
  }
}
