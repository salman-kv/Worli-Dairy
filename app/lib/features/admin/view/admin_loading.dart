import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/shimmer.dart';

/// Which page a [AdminSkeleton] imitates.
enum AdminLayout { list, home, rows, report }

/// Shimmering shapes that hint at the page layout while it loads.
class AdminSkeleton extends StatelessWidget {
  final AdminLayout layout;
  const AdminSkeleton({super.key, this.layout = AdminLayout.list});

  @override
  Widget build(BuildContext context) {
    final inset = layout == AdminLayout.rows ? 0.0 : 16.0;
    final List<Widget> children = switch (layout) {
      AdminLayout.list => [const _TitleSkeleton(), for (var i = 0; i < 4; i++) const _ListCardSkeleton()],
      AdminLayout.home => const [_TitleSkeleton(), _HeroSkeleton(), _StatsSkeleton(), _RouteCardSkeleton(), _RouteCardSkeleton()],
      AdminLayout.rows => [for (var i = 0; i < 6; i++) const _TableRowSkeleton()],
      AdminLayout.report => const [_TitleSkeleton(), _BarsCardSkeleton(), _BarsCardSkeleton()],
    };
    return Semantics(
      label: 'Loading',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(inset, inset, inset, 16),
        children: [for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 12), child: c)],
      ),
    );
  }
}

class _TitleSkeleton extends StatelessWidget {
  const _TitleSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 4, bottom: 8),
        child: Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [ShimmerBox(width: 180, height: 26), SizedBox(height: 10), ShimmerLine(width: 280)],
          ),
        ),
      );
}

class _ListCardSkeleton extends StatelessWidget {
  const _ListCardSkeleton();

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        child: Row(children: [
          ShimmerCircle(),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [ShimmerBox(width: 160, height: 18), SizedBox(height: 10), ShimmerLine(width: 240)],
            ),
          ),
          SizedBox(width: 12),
          ShimmerBox(width: 56, height: 24, radius: 12),
        ]),
      );
}

/// A customer-list style row: avatar, two lines and a balance on the right.
class _TableRowSkeleton extends StatelessWidget {
  const _TableRowSkeleton();

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        padding: EdgeInsets.all(16),
        child: Row(children: [
          ShimmerCircle(size: 44),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [ShimmerBox(width: 130, height: 17), SizedBox(height: 8), ShimmerLine(width: 210), SizedBox(height: 8), ShimmerLine(width: 90)],
            ),
          ),
          SizedBox(width: 12),
          ShimmerBox(width: 64, height: 22),
        ]),
      );
}

/// The navy "delivered today" card on the admin Home.
class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1B2A6B), Color(0xFF0F1646)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Shimmer(
          dark: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerLine(width: 130, height: 12),
              SizedBox(height: 14),
              ShimmerBox(width: 200, height: 46),
              SizedBox(height: 18),
              ShimmerBox(height: 12, radius: 6),
              SizedBox(height: 14),
              ShimmerLine(width: 260),
            ],
          ),
        ),
      );
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    const card = ShimmerCard(
      child: Row(children: [
        ShimmerCircle(),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [ShimmerLine(width: 130), SizedBox(height: 10), ShimmerBox(width: 90, height: 28), SizedBox(height: 10), ShimmerLine(width: 160, height: 10)],
          ),
        ),
      ]),
    );
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 560) return const Column(children: [card, SizedBox(height: 12), card]);
      return const Row(children: [Expanded(child: card), SizedBox(width: 12), Expanded(child: card)]);
    });
  }
}

class _RouteCardSkeleton extends StatelessWidget {
  const _RouteCardSkeleton();

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [ShimmerCircle(), SizedBox(width: 12), ShimmerBox(width: 140, height: 18), Spacer(), ShimmerLine(width: 60)]),
            SizedBox(height: 14),
            Row(children: [ShimmerBox(width: 90, height: 26, radius: 13), SizedBox(width: 8), ShimmerBox(width: 80, height: 26, radius: 13), SizedBox(width: 8), ShimmerBox(width: 110, height: 26, radius: 13)]),
            SizedBox(height: 14),
            ShimmerBox(height: 10, radius: 5),
          ],
        ),
      );
}

/// A card with a heading and a few horizontal bar rows (demand and reports).
class _BarsCardSkeleton extends StatelessWidget {
  const _BarsCardSkeleton();

  @override
  Widget build(BuildContext context) => ShimmerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerLine(width: 150, height: 14),
            const SizedBox(height: 10),
            const ShimmerBox(width: 120, height: 30),
            const SizedBox(height: 18),
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  const ShimmerLine(width: 56),
                  const SizedBox(width: 12),
                  const Expanded(child: ShimmerBox(height: 12, radius: 6)),
                  const SizedBox(width: 12),
                  ShimmerLine(width: 40.0 + 6 * (i % 3)),
                ]),
              ),
          ],
        ),
      );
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
