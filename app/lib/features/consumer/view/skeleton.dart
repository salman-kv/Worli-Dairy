import 'package:flutter/material.dart';

import 'common.dart';

/// Shows grey pulsing boxes while a tab loads, or the error text if it failed.
class SkeletonOrError extends StatelessWidget {
  final bool loading;
  final String? error;
  const SkeletonOrError({super.key, required this.loading, this.error});

  @override
  Widget build(BuildContext context) =>
      loading ? const TabSkeleton() : LoadingOrError(loading: false, error: error);
}

/// A simple loading placeholder: a few rounded boxes with a gentle pulse.
class TabSkeleton extends StatefulWidget {
  final List<double> heights;
  const TabSkeleton({super.key, this.heights = const [150, 110, 190, 90]});

  @override
  State<TabSkeleton> createState() => _TabSkeletonState();
}

class _TabSkeletonState extends State<TabSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          for (final h in widget.heights)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.45, end: 0.9).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                child: Container(
                  height: h,
                  decoration: BoxDecoration(color: const Color(0xFFE6E4EA), borderRadius: BorderRadius.circular(22)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
