import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/ist_time.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../cubit/calendar_cubit.dart';
import 'common.dart';
import 'entrance.dart';
import 'orders_day_card.dart';
import 'orders_month_card.dart';
import 'plans_page.dart';
import 'skeleton.dart';

/// Orders tab: a month calendar with round day cells, and a card for the
/// selected day below it. "My plans" in the title bar opens the plans screen.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  String? _selected; // day id; null = today

  /// Moves the month and selects its first day (or today when it is this month).
  void _shift(CalendarCubit cubit, int months) {
    final month = DateTime.utc(cubit.state.month.year, cubit.state.month.month + months);
    final today = IstTime.todayId(cubit.state.now);
    cubit.shiftMonth(months);
    setState(() => _selected = today.startsWith(IstTime.dayId(month).substring(0, 7)) ? today : IstTime.dayId(month));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar(
        'Orders',
        actions: [
          TextButton.icon(
            onPressed: () => PlansPage.open(context),
            icon: const Icon(Icons.repeat, color: AppColors.navy),
            label: const Text('My plans', style: TextStyle(fontSize: 16, color: AppColors.navy)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<CalendarCubit, CalendarState>(
        builder: (context, state) => LoadSwitcher(
          loading: state.loading,
          skeleton: const OrdersSkeleton(),
          builder: (context) => state.error != null ? LoadingOrError(loading: false, error: state.error) : _content(context, state),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CalendarState state) {
    final cubit = context.read<CalendarCubit>();
    final day = _selected ?? IstTime.todayId(state.now);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        enter(
          0,
          OrdersMonthCard(
            state: state,
            selected: day,
            onSelect: (d) => setState(() => _selected = d),
            onShiftMonth: (m) => _shift(cubit, m),
          ),
        ),
        const SizedBox(height: 16),
        enter(1, OrdersDayCard(state: state, cubit: cubit, day: day, onAddProducts: () => PlansPage.open(context))),
      ],
    );
  }
}
