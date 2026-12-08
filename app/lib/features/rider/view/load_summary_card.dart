import 'package:flutter/material.dart';

import '../../../core/stop_builder.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';

/// Total units of each product to load from the hub. Pass [onChecked] to show
/// the "Load checked" button (today); leave it null for tomorrow's preview.
class LoadSummaryCard extends StatelessWidget {
  final List<Stop> stops;
  final VoidCallback? onChecked;
  const LoadSummaryCard({super.key, required this.stops, this.onChecked});

  @override
  Widget build(BuildContext context) {
    final totals = StopBuilder.totalsByProduct(stops);
    final names = totals.keys.toList()..sort();
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: RiderColors.warn, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.inventory_2, color: RiderColors.warn, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Load from the hub', style: RiderText.title)),
          ]),
          const SizedBox(height: 10),
          for (final name in names)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(name, style: RiderText.body.copyWith(fontSize: 20))),
                Text('${totals[name]}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              ]),
            ),
          if (onChecked != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onChecked,
              icon: const Icon(Icons.check_box, size: 28),
              label: const Text('Load checked'),
            ),
          ],
        ]),
      ),
    );
  }
}
