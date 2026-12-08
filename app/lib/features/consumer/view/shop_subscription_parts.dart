import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/subscription.dart';

/// Three equal pills: Daily, Alternate, Weekdays. The chosen one is navy.
class FrequencyPills extends StatelessWidget {
  final Frequency value;
  final ValueChanged<Frequency> onChanged;
  const FrequencyPills({super.key, required this.value, required this.onChanged});

  static const _labels = {Frequency.daily: 'Daily', Frequency.alternate: 'Alternate', Frequency.weekdays: 'Weekdays'};

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final f in Frequency.values) ...[
          if (f != Frequency.values.first) const SizedBox(width: 8),
          Expanded(child: _Pill(label: _labels[f]!, selected: value == f, onTap: () => onChanged(f))),
        ],
      ],
    );
  }
}

/// Round day buttons Mon..Sun for the "Weekdays" choice.
class WeekdayPills extends StatelessWidget {
  final Set<int> selected;
  final void Function(int day, bool on) onToggle;
  const WeekdayPills({super.key, required this.selected, required this.onToggle});

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var d = 1; d <= 7; d++)
          SizedBox(
            width: 62,
            child: _Pill(label: _names[d - 1], selected: selected.contains(d), onTap: () => onToggle(d, !selected.contains(d)), compact: true),
          ),
      ],
    );
  }
}

/// A rounded choice: navy when selected, white with a thin border when not.
class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  const _Pill({required this.label, required this.selected, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navy : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: compact ? 10 : 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.navy : AppColors.line, width: 1.2),
          ),
          child: Text(label, style: TextStyle(fontSize: compact ? 15 : 16, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.ink)),
        ),
      ),
    );
  }
}
