import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../cubit/plans_cubit.dart';
import 'create_subscription_page.dart';
import 'entrance.dart';
import 'shop_product_sheet.dart';

/// The catalogue as a 2-column grid of white cards. Tap a card for the
/// choices (subscribe or add once); the round + starts a subscription.
class ProductGrid extends StatelessWidget {
  final PlansState state;
  const ProductGrid({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final products = state.activeProducts;
    if (products.isEmpty) {
      return const Card(
        child: CowEmpty(title: 'No products right now', text: 'Please check again soon.'),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        // Square photo plus a fixed amount for the strip, name, unit and price.
        final tileWidth = (box.maxWidth - 12) / 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: tileWidth + 205,
          ),
          itemBuilder: (_, i) => enter(i, PressScale(child: _ProductTile(product: products[i]))),
        );
      },
    );
  }
}

/// One product card: photo, "Subscription available" strip, name, unit, price and a round +.
class _ProductTile extends StatelessWidget {
  final Product product;
  const _ProductTile({required this.product});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlansCubit>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showProductSheet(context, product: product, cubit: cubit),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(aspectRatio: 1, child: ProductPhoto(product: product)),
            Container(
              width: double.infinity,
              color: AppColors.tile,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: const Row(
                children: [
                  Icon(Icons.repeat, size: 18, color: AppColors.muted),
                  SizedBox(width: 8),
                  Expanded(child: Text('Subscribe daily', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: AppColors.muted))),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500, height: 1.25, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(product.unit, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(child: Text(rupees(product.price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.rust))),
                        _PlusButton(onTap: () => CreateSubscriptionPage.open(context, product: product)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round navy + button.
class _PlusButton extends StatelessWidget {
  final VoidCallback onTap;
  const _PlusButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.navy,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(width: 48, height: 48, child: Icon(Icons.add, color: Colors.white, size: 26)),
      ),
    );
  }
}
