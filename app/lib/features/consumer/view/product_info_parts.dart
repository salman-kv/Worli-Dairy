import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/product.dart';
import 'product_features.dart';

/// Small rounded tag, e.g. "Non Pasteurised".
class TagPill extends StatelessWidget {
  final String label;
  const TagPill(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.navy)),
    );
  }
}

/// Four round icons with captions.
class FeatureRow extends StatelessWidget {
  final List<ProductFeature> features;
  const FeatureRow({super.key, required this.features});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in features)
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(color: AppColors.navyLight, shape: BoxShape.circle),
                  child: Icon(f.icon, color: AppColors.navy, size: 26),
                ),
                const SizedBox(height: 8),
                Text(
                  f.label,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, height: 1.25, color: AppColors.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A white card that opens and closes smoothly, like "Nutrition per 100 ml".
class InfoTile extends StatelessWidget {
  final String title;
  final Widget child;
  const InfoTile({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: AppColors.navy,
          collapsedIconColor: AppColors.muted,
          title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink)),
          children: [child],
        ),
      ),
    );
  }
}

/// Nutrition lines as a name on the left and the amount on the right.
class NutritionTable extends StatelessWidget {
  final Product product;
  const NutritionTable({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (name, value) in product.nutritionRows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
            child: Row(
              children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize: 16, color: AppColors.ink))),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
              ],
            ),
          ),
      ],
    );
  }
}
