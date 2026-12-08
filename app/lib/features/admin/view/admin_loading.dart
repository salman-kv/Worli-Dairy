import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/theme.dart';

/// Grey rounded boxes that pulse softly while a page loads (instead of a spinner).
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _box(double height, {double? width}) => Container(
        height: height,
        width: width,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(16)),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        FadeTransition(
          opacity: Tween(begin: 0.45, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _box(28, width: 180),
            _box(16, width: 280),
            const SizedBox(height: 8),
            _box(110),
            _box(84),
            _box(84),
            _box(84),
          ]),
        ),
      ],
    );
  }
}

/// Fades a list item in, one after another. The delay is dropped from the 9th
/// item on, so scrolling a long list never feels slow.
class Staggered extends StatelessWidget {
  final int index;
  final Widget child;
  const Staggered({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) => FadeSlideIn(
        delay: Duration(milliseconds: index < 8 ? 50 * index : 0),
        offset: 14,
        child: child,
      );
}
