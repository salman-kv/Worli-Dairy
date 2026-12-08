import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../cubit/calendar_cubit.dart';
import '../cubit/calendar_day.dart';
import 'common.dart';

/// Calendar tab: every day of the month as delivered, skipped, not delivered or upcoming.
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery calendar')),
      body: BlocBuilder<CalendarCubit, CalendarState>(
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [_header(context, state), const SizedBox(height: 8), _grid(context, state), const SizedBox(height: 16), _legend()],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, CalendarState state) {
    final cubit = context.read<CalendarCubit>();
    return Row(
      children: [
        IconButton(onPressed: () => cubit.shiftMonth(-1), icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Text(DateFormat('MMMM yyyy').format(state.month),
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ),
        IconButton(onPressed: () => cubit.shiftMonth(1), icon: const Icon(Icons.chevron_right)),
      ],
    );
  }

  Widget _grid(BuildContext context, CalendarState state) {
    final first = state.month;
    final daysInMonth = DateTime.utc(first.year, first.month + 1, 0).day;
    final blanks = first.weekday - 1; // week starts on Monday
    final today = IstTime.todayId(state.now);

    final cells = <Widget>[
      for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
        Center(child: Text(d, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
      for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
      for (var n = 1; n <= daysInMonth; n++) _dayCell(context, state, IstTime.dayId(DateTime.utc(first.year, first.month, n)), n, today),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      children: cells,
    );
  }

  Widget _dayCell(BuildContext context, CalendarState state, String day, int number, String today) {
    final info = state.infoFor(day);
    final (fill, border, text) = switch (info.kind) {
      DayKind.delivered => (AppColors.green, AppColors.green, Colors.white),
      DayKind.skipped => (Colors.grey.shade400, Colors.grey.shade400, Colors.white),
      DayKind.notDelivered => (AppColors.red, AppColors.red, Colors.white),
      DayKind.upcoming => (Colors.transparent, AppColors.green, AppColors.green),
      DayKind.none => (Colors.transparent, Colors.transparent, AppColors.ink),
    };
    return GestureDetector(
      onTap: info.kind == DayKind.none ? null : () => _showDay(context, day, info),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: day == today && info.kind == DayKind.none ? AppColors.gold : border, width: 2),
        ),
        child: Text('$number', style: TextStyle(color: text, fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }

  void _showDay(BuildContext context, String day, DayInfo info) {
    final title = switch (info.kind) {
      DayKind.delivered => 'Delivered',
      DayKind.skipped => 'Skipped',
      DayKind.notDelivered => 'Not delivered',
      _ => 'Upcoming',
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(prettyDay(day), style: const TextStyle(color: AppColors.muted)),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (info.kind == DayKind.notDelivered || info.kind == DayKind.skipped) ...[
              const SizedBox(height: 6),
              Text(info.kind == DayKind.notDelivered ? 'Reason: ${info.note}' : info.note, style: const TextStyle(fontSize: 16)),
              if (info.kind == DayKind.notDelivered)
                const Text('You were not charged for this day.', style: TextStyle(color: AppColors.muted)),
            ],
            if (info.lines.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final l in info.lines) Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 16)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _legend() {
    Widget dot(Color fill, Color border, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: fill, shape: BoxShape.circle, border: Border.all(color: border, width: 2)),
            ),
            const SizedBox(width: 6),
            Text(label),
          ],
        );
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        dot(AppColors.green, AppColors.green, 'Delivered'),
        dot(Colors.grey.shade400, Colors.grey.shade400, 'Skipped or paused'),
        dot(AppColors.red, AppColors.red, 'Not delivered'),
        dot(Colors.transparent, AppColors.green, 'Upcoming'),
      ],
    );
  }
}
