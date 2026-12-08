import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../models/delivery.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// Stops already delivered or marked not delivered. The header sums them up
/// ("5 delivered, 1 not delivered"); each stop is one tidy line.
class DoneSection extends StatefulWidget {
  final RiderState state;
  const DoneSection({super.key, required this.state});

  @override
  State<DoneSection> createState() => _DoneSectionState();
}

class _DoneSectionState extends State<DoneSection> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final done = widget.state.doneStops;
    if (done.isEmpty) return const SizedBox.shrink();
    final delivered = done.where((s) => s.record!.status == DeliveryStatus.delivered).length;
    final notDelivered = done.length - delivered;
    return Card(
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _open = !_open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                Expanded(child: Text('$delivered delivered, $notDelivered not delivered', style: RiderText.body)),
                Icon(_open ? Icons.expand_less : Icons.expand_more, size: 30),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Column(children: [
                  for (final stop in done) _DoneTile(stop: stop, unsynced: widget.state.isUnsynced(stop)),
                  const SizedBox(height: 6),
                ]),
        ),
      ]),
    );
  }
}

/// One finished stop: status icon, name, time and a sync tick. A second small
/// line only appears when there is something to say (reason, bottles, waiting).
class _DoneTile extends StatelessWidget {
  final Stop stop;
  final bool unsynced;
  const _DoneTile({required this.stop, required this.unsynced});

  @override
  Widget build(BuildContext context) {
    final record = stop.record!;
    final delivered = record.status == DeliveryStatus.delivered;
    final color = delivered ? RiderColors.done : RiderColors.bad;
    final time = record.clientAt == null ? '' : prettyTime(record.clientAt!).split(', ').last;
    final note = [
      if (!delivered) record.reason,
      if (delivered && record.bottlesCollected > 0) '${record.bottlesCollected} bottles back',
      if (unsynced) 'Waiting to sync',
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(stop.customerName, style: RiderText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (note.isNotEmpty)
                Text(note, style: RiderText.tiny.copyWith(color: unsynced ? RiderColors.warn : color), maxLines: 2),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            delivered ? const StatusChip.delivered() : const StatusChip.notDelivered(),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(time, style: RiderText.tiny.copyWith(color: RiderColors.calm)),
              const SizedBox(width: 6),
              Icon(
                unsynced ? Icons.cloud_upload : Icons.done_all,
                size: 20,
                color: unsynced ? RiderColors.warn : RiderColors.done,
                semanticLabel: unsynced ? 'Waiting to sync' : 'Synced',
              ),
            ]),
          ]),
        ]),
      ),
    );
  }
}
