import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../cubit/offers_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'offer_form.dart';

/// Offers: list with usage, create, edit and switch off.
class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => OffersCubit(catalog: c.read<CatalogRepository>(), admin: c.read<AdminRepository>()),
        child: BlocBuilder<OffersCubit, OffersState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            final today = IstTime.todayId(DateTime.now());
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionHeader(
                  title: 'Offers',
                  subtitle: 'Offers bring new customers in. Usage is counted per customer.',
                  action: FilledButton.icon(
                    style: compactFilled,
                    onPressed: () => _edit(context, null),
                    icon: const Icon(Icons.add),
                    label: const Text('New offer'),
                  ),
                ),
                if (s.offers.isEmpty)
                  const EmptyState(
                    icon: Icons.local_offer_outlined,
                    text: 'No offers yet.',
                    hint: 'Tap "New offer" to bring in new customers.',
                  )
                else
                  for (var i = 0; i < s.offers.length; i++)
                    Staggered(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _OfferCard(
                          s.offers[i],
                          s.stats[s.offers[i].id] ?? const OfferStats(0, 0),
                          today,
                          onEdit: () => _edit(context, s.offers[i]),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      );

  Future<void> _edit(BuildContext context, Offer? existing) async {
    final cubit = context.read<OffersCubit>();
    final result = await showDialog<Offer>(context: context, builder: (_) => OfferForm(existing: existing));
    if (result == null || !context.mounted) return;
    await guarded(context, () => cubit.save(result), success: existing == null ? 'Offer created' : 'Offer saved');
  }
}

class _OfferCard extends StatelessWidget {
  final Offer o;
  final OfferStats stats;
  final String today;
  final VoidCallback onEdit;
  const _OfferCard(this.o, this.stats, this.today, {required this.onEdit});

  String get _rule {
    final who = o.newCustomersOnly ? 'New customers only' : 'All customers';
    final limit = 'max ${o.perCustomerLimit} per customer';
    return switch (o.type) {
      OfferType.rechargeBonus => 'Recharge ${rupees(o.minRecharge)} or more, get ${rupees(o.bonus)} bonus  ·  $who  ·  $limit',
      OfferType.trialPrice => 'First ${o.trialDays} delivery days at ${rupees(o.trialDayPrice)} a day  ·  $who  ·  $limit',
    };
  }

  @override
  Widget build(BuildContext context) {
    final status = offerStatus(o, today);
    final live = status == 'Live';
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(o.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              const SizedBox(width: 8),
              live ? Pill.good(status) : Pill.off(status),
            ],
          ),
          if (o.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(o.description)),
          const SizedBox(height: 8),
          Text(_rule, style: const TextStyle(color: AppColors.muted)),
          Text('${prettyDay(o.startDay)} to ${prettyDay(o.endDay)}', style: const TextStyle(color: AppColors.muted)),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${stats.customers} ${stats.customers == 1 ? 'customer' : 'customers'} used it  ·  ${rupees(stats.discount)} discount given',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const Text('On'),
              Switch(
                value: o.active,
                onChanged: (v) => guarded(
                  context,
                  () => context.read<OffersCubit>().setActive(o, v),
                  success: v ? 'Offer switched on' : 'Offer switched off',
                ),
              ),
              IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), tooltip: 'Edit'),
            ],
          ),
        ],
      ),
    );
  }
}
