import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';

/// The big rounded product picture. With several images it swipes and shows
/// animated dots; with one it eases in with a gentle zoom.
class ProductGallery extends StatefulWidget {
  final Product product;
  const ProductGallery({super.key, required this.product});

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _image(String path) {
    final fallback = ProductPhoto(product: widget.product);
    if (path.startsWith('http')) {
      return Image.network(path, fit: BoxFit.cover, errorBuilder: (context, error, stack) => fallback);
    }
    return Image.asset(path, fit: BoxFit.cover, errorBuilder: (context, error, stack) => fallback);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.product.images;
    final many = images.length > 1;
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x26111B50), blurRadius: 24, offset: Offset(0, 10))],
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 1.05,
            child: many
                ? PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [for (final path in images) _image(path)],
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1.12, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                    child: images.length == 1 ? _image(images.first) : ProductPhoto(product: widget.product),
                  ),
          ),
        ),
        if (many) ...[
          const SizedBox(height: 12),
          _Dots(count: images.length, current: _page),
        ],
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  final int count;
  final int current;
  const _Dots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? AppColors.navy : Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.navy.withValues(alpha: 0.25)),
            ),
          ),
      ],
    );
  }
}
