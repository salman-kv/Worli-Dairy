import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';

/// The things a customer can do to a subscription. Each one says clearly
/// when the change starts, and shows the repository's message if it is refused.

/// Vacation: pick a date range. The earliest start is the first editable day.
Future<void> pauseFlow(BuildContext context, PlansCubit cubit, Subscription s) async {
  final now = DateTime.now();
  final firstId = firstEditableId(now, cubit.state.settings);
  final first = IstTime.parseDay(firstId);
  final range = await showDateRangePicker(
    context: context,
    firstDate: DateTime(first.year, first.month, first.day),
    lastDate: DateTime(first.year + 1, first.month, first.day),
    helpText: 'Pause deliveries. Earliest start: ${prettyDay(firstId)}',
    saveText: 'Pause',
  );
  if (range == null || !context.mounted) return;
  final from = IstTime.dayId(DateTime.utc(range.start.year, range.start.month, range.start.day));
  final to = IstTime.dayId(DateTime.utc(range.end.year, range.end.month, range.end.day));
  final error = await cubit.pause(s, from, to);
  if (!context.mounted) return;
  showMsg(context, error ?? 'Paused from ${prettyDay(from)} to ${prettyDay(to)}. Deliveries start again the day after.');
}

/// Change quantity: shows when the new quantity starts.
Future<void> quantityFlow(BuildContext context, PlansCubit cubit, Subscription s) async {
  final now = DateTime.now();
  final settings = cubit.state.settings;
  final qty = await showDialog<int>(
    context: context,
    builder: (_) => _QtyDialog(current: s.newQty ?? s.qty, note: appliesText(now, settings)),
  );
  if (qty == null || !context.mounted) return;
  final error = await cubit.changeQty(s, qty);
  if (!context.mounted) return;
  showMsg(context, error ?? 'Quantity changes to $qty from ${prettyDay(firstEditableId(now, settings))}.');
}

class _QtyDialog extends StatefulWidget {
  final int current;
  final String note;
  const _QtyDialog({required this.current, required this.note});

  @override
  State<_QtyDialog> createState() => _QtyDialogState();
}

class _QtyDialogState extends State<_QtyDialog> {
  late int _qty = widget.current;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change quantity'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QtyStepper(value: _qty, onChanged: (v) => setState(() => _qty = v)),
          const SizedBox(height: 12),
          Text(widget.note, textAlign: TextAlign.center),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _qty == widget.current
                ? const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Change the number to save.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 14)),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _qty == widget.current ? null : () => Navigator.pop(context, _qty),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

Future<void> cancelFlow(BuildContext context, PlansCubit cubit, Subscription s, String productName) async {
  final now = DateTime.now();
  final settings = cubit.state.settings;
  final locked = tomorrowLocked(now, settings);
  final lastDay = prettyDay(IstTime.dayId(IstTime.addDays(IstTime.parseDay(firstEditableId(now, settings)), -1)));
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Cancel $productName?'),
      content: Text(
        'This stops all future deliveries of this subscription. Your history and wallet balance stay as they are.'
        '${locked ? '\n\nTomorrow is already packed, so deliveries end on $lastDay.' : ''}',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Cancel subscription'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final error = await cubit.cancel(s);
  if (!context.mounted) return;
  showMsg(context, error ?? 'Subscription cancelled. Deliveries end on $lastDay.');
}

/// One-time add-on: pick a product and quantity.
void showAddOnSheet(BuildContext context, PlansCubit cubit) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddOnSheet(cubit: cubit),
  );
}

class _AddOnSheet extends StatefulWidget {
  final PlansCubit cubit;
  const _AddOnSheet({required this.cubit});

  @override
  State<_AddOnSheet> createState() => _AddOnSheetState();
}

class _AddOnSheetState extends State<_AddOnSheet> {
  Product? _product;
  int _qty = 1;
  bool _busy = false;

  Future<void> _save(Product p, String dayText) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final error = await widget.cubit.addOn(p, _qty);
    if (!mounted) return;
    if (error == null) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text('Added $_qty x ${p.title} for $dayText.')));
    } else {
      setState(() => _busy = false);
      showMsg(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.cubit.state;
    final products = state.activeProducts;
    final now = DateTime.now();
    final day = prettyDay(firstEditableId(now, state.settings));
    final selected = _product ?? (products.isEmpty ? null : products.first);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('One-time add-on', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('An extra item for a single delivery. ${appliesText(now, state.settings)}'),
          const SizedBox(height: 16),
          if (selected == null)
            const Text('No products are available right now.')
          else ...[
            DropdownButtonFormField<Product>(
              isExpanded: true,
              initialValue: selected,
              decoration: const InputDecoration(labelText: 'Product'),
              items: [for (final p in products) DropdownMenuItem(value: p, child: Text('${p.title}  (${rupees(p.price)})', overflow: TextOverflow.ellipsis))],
              onChanged: (p) => setState(() => _product = p),
            ),
            const SizedBox(height: 12),
            Center(child: QtyStepper(value: _qty, onChanged: (v) => setState(() => _qty = v))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : () => _save(selected, day),
              child: BusyLabel(busy: _busy, label: 'Add for $day', busyLabel: 'Adding...'),
            ),
          ],
        ],
      ),
    );
  }
}
