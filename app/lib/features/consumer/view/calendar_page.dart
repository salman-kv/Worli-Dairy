import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../cubit/calendar_cubit.dart';
import '../cubit/calendar_day.dart';
import 'calendar_day_sheet.dart';
import 'common.dart';
import 'create_subscription_page.dart';

/// Calendar tab: every day of the month as delivered, skipped, not delivered
/// or upcoming. Tap any day for its details.
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery calendar')),
      body: BlocBuilder<CalendarCubit, CalendarState>(
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          if (state.isEmpty) return _empty(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _header(context, state),
              const SizedBox(height: 16),
              _grid(context, state),
              const SizedBox(height: 20),
              _legend(),
            ],
          );
        },
      ),
    );
  }

  /// No subscription and no deliveries yet.
  Widget _empty(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        EmptyState(
          icon: Icons.calendar_month_outlined,
          title: 'Your calendar is empty',
          text: 'Start a subscription and every delivery, skip and pause will show up here.',
          buttonLabel: 'Start your first subscription',
          onPressed: () => CreateSubscriptionPage.open(context),
        ),
      ],
    );
  }

  /// Month name with arrows, and a one-line summary under it.
  Widget _header(BuildContext context, CalendarState state) {
    final cubit = context.read<CalendarCubit>();
    return Column(
      children: [
        Row(
          children: [
            IconButton(onPressed: () => cubit.shiftMonth(-1), icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Text(DateFormat('MMMM yyyy').format(state.month),
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            ),
            IconButton(onPressed: () => cubit.shiftMonth(1), icon: const Icon(Icons.chevron_right)),
          ],
        ),
        Text(state.monthSummary, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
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

  /// One round day. Today has a gold ring around it. Every day can be tapped.
  Widget _dayCell(BuildContext context, CalendarState state, String day, int number, String today) {
    final info = state.infoFor(day);
    final (fill, border, text) = switch (info.kind) {
      DayKind.delivered => (AppColors.green, AppColors.green, Colors.white),
      DayKind.skipped => (Colors.grey.shade400, Colors.grey.shade400, Colors.white),
      DayKind.notDelivered => (AppColors.red, AppColors.red, Colors.white),
      DayKind.upcoming => (Colors.transparent, AppColors.green, AppColors.green),
      DayKind.none => (Colors.transparent, Colors.transparent, AppColors.ink),
    };
    final isToday = day == today;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isToday ? AppColors.gold : Colors.transparent, width: 2.5)),
      child: Material(
        color: fill,
        shape: CircleBorder(side: BorderSide(color: border, width: 2)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => showDaySheet(context, day: day, info: info, cubit: context.read<CalendarCubit>()),
          child: Center(
            child: Text('$number', style: TextStyle(color: text, fontWeight: isToday ? FontWeight.w900 : FontWeight.w700, fontSize: 15)),
          ),
        ),
      ),
    );
  }

  Widget _legend() {
    Widget dot(Color fill, Color border, String label, {Color ring = Colors.transparent}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring, width: 2)),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle, border: Border.all(color: border, width: 2)),
              ),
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
        dot(Colors.transparent, Colors.grey.shade300, 'Today', ring: AppColors.gold),
      ],
    );
  }
}
