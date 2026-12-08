import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ist_time.dart';
import '../../../../core/theme.dart';

/// A month calendar where only days from [firstDay] to 60 days later can be picked.
class StartCalendar extends StatefulWidget {
  final String firstDay;
  final String today;
  final String? selected;
  final ValueChanged<String> onPick;
  const StartCalendar({super.key, required this.firstDay, required this.today, required this.selected, required this.onPick});

  @override
  State<StartCalendar> createState() => _StartCalendarState();
}

class _StartCalendarState extends State<StartCalendar> {
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  late DateTime _month = _monthOf(IstTime.parseDay(widget.selected ?? widget.firstDay));

  static DateTime _monthOf(DateTime day) => DateTime.utc(day.year, day.month);

  String get _lastDay => IstTime.dayId(IstTime.addDays(IstTime.parseDay(widget.firstDay), 60));

  void _move(int months) => setState(() => _month = DateTime.utc(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final canGoBack = _month.isAfter(_monthOf(IstTime.parseDay(widget.firstDay)));
    final canGoForward = _month.isBefore(_monthOf(IstTime.parseDay(_lastDay)));
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.line)),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(onPressed: canGoBack ? () => _move(-1) : null, icon: const Icon(Icons.chevron_left), tooltip: 'Previous month'),
              Expanded(
                child: Text(DateFormat('MMMM yyyy').format(_month),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              IconButton(onPressed: canGoForward ? () => _move(1) : null, icon: const Icon(Icons.chevron_right), tooltip: 'Next month'),
            ],
          ),
          Row(
            children: [
              for (final d in _days) Expanded(child: Center(child: Text(d, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)))),
            ],
          ),
          const SizedBox(height: 6),
          ..._weeks(),
        ],
      ),
    );
  }

  List<Widget> _weeks() {
    final blanks = _month.weekday - 1;
    final count = DateTime.utc(_month.year, _month.month + 1, 0).day;
    final cells = <Widget>[for (var i = 0; i < blanks; i++) const SizedBox(), for (var d = 1; d <= count; d++) _cell(DateTime.utc(_month.year, _month.month, d))];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }
    return [
      for (var row = 0; row < cells.length; row += 7) Row(children: [for (final c in cells.sublist(row, row + 7)) Expanded(child: SizedBox(height: 46, child: c))]),
    ];
  }

  Widget _cell(DateTime day) {
    final id = IstTime.dayId(day);
    final enabled = id.compareTo(widget.firstDay) >= 0 && id.compareTo(_lastDay) <= 0;
    final selected = id == widget.selected;
    return Center(
      child: Semantics(
        button: true,
        selected: selected,
        enabled: enabled,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? () => widget.onPick(id) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.navy : Colors.transparent,
              border: id == widget.today && !selected ? Border.all(color: AppColors.gold, width: 1.6) : null,
            ),
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : enabled ? AppColors.ink : AppColors.muted.withValues(alpha: 0.45),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
