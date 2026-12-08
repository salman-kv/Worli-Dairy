import 'package:flutter/material.dart';

import '../../../models/product.dart';

/// One round icon with a short caption on the product page.
class ProductFeature {
  final IconData icon;
  final String label;
  const ProductFeature(this.icon, this.label);
}

const _fallbacks = [
  ProductFeature(Icons.eco_outlined, 'Farm Fresh'),
  ProductFeature(Icons.local_shipping_outlined, 'Morning Delivery'),
  ProductFeature(Icons.verified_user_outlined, 'Quality Checked'),
  ProductFeature(Icons.water_drop_outlined, 'Pure Dairy'),
];

/// Words found in a tag and the icon that goes with them.
const _tagIcons = {
  'origin': Icons.eco_outlined,
  'pasteuri': Icons.verified_user_outlined,
  'additive': Icons.block,
  'preservative': Icons.block,
  'culture': Icons.science_outlined,
  'batch': Icons.inventory_2_outlined,
  'bilona': Icons.local_fire_department_outlined,
  'churn': Icons.sync,
  'fresh': Icons.spa_outlined,
  'unsalted': Icons.grain,
};

ProductFeature _fromTag(String tag) {
  final lower = tag.toLowerCase();
  for (final e in _tagIcons.entries) {
    if (lower.contains(e.key)) return ProductFeature(e.value, tag);
  }
  return ProductFeature(Icons.check_circle_outline, tag);
}

/// Four features: the product's own tags first, then general ones to fill up.
List<ProductFeature> featuresFor(Product p) {
  final features = [for (final t in p.tags.take(4)) _fromTag(t)];
  for (final f in _fallbacks) {
    if (features.length == 4) break;
    if (!features.any((x) => x.label == f.label)) features.add(f);
  }
  return features;
}
