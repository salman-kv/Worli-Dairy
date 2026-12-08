import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import 'common.dart';
import 'plan_actions.dart';

/// "One-time add-ons": a white card with the extras already booked (each can
/// be removed while still editable) and an Add button.
class PlansAddOns extends StatelessWidget {
  final PlansState state;
  final PlansCubit cubit;
  const PlansAddOns({super.key, required this.state, required this.cubit});

  Future<void> _remove(BuildContext context, AddOn a) async {
    final error = await cubit.removeAddOn(a);
    if (context.mounted) showMsg(context, error ?? 'Add-on removed.');
  }

  @override
  Widget build(BuildContext context) {
    final addOns = state.upcomingAddOns;
    return SectionCard(
      title: 'One-time add-ons',
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (addOns.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text('Need something extra, like one more curd? Add it for a single delivery.',
                    style: TextStyle(fontSize: 16, height: 1.4, color: AppColors.muted)),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TileGroup(children: [for (final a in addOns) _row(context, a)]),
              ),
            OutlinedButton.icon(onPressed: () => showAddOnSheet(context, cubit), icon: const Icon(Icons.add), label: const Text('Add an item')),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AddOn a) {
    final product = state.productById(a.productId);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${a.qty} x ${product?.title ?? 'Item'}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.ink)),
                Text('Only for ${prettyDay(a.day)}', style: const TextStyle(fontSize: 15, color: AppColors.muted)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _remove(context, a),
            style: TextButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size(64, 48)),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
