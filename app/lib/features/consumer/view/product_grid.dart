import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'create_subscription_page.dart';

/// "Explore products": the catalogue as a 2-column grid. Each product can be
/// subscribed to, or added once for tomorrow.
class ProductGrid extends StatelessWidget {
  final PlansState state;
  const ProductGrid({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final products = state.activeProducts;
    if (products.isEmpty) {
      return const EmptyHint(icon: Icons.storefront_outlined, text: 'No products are available right now. Please check again soon.');
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 244,
      ),
      itemBuilder: (_, i) => _ProductTile(product: products[i], state: state),
    );
  }
}

/// One product: icon, name, unit, price and two small actions.
class _ProductTile extends StatelessWidget {
  final Product product;
  final PlansState state;
  const _ProductTile({required this.product, required this.state});

  static IconData _icon(String category) => switch (category) {
        'milk' => Icons.water_drop,
        'curd' => Icons.rice_bowl,
        'paneer' => Icons.grid_view_rounded,
        'ghee' => Icons.opacity,
        'butter' => Icons.bakery_dining,
        _ => Icons.shopping_basket,
      };

  /// One-time add-on for the first day still editable, with the cutoff message.
  Future<void> _addForTomorrow(BuildContext context) async {
    final now = DateTime.now();
    final error = await context.read<PlansCubit>().addOn(product, 1);
    if (!context.mounted) return;
    final day = prettyDay(firstEditableId(now, state.settings));
    showMsg(context, error ?? 'Added 1 x ${product.title} for $day. ${cutoffMessage(now, state.settings)}');
  }

  @override
  Widget build(BuildContext context) {
    final locked = tomorrowLocked(state.now, state.settings);
    final addLabel = locked ? 'Add for day after' : 'Add for tomorrow';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(radius: 22, backgroundColor: AppColors.greenLight, child: Icon(_icon(product.category), color: AppColors.green)),
            const SizedBox(height: 10),
            Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(product.unit, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(rupees(product.price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
            const Spacer(),
            FilledButton.tonal(
              onPressed: () => CreateSubscriptionPage.open(context, product: product),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40), padding: EdgeInsets.zero),
              child: const Text('Subscribe'),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => _addForTomorrow(context),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(40), padding: EdgeInsets.zero),
              child: Text(addLabel, style: const TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
