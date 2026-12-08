import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// Top of the route: Today / Tomorrow switch, offline banner, counts and the
/// lockout countdown.
class RouteHeader extends StatelessWidget {
  final RiderState state;
  final ValueChanged<bool> onSelectTomorrow;
  const RouteHeader({super.key, required this.state, required this.onSelectTomorrow});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(minimumSize: const Size.fromHeight(52), textStyle: RiderText.body),
          segments: [
            ButtonSegment(value: false, label: Text('Today ${prettyDay(state.day).split(',').first}')),
            ButtonSegment(value: true, label: Text('Tomorrow ${prettyDay(state.tomorrow).split(',').first}')),
          ],
          selected: {state.showTomorrow},
          onSelectionChanged: (s) => onSelectTomorrow(s.first),
        ),
        const SizedBox(height: 8),
        if (state.unsyncedIds.isNotEmpty) ...[
          InfoStrip(
            icon: Icons.cloud_off,
            text: '${state.unsyncedIds.length} waiting to sync. Saved offline, will sync automatically.',
            color: RiderColors.warn,
          ),
          const SizedBox(height: 8),
        ],
        state.showTomorrow ? _tomorrow() : _today(context),
      ]),
    );
  }

  Widget _tomorrow() => InfoStrip(
        icon: state.tomorrowEditable ? Icons.edit_calendar : Icons.lock,
        text: state.tomorrowText,
        color: state.tomorrowEditable ? RiderColors.warn : RiderColors.done,
      );

  Widget _today(BuildContext context) {
    final red = Theme.of(context).colorScheme.error;
    final countdownColor = !state.windowOpen || state.urgent ? red : RiderColors.warn;
    return Column(children: [
      Row(children: [
        _Count(label: 'Pending', value: state.pendingCount, color: Colors.white),
        _Count(label: 'Delivered', value: state.deliveredCount, color: RiderColors.done),
        _Count(label: 'Not delivered', value: state.notDeliveredCount, color: red),
      ]),
      const SizedBox(height: 8),
      InfoStrip(
        icon: state.windowOpen ? Icons.timer : Icons.lock_clock,
        text: state.windowText,
        color: countdownColor,
      ),
      if (state.finishedBeforeLockout) ...[
        const SizedBox(height: 8),
        InfoStrip(
          icon: Icons.emoji_events,
          text: 'Route finished before lockout (${prettyTime(state.finishedAt!).split(', ').last})',
          color: RiderColors.done,
        ),
      ],
    ]);
  }
}

class _Count extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Count({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text('$value', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: RiderText.small),
        ]),
      );
}
