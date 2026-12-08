import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../cubit/calendar_cubit.dart';
import 'entrance.dart';
import 'orders_day_status.dart';

/// The white month card on the Orders tab: month header with arrows, weekday
/// row, round day cells and a colour legend. [selected] is the highlighted day.
class OrdersMonthCard extends StatelessWidget {
  final CalendarState state;
  final String selected;
  final ValueChanged<String> onSelect;
  final ValueChanged<int> onShiftMonth;
  const OrdersMonthCard({
    super.key,
    required this.state,
    required this.selected,
    required this.onSelect,
    required this.onShiftMonth,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 6),
            FadeSwitch(switchKey: state.month, child: _grid()),
            const SizedBox(height: 14),
            const _Legend(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        IconButton(tooltip: 'Previous month', onPressed: () => onShiftMonth(-1), icon: const Icon(Icons.chevron_left, size: 28)),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              DateFormat('MMMM yyyy').format(state.month),
              key: ValueKey(state.month),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ),
        ),
        IconButton(tooltip: 'Next month', onPressed: () => onShiftMonth(1), icon: const Icon(Icons.chevron_right, size: 28)),
      ],
    );
  }

  Widget _grid() {
    final first = state.month;
    final daysInMonth = DateTime.utc(first.year, first.month + 1, 0).day;
    final blanks = first.weekday - 1; // week starts on Monday
    final today = IstTime.todayId(state.now);

    final cells = <Widget>[
      for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
        Center(child: Text(d, style: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w500))),
      for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
      for (var n = 1; n <= daysInMonth; n++) _dayCell(IstTime.dayId(DateTime.utc(first.year, first.month, n)), n, today),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
      children: cells,
    );
  }

  /// One round day: navy when selected, thin ring for today, a coloured dot for its status.
  Widget _dayCell(String day, int number, String today) {
    final status = dayStatus(state.infoFor(day), day, state);
    final isSelected = day == selected;
    final isToday = day == today;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelect(day),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? AppColors.navy : Colors.transparent,
            border: Border.all(color: isToday && !isSelected ? const Color(0xFFC9C7CE) : Colors.transparent, width: 1.4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 16,
                  fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.ink,
                ),
                child: Text('$number'),
              ),
              SizedBox(
                height: 8,
                child: status == null
                    ? null
                    : Center(
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: status.color,
                            border: isSelected ? Border.all(color: Colors.white, width: 1) : null,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colour key under the calendar grid.
class _Legend extends StatelessWidget {
  const _Legend();

  Widget _item(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 18,
      runSpacing: 10,
      children: [
        _item(AppColors.success, 'Delivered'),
        _item(AppColors.navy, 'Confirmed'),
        _item(AppColors.periwinkle, 'Scheduled'),
        _item(pausedBrown, 'Paused'),
        _item(AppColors.red, 'Delivery problem'),
      ],
    );
  }
}
