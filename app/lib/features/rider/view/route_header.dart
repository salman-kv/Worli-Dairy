import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// Sticky top of the route, kept slim so the first stop is visible:
/// the Today / Tomorrow switch, one row of small chips (counts and the
/// lockout countdown) and, only when needed, a thin offline bar.
class RouteHeader extends StatelessWidget {
  final RiderState state;
  final ValueChanged<bool> onSelectTomorrow;
  const RouteHeader({super.key, required this.state, required this.onSelectTomorrow});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: RiderText.body,
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: Colors.white,
            selectedBackgroundColor: RiderColors.warn,
            selectedForegroundColor: const Color(0xFF1B1400),
            side: const BorderSide(color: RiderColors.disabledFill),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          segments: const [
            ButtonSegment(value: false, label: Text('Today')),
            ButtonSegment(value: true, label: Text('Tomorrow')),
          ],
          selected: {state.showTomorrow},
          onSelectionChanged: (s) => onSelectTomorrow(s.first),
        ),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: state.showTomorrow ? _tomorrow() : _today(context)),
        if (!state.showTomorrow && state.stops.isNotEmpty) ...[
          const SizedBox(height: 8),
          AnimatedBar(
            value: (state.stops.length - state.openStops.length) / state.stops.length,
            color: RiderColors.done,
            background: RiderColors.raised,
            height: 6,
          ),
        ],
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topCenter,
          child: state.unsyncedIds.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(padding: const EdgeInsets.only(top: 8), child: OfflineBar(count: state.unsyncedIds.length)),
        ),
      ]),
    );
  }

  Widget _tomorrow() => Pill(
        icon: state.tomorrowEditable ? Icons.edit_calendar : Icons.lock,
        text: state.tomorrowText,
        color: state.tomorrowEditable ? RiderColors.warn : RiderColors.calm,
      );

  Widget _today(BuildContext context) {
    const red = RiderColors.bad;
    final missed = state.notDeliveredCount;
    final Color clockColor = !state.windowOpen ? RiderColors.calm : (state.urgent ? red : RiderColors.warn);
    return Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Pill(count: state.pendingCount, text: 'pending', color: Colors.white),
      Pill(count: state.deliveredCount, text: 'done', color: RiderColors.done),
      Pill(count: missed, text: 'missed', color: missed > 0 ? red : RiderColors.calm),
      Semantics(
        label: state.windowText,
        child: Pill(
          icon: state.windowOpen ? Icons.timer : Icons.lock_clock,
          text: state.countdownText,
          color: clockColor,
        ),
      ),
    ]);
  }
}

/// Slim amber bar shown while some deliveries are saved on the phone only.
class OfflineBar extends StatelessWidget {
  final int count;
  const OfflineBar({super.key, required this.count});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: RiderColors.warn.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          const PulsingDot(),
          const SizedBox(width: 10),
          const Icon(Icons.cloud_off, size: 18, color: RiderColors.warn),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$count saved on this phone, will sync automatically',
              style: RiderText.tiny.copyWith(color: RiderColors.warn, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      );
}
