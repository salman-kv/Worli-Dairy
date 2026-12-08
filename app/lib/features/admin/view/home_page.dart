import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import 'admin_loading.dart';
import '../../../core/theme.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import '../cubit/home_cubit.dart';
import 'admin_widgets.dart';

/// Dashboard. The one number at the top is "delivered today": a stop that is
/// delivered means the milk arrived (happy customer), it was billed (revenue)
/// and nothing was wasted. One figure that tells how the day is going.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => HomeCubit(
          routes: c.read<RouteRepository>(),
          catalog: c.read<CatalogRepository>(),
          admin: c.read<AdminRepository>(),
        ),
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionHeader(title: 'Home', subtitle: 'Live view of today. Updates as riders work.'),
                Staggered(index: 0, child: _HeroMetric(s)),
                const SizedBox(height: 16),
                Staggered(index: 1, child: _SmallStats(s)),
                const SizedBox(height: 24),
                const SubHeading("Today's delivery status"),
                if (s.routes.isEmpty)
                  const EmptyState(
                    icon: Icons.two_wheeler,
                    text: 'No riders yet.',
                    hint: 'Add one in the Riders section.',
                  )
                else
                  for (var i = 0; i < s.routes.length; i++)
                    Staggered(
                      index: i + 2,
                      child: Padding(padding: const EdgeInsets.only(bottom: 12), child: _RouteCard(s.routes[i])),
                    ),
              ],
            );
          },
        ),
      );
}

/// The single most important number.
class _HeroMetric extends StatelessWidget {
  final HomeState s;
  const _HeroMetric(this.s);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1B2A6B), Color(0xFF0F1646)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DELIVERED TODAY', style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1.6, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              CountUp(
                value: s.delivered,
                format: (v) => '$v',
                style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w700, height: 1.15),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: CountUp(
                  value: s.percent,
                  format: (v) => 'of ${s.total} stops  ($v%)',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedBar(
            value: s.total == 0 ? 0 : s.delivered / s.total,
            color: AppColors.gold,
            background: Colors.white24,
            height: 12,
          ),
          const SizedBox(height: 12),
          Text(
            s.total == 0 ? 'No stops planned for today.' : 'Every delivered stop means milk reached the door, was billed, and was not wasted.',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _SmallStats extends StatelessWidget {
  final HomeState s;
  const _SmallStats(this.s);

  @override
  Widget build(BuildContext context) {
    final low = s.lowBalanceCustomers;
    final cards = [
      _StatCard(
        icon: Icons.shopping_basket_outlined,
        label: "Tomorrow's orders",
        value: s.tomorrowTotal,
        format: rupees,
        note: '${s.tomorrowStops} stops',
      ),
      _StatCard(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Low or negative wallets',
        value: low,
        format: (v) => '$v',
        note: low == 0 ? 'All customers are topped up' : 'Customers to remind to recharge',
        alert: low > 0,
      ),
    ];
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 560) {
        return Column(children: [cards[0], const SizedBox(height: 12), cards[1]]);
      }
      return Row(children: [Expanded(child: cards[0]), const SizedBox(width: 12), Expanded(child: cards[1])]);
    });
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String Function(int) format;
  final String note;
  final bool alert;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.format,
    required this.note,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: InfoCard(
        child: Row(
          children: [
            IconBadge(icon, color: alert ? AppColors.red : AppColors.navy, background: alert ? AppColors.redLight : AppColors.navyLight),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.muted)),
                  CountUp(
                    value: value,
                    format: format,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, color: alert ? AppColors.red : AppColors.ink),
                  ),
                  Text(note, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One rider's route today: delivered / pending / not delivered.
class _RouteCard extends StatelessWidget {
  final RouteStatus r;
  const _RouteCard(this.r);

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(Icons.two_wheeler),
              const SizedBox(width: 12),
              Expanded(child: Text(r.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              Text('${r.total} stops', style: const TextStyle(color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill.good('${r.delivered} delivered'),
              Pill.warn('${r.pending} pending'),
              Pill.bad('${r.notDelivered} not delivered'),
            ],
          ),
          if (r.total > 0) ...[
            const SizedBox(height: 12),
            _SplitBar(r),
          ],
        ],
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  final RouteStatus r;
  const _SplitBar(this.r);

  @override
  Widget build(BuildContext context) {
    return AnimatedBar(
      value: r.total == 0 ? 0 : r.delivered / r.total,
      color: AppColors.success,
      background: AppColors.tile,
    );
  }
}
