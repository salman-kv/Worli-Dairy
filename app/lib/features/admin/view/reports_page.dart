import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../repositories/admin_repository.dart';
import '../cubit/reports_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';

/// Last 7 days: daily revenue and not-delivered rate, as plain bars.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ReportsCubit(c.read<AdminRepository>()),
    child: BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, s) => LoadSwitcher(
        loading: s.loading,
        skeleton: const LoadingView(layout: AdminLayout.report),
        builder: (context) {
          if (s.error != null) return ErrorView(s.error!);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionHeader(
                title: 'Reports',
                subtitle:
                    'Last 7 days, based on the stops riders have marked. Revenue is the amount billed minus offer discounts.',
              ),
              Staggered(
                index: 0,
                child: InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Revenue, last 7 days', style: TextStyle(color: AppColors.muted)),
                      CountUp(
                        value: s.totalRevenue,
                        format: rupees,
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.ink),
                      ),
                      const SizedBox(height: 16),
                      for (final d in s.days)
                        _BarRow(
                          label: prettyDay(d.day),
                          fraction: s.maxRevenue == 0 ? 0 : d.revenue / s.maxRevenue,
                          value: rupees(d.revenue),
                          color: AppColors.navy,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Staggered(
                index: 1,
                child: InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Not-delivered rate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const Text(
                        'Share of marked stops that were not delivered. Lower is better.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      for (final d in s.days)
                        _BarRow(
                          label: prettyDay(d.day),
                          fraction: d.notDeliveredRate / 100,
                          value: d.marked == 0
                              ? 'no stops'
                              : '${d.notDeliveredRate.toStringAsFixed(0)}%  (${d.notDelivered}/${d.marked})',
                          color: AppColors.periwinkle,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// One labelled bar made from two Containers.
class _BarRow extends StatelessWidget {
  final String label;
  final double fraction; // 0 to 1
  final String value;
  final Color color;
  const _BarRow({required this.label, required this.fraction, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          ),
          Expanded(
            child: AnimatedBar(value: fraction, color: color, background: AppColors.tile, height: 18),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
