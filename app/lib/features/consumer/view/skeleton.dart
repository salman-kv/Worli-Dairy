import 'package:flutter/material.dart';

import '../../../core/shimmer.dart';
import 'wallet_balance_card.dart';

/// Loading placeholders for the consumer tabs. Each one copies the layout of
/// the real screen (same card shapes, same spacing) so nothing jumps when the
/// data arrives.

/// The scroll area every tab skeleton sits in. It does not scroll.
class _SkeletonPage extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  const _SkeletonPage({required this.children, this.padding = const EdgeInsets.fromLTRB(18, 8, 18, 28)});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          children: [
            for (final child in children) Padding(padding: const EdgeInsets.only(bottom: 16), child: child),
          ],
        ),
      );
}

/// The navy wallet card: a label, the big balance and a pill.
class _NavyCardSkeleton extends StatelessWidget {
  final double height;
  const _NavyCardSkeleton({this.height = 130});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(gradient: walletGradient, borderRadius: BorderRadius.circular(24)),
        child: const Shimmer(
          dark: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ShimmerLine(width: 120, height: 12),
              SizedBox(height: 12),
              ShimmerBox(width: 170, height: 36),
              SizedBox(height: 12),
              ShimmerLine(width: 200, height: 12),
            ],
          ),
        ),
      );
}

/// A card with a title line and a few text rows (today, tomorrow, streak).
class _TextCardSkeleton extends StatelessWidget {
  final int rows;
  const _TextCardSkeleton({this.rows = 2});

  @override
  Widget build(BuildContext context) => ShimmerCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerLine(width: 150, height: 18),
            const SizedBox(height: 16),
            for (var i = 0; i < rows; i++) ...[
              Row(children: [
                const ShimmerCircle(size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [ShimmerLine(width: 160.0 + 20 * i), const SizedBox(height: 8), const ShimmerLine(width: 100)],
                  ),
                ),
              ]),
              if (i < rows - 1) const SizedBox(height: 14),
            ],
          ],
        ),
      );
}

class _HeaderCardSkeleton extends StatelessWidget {
  const _HeaderCardSkeleton();

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        padding: EdgeInsets.fromLTRB(18, 14, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [ShimmerBox(width: 100, height: 38), Spacer(), ShimmerCircle(size: 40)]),
            SizedBox(height: 14),
            ShimmerBox(width: 230, height: 24),
          ],
        ),
      );
}

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const _SkeletonPage(children: [
        _HeaderCardSkeleton(),
        _NavyCardSkeleton(),
        _TextCardSkeleton(rows: 1),
        _TextCardSkeleton(rows: 2),
      ]);
}

class WalletSkeleton extends StatelessWidget {
  const WalletSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const _SkeletonPage(children: [
        _NavyCardSkeleton(height: 196),
        ShimmerCard(
          padding: EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Row(children: [
            ShimmerCircle(size: 28),
            SizedBox(width: 18),
            Expanded(child: ShimmerBox(height: 20)),
            SizedBox(width: 40),
            ShimmerLine(width: 60, height: 14),
          ]),
        ),
        ShimmerCard(
          padding: EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShimmerBox(width: 150, height: 24),
            SizedBox(height: 14),
            ShimmerLine(height: 12),
            SizedBox(height: 8),
            ShimmerLine(width: 220, height: 12),
            SizedBox(height: 20),
            Row(children: [
              Expanded(child: ShimmerBox(height: 64, radius: 14)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 64, radius: 14)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 64, radius: 14)),
            ]),
            SizedBox(height: 20),
            ShimmerBox(height: 56, radius: 14),
          ]),
        ),
      ]);
}

/// Orders tab: the month card (title, weekday row, day circles) and the day card.
class OrdersSkeleton extends StatelessWidget {
  const OrdersSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const _SkeletonPage(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [_MonthSkeleton(), _TextCardSkeleton(rows: 2)],
      );
}

class _MonthSkeleton extends StatelessWidget {
  const _MonthSkeleton();

  Widget _weekRow(double size) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [for (var i = 0; i < 7; i++) ShimmerCircle(size: size)],
      );

  @override
  Widget build(BuildContext context) => ShimmerCard(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
        child: Column(
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [ShimmerCircle(size: 28), ShimmerBox(width: 140, height: 22), ShimmerCircle(size: 28)],
            ),
            const SizedBox(height: 20),
            _weekRow(14),
            for (var i = 0; i < 5; i++) ...[const SizedBox(height: 14), _weekRow(36)],
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [ShimmerLine(width: 70), ShimmerLine(width: 70), ShimmerLine(width: 70)],
            ),
          ],
        ),
      );
}

/// My plans: Current / Past pills, the notice and two subscription cards.
class PlansSkeleton extends StatelessWidget {
  const PlansSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const _SkeletonPage(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Shimmer(
            child: Row(children: [
              Expanded(child: ShimmerBox(height: 48, radius: 14)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 48, radius: 14)),
            ]),
          ),
          Shimmer(child: ShimmerBox(height: 64, radius: 16)),
          _PlanCardSkeleton(),
          _PlanCardSkeleton(),
        ],
      );
}

class _PlanCardSkeleton extends StatelessWidget {
  const _PlanCardSkeleton();

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ShimmerBox(width: 76, height: 76, radius: 14),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [ShimmerBox(width: 170, height: 20), SizedBox(height: 10), ShimmerLine(width: 120), SizedBox(height: 8), ShimmerLine(width: 90)],
                ),
              ),
            ]),
            SizedBox(height: 18),
            ShimmerLine(height: 12),
            SizedBox(height: 18),
            Row(children: [
              Expanded(child: ShimmerBox(height: 48, radius: 14)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 48, radius: 14)),
            ]),
          ],
        ),
      );
}

/// Shop: the 2-column product grid, with the same tile size as the real one.
class ShopSkeleton extends StatelessWidget {
  const ShopSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: LayoutBuilder(
          builder: (context, box) {
            final tileWidth = (box.maxWidth - 32 - 12) / 2;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: 4,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: tileWidth + 205,
              ),
              itemBuilder: (_, _) => const _ProductTileSkeleton(),
            );
          },
        ),
      );
}

class _ProductTileSkeleton extends StatelessWidget {
  const _ProductTileSkeleton();

  @override
  Widget build(BuildContext context) => const Card(
        clipBehavior: Clip.antiAlias,
        child: Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(aspectRatio: 1, child: ShimmerBox(radius: 0)),
              Padding(
                padding: EdgeInsets.fromLTRB(12, 14, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLine(height: 16),
                    SizedBox(height: 8),
                    ShimmerLine(width: 70),
                    SizedBox(height: 18),
                    Row(children: [ShimmerBox(width: 64, height: 20), Spacer(), ShimmerCircle(size: 48)]),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
