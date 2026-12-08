import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../cubit/calendar_cubit.dart';
import '../cubit/calendar_day.dart';
import 'calendar_day_sheet.dart';
import 'entrance.dart';
import 'orders_day_status.dart';

/// The white card under the calendar for the selected day: a long date, then
/// the status and items, or the resting cow when nothing is planned.
class OrdersDayCard extends StatelessWidget {
  final CalendarState state;
  final CalendarCubit cubit;
  final String day;
  final VoidCallback onAddProducts;
  const OrdersDayCard({super.key, required this.state, required this.cubit, required this.day, required this.onAddProducts});

  @override
  Widget build(BuildContext context) {
    final info = state.infoFor(day);
    final status = dayStatus(info, day, state);
    final heading = DateFormat('EEEE, d MMMM').format(IstTime.parseDay(day));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        // Picking another day cross-fades the content and resizes the card.
        child: FadeSwitch(
          switchKey: '$day-${status?.label}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(heading, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
              if (status == null) _empty() else ..._details(context, info, status),
            ],
          ),
        ),
      ),
    );
  }

  /// Nothing planned: the cow, with a different title when there is nothing at all.
  Widget _empty() {
    return Center(
      child: CowEmpty(
        title: state.isEmpty ? 'No deliveries this month' : 'Nothing on this day',
        text: state.isEmpty ? 'Start a plan and your deliveries show up on this calendar.' : 'No delivery is scheduled for this day.',
        buttonLabel: 'Add products',
        onPressed: onAddProducts,
      ),
    );
  }

  List<Widget> _details(BuildContext context, DayInfo info, DayStatus status) {
    final lines = info.lines;
    final showPrice = info.kind != DayKind.notDelivered;
    return [
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: status.background, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(status.icon, color: status.color),
            const SizedBox(width: 12),
            Expanded(child: Text(status.label, style: TextStyle(color: status.color, fontSize: 17, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
      if (info.kind == DayKind.notDelivered) ...[
        const SizedBox(height: 10),
        Text('Reason: ${info.note}', style: const TextStyle(fontSize: 16, color: AppColors.ink)),
        const Text('You were not charged for this day.', style: TextStyle(fontSize: 15, color: AppColors.muted)),
      ] else if (info.kind == DayKind.skipped) ...[
        const SizedBox(height: 10),
        Text(info.note, style: const TextStyle(fontSize: 16, color: AppColors.ink)),
      ],
      if (lines.isNotEmpty) ...[
        const SizedBox(height: 10),
        for (final OrderLine l in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 17, color: AppColors.ink))),
                if (showPrice) Text(rupees(l.total), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.rust)),
              ],
            ),
          ),
      ],
      const SizedBox(height: 14),
      OutlinedButton(
        onPressed: () => showDaySheet(context, day: day, info: info, cubit: cubit),
        child: Text(info.kind == DayKind.upcoming ? 'Details and skip' : 'Details'),
      ),
    ];
  }
}
