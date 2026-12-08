import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../cubit/calendar_cubit.dart';
import '../cubit/calendar_day.dart';
import '../cutoff_text.dart';
import '../text_helpers.dart';
import 'common.dart';

/// Opens the details of one calendar day: status, items, amount, the reason
/// when it was not delivered, and "Skip this day" while it can still change.
void showDaySheet(BuildContext context, {required String day, required DayInfo info, required CalendarCubit cubit}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _DaySheet(day: day, info: info, cubit: cubit),
  );
}

class _DaySheet extends StatefulWidget {
  final String day;
  final DayInfo info;
  final CalendarCubit cubit;
  const _DaySheet({required this.day, required this.info, required this.cubit});

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  bool _busy = false;

  Future<void> _skip() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final error = await widget.cubit.skipDay(widget.day);
    if (!mounted) return;
    if (error != null) {
      setState(() => _busy = false);
      showMsg(context, error);
      return;
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('${prettyDay(widget.day)} is skipped. You can undo this on the Plans tab.')));
  }

  (IconData, Color, Color, String) _status() {
    final info = widget.info;
    switch (info.kind) {
      case DayKind.delivered:
        final r = info.record;
        final at = r == null ? null : (r.serverAt ?? r.clientAt);
        return (Icons.check_circle, AppColors.green, AppColors.greenLight, at == null ? 'Delivered' : 'Delivered at ${timeOnly(at)}');
      case DayKind.skipped:
        return (Icons.event_busy, AppColors.muted, Colors.grey.shade200, 'Skipped');
      case DayKind.notDelivered:
        return (Icons.cancel_outlined, AppColors.red, AppColors.redLight, 'Not delivered');
      case DayKind.upcoming:
        return (Icons.schedule, AppColors.ink, AppColors.goldLight, widget.day == IstTime.todayId(DateTime.now()) ? 'Out for delivery today' : 'Scheduled');
      case DayKind.none:
        return (Icons.event_available_outlined, AppColors.muted, Colors.grey.shade100, 'No delivery');
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final (icon, color, background, title) = _status();
    final lines = info.lines;
    final bill = lines.fold(0, (sum, OrderLine l) => sum + l.total);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(longDay(widget.day), style: const TextStyle(color: AppColors.muted)),
            Text(prettyDay(widget.day), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 12),
                  Expanded(child: Text(title, style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w700))),
                ],
              ),
            ),
            if (info.kind == DayKind.notDelivered) ...[
              const SizedBox(height: 12),
              Text('Reason: ${info.note}', style: const TextStyle(fontSize: 16)),
              const Text('You were not charged for this day.', style: TextStyle(color: AppColors.muted)),
            ] else if (info.kind == DayKind.skipped || info.kind == DayKind.none) ...[
              const SizedBox(height: 12),
              Text(info.kind == DayKind.none ? 'Nothing is scheduled for this day.' : info.note, style: const TextStyle(fontSize: 16)),
            ],
            if (lines.isNotEmpty) ..._items(lines, bill),
            ..._skipSection(),
          ],
        ),
      ),
    );
  }

  /// Items with prices, then what was charged (delivered) or expected (upcoming).
  List<Widget> _items(List<OrderLine> lines, int bill) {
    final info = widget.info;
    final record = info.record;
    final discount = info.kind == DayKind.delivered ? (record?.discount ?? 0) : 0;
    final charged = info.kind == DayKind.delivered ? (record?.amount ?? bill) - discount : bill;
    final showAmount = info.kind == DayKind.delivered || info.kind == DayKind.upcoming;

    return [
      const SizedBox(height: 16),
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(child: Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 16))),
              if (info.kind != DayKind.notDelivered) Text(rupees(l.total), style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      if (discount > 0)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              const Expanded(child: Text('Offer saving', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700))),
              Text('-${rupees(discount)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      if (showAmount) ...[
        const Divider(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(info.kind == DayKind.delivered ? 'Charged to wallet' : 'Expected amount',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            Text(rupees(charged), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
          ],
        ),
      ],
    ];
  }

  /// "Skip this day" for an upcoming day that can still be changed, with the cutoff wording.
  List<Widget> _skipSection() {
    final info = widget.info;
    final now = DateTime.now();
    final settings = widget.cubit.state.settings;
    final isFuture = widget.day.compareTo(IstTime.todayId(now)) > 0;
    if (info.kind != DayKind.upcoming || !isFuture) return const [];

    final at = clock(settings.cutoffHour, settings.cutoffMinute);
    final editable = OrderRules.canEditDay(now, IstTime.parseDay(widget.day), settings);
    if (!editable) {
      return [
        const SizedBox(height: 16),
        InfoBanner(
          icon: Icons.lock_clock,
          color: AppColors.red,
          background: AppColors.redLight,
          text: 'This order is already packed (orders close at $at the evening before), so it cannot be skipped. '
              'Changes now apply from ${prettyDay(firstEditableId(now, settings))}.',
        ),
      ];
    }
    final until = widget.day == IstTime.tomorrowId(now)
        ? 'You can skip until $at tonight.'
        : 'You can skip until $at on ${prettyDay(IstTime.dayId(IstTime.addDays(IstTime.parseDay(widget.day), -1)))}.';
    return [
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _busy ? null : _skip,
        icon: const Icon(Icons.event_busy),
        label: Text(_busy ? 'Skipping...' : 'Skip this day'),
      ),
      const SizedBox(height: 8),
      Text(until, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
    ];
  }
}
