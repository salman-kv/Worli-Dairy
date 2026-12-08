import 'package:flutter/material.dart';

import 'entrance.dart';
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
          Expanded(child: AnimatedPill(label: _labels[f]!, selected: value == f, onTap: () => onChanged(f))),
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
            child: AnimatedPill(label: _names[d - 1], selected: selected.contains(d), onTap: () => onToggle(d, !selected.contains(d)), compact: true),
          ),
      ],
    );
  }
}
