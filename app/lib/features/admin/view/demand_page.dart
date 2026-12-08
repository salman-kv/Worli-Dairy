import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import '../cubit/demand_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';

/// Tomorrow's procurement and packing sheet.
class DemandPage extends StatelessWidget {
  const DemandPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => DemandCubit(routes: c.read<RouteRepository>(), catalog: c.read<CatalogRepository>()),
        child: BlocBuilder<DemandCubit, DemandState>(
          builder: (context, s) => LoadSwitcher(
            loading: s.loading,
            skeleton: const LoadingView(layout: AdminLayout.report),
            builder: (context) {
              if (s.error != null) return ErrorView(s.error!);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SectionHeader(
                    title: 'Demand for ${prettyDay(s.day)}',
                    subtitle: 'What to buy and pack for tomorrow. Customer skips are already taken out.',
                    action: s.totals.isEmpty
                        ? null
                        : OutlinedButton.icon(
                            style: compactOutlined,
                            onPressed: () => _showCsv(context, s.toCsv()),
                            icon: const Icon(Icons.download),
                            label: const Text('Export CSV'),
                          ),
                  ),
                  Staggered(index: 0, child: _StatusBanner(s)),
                  const SizedBox(height: 16),
                  if (s.totals.isEmpty)
                    const EmptyState(
                      icon: Icons.inventory_2_outlined,
                      text: 'Nothing is ordered for tomorrow yet.',
                      hint: 'Totals appear as soon as customers have orders.',
                    )
                  else ...[
                    Staggered(index: 1, child: _TotalsCard(s)),
                    const SizedBox(height: 24),
                    const SubHeading('Packing by rider'),
                    for (var i = 0; i < s.packs.length; i++)
                      Staggered(
                        index: i + 2,
                        child: Padding(padding: const EdgeInsets.only(bottom: 12), child: _PackCard(s.packs[i])),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      );

  void _showCsv(BuildContext context, String csv) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Demand sheet (CSV)'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 13))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
          FilledButton.icon(
            style: compactFilled,
            icon: const Icon(Icons.copy),
            label: const Text('Copy to clipboard'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('CSV copied to clipboard')));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final DemandState s;
  const _StatusBanner(this.s);

  @override
  Widget build(BuildContext context) {
    final locked = s.locked;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: locked ? AppColors.navyLight : AppColors.goldLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: locked ? AppColors.navy.withValues(alpha: 0.15) : AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(locked ? Icons.lock : Icons.lock_open, color: locked ? AppColors.navy : warnInk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locked ? 'LOCKED' : 'Open until ${s.cutoffLabel}, may still change',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: locked ? AppColors.navy : warnInk),
                ),
                Text(
                  locked
                      ? 'Orders for tomorrow are closed. Safe to buy and pack.'
                      : 'Customers can still skip or add items. Check again after the cutoff before buying.',
                  style: const TextStyle(color: AppColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final DemandState s;
  const _TotalsCard(this.s);

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total to procure (${s.stopCount} stops)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          TileGroup(
            children: [
              for (final e in s.totals.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.key, style: const TextStyle(fontSize: 16))),
                      CountUp(
                        value: e.value,
                        format: (v) => '$v',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.navy),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  final RiderPack pack;
  const _PackCard(this.pack);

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
              Expanded(child: Text(pack.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              Text('${pack.stops} stops', style: const TextStyle(color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 10),
          for (final e in pack.totals.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(e.key)),
                Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
      ),
    );
  }
}
