import 'package:flutter/material.dart';

import '../../../core/stop_builder.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';

/// Total units of each product to load from the hub. Collapsed by default into
/// one slim bar; tap to see the list. Pass [onCheckedChanged] (today) to show
/// the "Load checked" button; leave it null for tomorrow's preview.
class LoadSummaryCard extends StatefulWidget {
  final List<Stop> stops;
  final bool checked;
  final ValueChanged<bool>? onCheckedChanged;
  const LoadSummaryCard({super.key, required this.stops, this.checked = false, this.onCheckedChanged});

  @override
  State<LoadSummaryCard> createState() => _LoadSummaryCardState();
}

class _LoadSummaryCardState extends State<LoadSummaryCard> {
  bool _open = false;

  void _setChecked(bool value) {
    widget.onCheckedChanged?.call(value);
    setState(() => _open = false); // fold it away once the rider has answered
  }

  @override
  Widget build(BuildContext context) {
    final totals = StopBuilder.totalsByProduct(widget.stops);
    final units = totals.values.fold<int>(0, (a, b) => a + b);
    final color = widget.checked ? RiderColors.done : RiderColors.warn;
    final summary = widget.checked ? 'Loaded: $units units, checked' : 'Load: $units units, tap to see list';
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color, width: 1.5),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(children: [
                  Icon(widget.checked ? Icons.inventory : Icons.inventory_2, color: color, size: 26),
                  const SizedBox(width: 10),
                  Expanded(child: Text(summary, style: RiderText.body)),
                  Icon(_open ? Icons.expand_less : Icons.expand_more, size: 28),
                ]),
              ),
            ),
          ),
          if (_open) _list(totals),
        ]),
      ),
    );
  }

  Widget _list(Map<String, int> totals) {
    final names = totals.keys.toList()..sort();
    final canCheck = widget.onCheckedChanged != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final name in names)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(name, style: RiderText.body)),
              const SizedBox(width: 8),
              Text('${totals[name]}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            ]),
          ),
        if (canCheck) ...[
          const SizedBox(height: 10),
          widget.checked
              ? OutlinedButton(
                  onPressed: () => _setChecked(false),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                  child: const Text('Not checked yet'),
                )
              : FilledButton.icon(
                  onPressed: () => _setChecked(true),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                    backgroundColor: RiderColors.warn,
                    foregroundColor: const Color(0xFF1B1400),
                  ),
                  icon: const Icon(Icons.check_box, size: 26),
                  label: const Text('Load checked'),
                ),
        ],
      ]),
    );
  }
}
