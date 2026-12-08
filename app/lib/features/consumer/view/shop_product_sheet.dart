import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'create_subscription_page.dart';

/// Opens the choices for one product: start a subscription, or add it once
/// for the first day that can still change (with the cutoff wording).
/// The cubit is passed in because sheets sit outside the shell's widget tree.
void showProductSheet(BuildContext context, {required Product product, required PlansCubit cubit}) {
  // The page that opens the subscription form needs the cubit in its own context.
  final pageContext = context;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _ProductSheet(
      product: product,
      cubit: cubit,
      onSubscribe: () {
        Navigator.pop(sheetContext);
        CreateSubscriptionPage.open(pageContext, product: product);
      },
    ),
  );
}

/// Photo, name and price with "Subscribe" and "Add for tomorrow" buttons.
class _ProductSheet extends StatefulWidget {
  final Product product;
  final PlansCubit cubit;
  final VoidCallback onSubscribe;
  const _ProductSheet({required this.product, required this.cubit, required this.onSubscribe});

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  bool _busy = false;

  /// One-time add-on for the first day still editable, with the cutoff message.
  Future<void> _addOnce() async {
    final state = widget.cubit.state;
    final now = DateTime.now();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final error = await widget.cubit.addOn(widget.product, 1);
    if (!mounted) return;
    final day = prettyDay(firstEditableId(now, state.settings));
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Added 1 x ${widget.product.title} for $day. ${cutoffMessage(now, state.settings)}')));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final state = widget.cubit.state;
    final locked = tomorrowLocked(DateTime.now(), state.settings);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 96, height: 96, child: ProductPhoto(product: p, height: 96, radius: 16)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: AppColors.ink)),
                      Text(p.unit, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(rupees(p.price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.rust)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: widget.onSubscribe, child: const Text('Subscribe')),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _busy ? null : _addOnce, child: Text(locked ? 'Add once for day after tomorrow' : 'Add once for tomorrow')),
            const SizedBox(height: 10),
            Text(cutoffMessage(DateTime.now(), state.settings), style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
