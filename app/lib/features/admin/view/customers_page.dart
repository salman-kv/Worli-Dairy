import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import '../cubit/customers_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'customer_detail_page.dart';

/// Customer list with search. Tap a customer for the wallet and ledger.
class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => CustomersCubit(
          routes: c.read<RouteRepository>(),
          catalog: c.read<CatalogRepository>(),
          admin: c.read<AdminRepository>(),
        ),
        child: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                const SectionHeader(title: 'Customers', subtitle: 'Wallets in red are negative or cover less than 2 days of milk.'),
                TextField(
                  onChanged: context.read<CustomersCubit>().search,
                  decoration: const InputDecoration(hintText: 'Search by name or phone', prefixIcon: Icon(Icons.search)),
                ),
                const SizedBox(height: 12),
                const Expanded(child: _CustomerList()),
              ],
            ),
          ),
        ),
      );
}

class _CustomerList extends StatelessWidget {
  const _CustomerList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CustomersCubit, CustomersState>(
      builder: (context, s) => LoadSwitcher(
        loading: s.loading,
        skeleton: const LoadingView(layout: AdminLayout.rows),
        builder: (context) => s.error != null ? ErrorView(s.error!) : _list(s),
      ),
    );
  }

  Widget _list(CustomersState s) {
    final rows = s.visible;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline,
        text: s.query.isEmpty ? 'No customers yet.' : 'No customer matches "${s.query}".',
        hint: s.query.isEmpty ? null : 'Try a different name or phone number.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => Staggered(index: i, child: PressScale(child: _CustomerTile(rows[i]))),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final CustomerRow row;
  const _CustomerTile(this.row);

  @override
  Widget build(BuildContext context) {
    final p = row.profile;
    final balanceColor = row.low ? AppColors.red : AppColors.ink;
    final initial = p.name.trim().isEmpty ? '?' : p.name.trim()[0].toUpperCase();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        hoverColor: hoverTint,
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CustomerDetailPage(row: row))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.navy,
                child: Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${p.phone}  ·  Rider: ${row.riderName}', style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 4),
                    Text(row.plan),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(rupees(p.balance), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: balanceColor)),
                  if (row.low) const Padding(padding: EdgeInsets.only(top: 4), child: Pill.bad('Low balance')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
