import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/product.dart';
import 'theme.dart';

/// Small brand pieces shared by every role: the farm picture behind each
/// screen, the logo, product photos, pill buttons and grouped list rows.

/// The soft watercolour farm picture shown behind all screens.
/// [scrim] washes it with white (0 = picture as is, 1 = plain white), which
/// the admin panel uses so its tables stay easy to read.
class AppBackground extends StatelessWidget {
  final Widget child;
  final double scrim;
  const AppBackground({super.key, required this.child, this.scrim = 0});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 700;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFFEFF3F9)),
        Image.asset(
          'assets/images/farm_bg.jpg',
          fit: BoxFit.cover,
          // On a wide web window show the meadow, on a phone the whole picture.
          alignment: wide ? const Alignment(0, 0.8) : Alignment.bottomCenter,
          filterQuality: FilterQuality.medium,
        ),
        if (scrim > 0) ColoredBox(color: Colors.white.withValues(alpha: scrim)),
        child,
      ],
    );
  }
}

/// The Worli Dairy ribbon logo.
class BrandLogo extends StatelessWidget {
  final double height;
  const BrandLogo({super.key, this.height = 56});

  @override
  Widget build(BuildContext context) => Image.asset('assets/images/logo.png', height: height, fit: BoxFit.contain);
}

/// The photo for a product, chosen from its name and size. Products without a
/// photo get a soft tile with an icon instead.
String? productImageAsset(Product p) {
  final name = p.name.toLowerCase();
  if (name.contains('kit') || name.contains('bundle')) return 'assets/images/p_trial_kit.jpg';
  if (p.category == 'ghee' || name.contains('ghee')) return 'assets/images/p_ghee.jpg';
  if (p.category == 'paneer' || name.contains('paneer')) return 'assets/images/p_paneer.jpg';
  if (p.category == 'milk' && !name.contains('lassi')) {
    return p.unit.contains('500') ? 'assets/images/p_milk_pasteurised.jpg' : 'assets/images/p_milk_raw.jpg';
  }
  return null;
}

class ProductPhoto extends StatelessWidget {
  final Product product;
  final double? height;
  final double radius;
  const ProductPhoto({super.key, required this.product, this.height, this.radius = 0});

  static IconData iconFor(String category) => switch (category) {
        'milk' => Icons.water_drop_outlined,
        'curd' => Icons.rice_bowl_outlined,
        'paneer' => Icons.grid_view_rounded,
        'ghee' => Icons.opacity,
        'butter' => Icons.bakery_dining_outlined,
        _ => Icons.shopping_basket_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final asset = productImageAsset(product);
    final Widget image = asset != null
        ? Image.asset(asset, height: height, width: double.infinity, fit: BoxFit.cover)
        : Container(
            height: height,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFFF6EBD3), Color(0xFFE9D9B4)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Center(child: Icon(iconFor(product.category), size: 52, color: AppColors.rust.withValues(alpha: 0.7))),
          );
    return radius == 0 ? image : ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// A rounded pill: navy when selected, white with a thin border when not.
class ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? subtitle;
  const ChoicePill({super.key, required this.label, required this.selected, required this.onTap, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navy : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.navy : AppColors.line, width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: selected ? Colors.white70 : AppColors.muted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A screen title bar that frosts the picture behind it, like the app's
/// reference design. Use as `appBar: titleBar('Orders')`.
PreferredSizeWidget titleBar(String title, {List<Widget>? actions, bool back = false}) {
  return AppBar(
    title: Text(title),
    actions: actions,
    automaticallyImplyLeading: back,
    flexibleSpace: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(color: Colors.white.withValues(alpha: 0.55)),
      ),
    ),
  );
}

/// A white card with a bold title, holding a [TileGroup] or any content.
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  const SectionCard({super.key, this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Warm grey rounded group of rows, separated by thin lines.
class TileGroup extends StatelessWidget {
  final List<Widget> children;
  const TileGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(const Divider(height: 1, thickness: 1, color: Color(0xFFDEDAD6)));
      rows.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

/// One row inside a [TileGroup]: icon, title, optional subtitle, chevron.
class NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback? onTap;
  const NavTile({super.key, required this.icon, required this.title, this.subtitle, this.trailingText, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 26, color: AppColors.ink),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.ink)),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                ],
              ),
            ),
            if (trailingText != null) Text(trailingText!, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
            if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// The resting cow with a title, a line of text and an optional button,
/// used for every empty state.
class CowEmpty extends StatelessWidget {
  final String title;
  final String text;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  const CowEmpty({super.key, required this.title, required this.text, this.buttonLabel, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/cow_rest.png', height: 120),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: AppColors.muted, height: 1.4)),
          if (buttonLabel != null) ...[
            const SizedBox(height: 22),
            FilledButton(onPressed: onPressed, style: FilledButton.styleFrom(minimumSize: const Size(180, 56)), child: Text(buttonLabel!)),
          ],
        ],
      ),
    );
  }
}
