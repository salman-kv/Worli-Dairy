import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../models/delivery.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// Collapsed list of stops that are already delivered or marked not delivered,
/// each with a sync tick.
class DoneSection extends StatefulWidget {
  final RiderState state;
  const DoneSection({super.key, required this.state});

  @override
  State<DoneSection> createState() => _DoneSectionState();
}

class _DoneSectionState extends State<DoneSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final done = widget.state.doneStops;
    if (done.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _open = !_open),
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(child: Text('Done (${done.length})', style: RiderText.title)),
                Icon(_open ? Icons.expand_less : Icons.expand_more, size: 32),
              ]),
            ),
          ),
        ),
        if (_open)
          for (final stop in done) _DoneTile(stop: stop, unsynced: widget.state.isUnsynced(stop)),
      ]),
    );
  }
}

class _DoneTile extends StatelessWidget {
  final Stop stop;
  final bool unsynced;
  const _DoneTile({required this.stop, required this.unsynced});

  @override
  Widget build(BuildContext context) {
    final record = stop.record!;
    final delivered = record.status == DeliveryStatus.delivered;
    final color = delivered ? RiderColors.done : Theme.of(context).colorScheme.error;
    final time = record.clientAt == null ? '' : prettyTime(record.clientAt!).split(', ').last;
    final detail = delivered
        ? 'Delivered $time${record.bottlesCollected > 0 ? ', ${record.bottlesCollected} bottles back' : ''}'
        : 'Not delivered: ${record.reason}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(children: [
        Icon(delivered ? Icons.check_circle : Icons.cancel, color: color, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(stop.customerName, style: RiderText.body),
            Text(detail, style: RiderText.small.copyWith(color: color)),
          ]),
        ),
        const SizedBox(width: 8),
        unsynced
            ? const Column(children: [
                Icon(Icons.cloud_upload, color: RiderColors.warn),
                Text('Waiting\nto sync', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: RiderColors.warn)),
              ])
            : const Icon(Icons.done_all, color: RiderColors.done),
      ]),
    );
  }
}
