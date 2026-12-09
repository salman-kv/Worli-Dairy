import 'package:flutter/material.dart';

import '../../../core/stop_builder.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';

/// Total units of each product to load from the hub. Folded into one slim row;
/// tap to see the list. Pass [onCheckedChanged] (today) to show the
/// "Load checked" button; leave it null for tomorrow's preview.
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
    final canCheck = widget.onCheckedChanged != null;
    final color = widget.checked ? RiderColors.done : AppColors.navy;
    final String summary;
    if (!canCheck) {
      summary = 'To load: $units ${units == 1 ? 'unit' : 'units'}';
    } else if (widget.checked) {
      summary = 'Loaded: $units ${units == 1 ? 'unit' : 'units'}, checked';
    } else {
      summary = 'Load $units ${units == 1 ? 'unit' : 'units'} at the hub';
    }
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: widget.checked ? RiderColors.done : AppColors.line, width: widget.checked ? 1.6 : 1),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: widget.checked ? RiderColors.doneLight : AppColors.navyLight, shape: BoxShape.circle),
                    child: Icon(widget.checked ? Icons.inventory : Icons.inventory_2_outlined, color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(summary, style: RiderText.body.copyWith(fontWeight: FontWeight.w600))),
                  Icon(_open ? Icons.expand_less : Icons.expand_more, size: 28, color: AppColors.muted),
                ]),
              ),
            ),
          ),
          if (_open) _list(totals, canCheck),
        ]),
      ),
    );
  }

  Widget _list(Map<String, int> totals, bool canCheck) {
    final names = totals.keys.toList()..sort();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(),
        const SizedBox(height: 6),
        for (final name in names)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text(name, style: RiderText.body)),
              const SizedBox(width: 8),
              Text('${totals[name]}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.navy)),
            ]),
          ),
        if (canCheck) ...[
          const SizedBox(height: 12),
          widget.checked
              ? OutlinedButton(
                  onPressed: () => _setChecked(false),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: const Text('Not checked yet'),
                )
              : FilledButton.icon(
                  onPressed: () => _setChecked(true),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.check_box_outlined, size: 24),
                  label: const Text('Load checked'),
                ),
        ],
      ]),
    );
  }
}
