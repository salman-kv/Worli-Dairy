import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import '../cubit/customers_cubit.dart';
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
      builder: (context, s) {
        if (s.loading) return const LoadingView();
        if (s.error != null) return ErrorView(s.error!);
        final rows = s.visible;
        if (rows.isEmpty) {
          return EmptyState(
            icon: Icons.people_outline,
            text: s.query.isEmpty ? 'No customers yet.' : 'No customer matches "${s.query}".',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _CustomerTile(rows[i]),
        );
      },
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final CustomerRow row;
  const _CustomerTile(this.row);

  @override
  Widget build(BuildContext context) {
    final p = row.profile;
    final balanceColor = row.low ? AppColors.red : AppColors.green;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CustomerDetailPage(row: row))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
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
                  Text(rupees(p.balance), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: balanceColor)),
                  if (row.low)
                    const Text('Low balance', style: TextStyle(color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
