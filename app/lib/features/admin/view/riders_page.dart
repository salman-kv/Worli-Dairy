import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../models/profile.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/route_repository.dart';
import '../cubit/riders_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'form_checks.dart';

/// Riders, their routes, and assigning customers to routes.
class RidersPage extends StatelessWidget {
  const RidersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => RidersCubit(routes: c.read<RouteRepository>(), admin: c.read<AdminRepository>()),
        child: BlocBuilder<RidersCubit, RidersState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            final unassigned = s.unassigned;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionHeader(
                  title: 'Riders',
                  subtitle: 'A customer assigned here is added to the end of that rider\'s route.',
                  action: FilledButton.icon(
                    style: compactFilled,
                    onPressed: () => _addRider(context),
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('Add rider'),
                  ),
                ),
                if (unassigned.isNotEmpty) ...[
                  _UnassignedCard(unassigned, s.riders),
                  const SizedBox(height: 16),
                ],
                if (s.riders.isEmpty)
                  const EmptyState(
                    icon: Icons.two_wheeler,
                    text: 'No riders yet.',
                    hint: 'Tap "Add rider" to create the first route.',
                  )
                else
                  for (var i = 0; i < s.riders.length; i++)
                    Staggered(
                      index: i,
                      child: Padding(padding: const EdgeInsets.only(bottom: 12), child: _RiderCard(s.riders[i], s)),
                    ),
              ],
            );
          },
        ),
      );

  Future<void> _addRider(BuildContext context) async {
    final cubit = context.read<RidersCubit>();
    final result = await showDialog<(String, String)>(context: context, builder: (_) => const _AddRiderDialog());
    if (result == null || !context.mounted) return;
    await guarded(context, () => cubit.addRider(result.$1, result.$2), success: '${result.$1} added as a rider');
  }
}

/// Customers with no rider. Shown first, in warning colours.
class _UnassignedCard extends StatelessWidget {
  final List<Profile> customers;
  final List<Profile> riders;
  const _UnassignedCard(this.customers, this.riders);

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      color: AppColors.goldLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.warning_amber_rounded, color: warnInk),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${customers.length} customers have no rider',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: warnInk),
              ),
            ),
          ]),
          const Text('Nobody delivers to them until you assign a rider.'),
          const SizedBox(height: 8),
          for (final c in customers) _CustomerAssignRow(c, riders, hint: 'Assign to...'),
        ],
      ),
    );
  }
}

class _RiderCard extends StatelessWidget {
  final Profile rider;
  final RidersState s;
  const _RiderCard(this.rider, this.s);

  @override
  Widget build(BuildContext context) {
    final route = s.routeOf(rider.phone);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const IconBadge(Icons.two_wheeler),
          title: Text(rider.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          subtitle: Text('${rider.phone}  ·  ${route.length} customers on route'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            if (route.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('No customers on this route yet.')),
            for (var i = 0; i < route.length; i++)
              _CustomerAssignRow(route[i], s.riders, current: rider.phone, number: i + 1),
          ],
        ),
      ),
    );
  }
}

/// One customer with a dropdown to put them on a rider's route.
class _CustomerAssignRow extends StatelessWidget {
  final Profile customer;
  final List<Profile> riders;
  final String? current; // rider phone, if already assigned
  final int? number; // stop number on the route
  final String hint;
  const _CustomerAssignRow(this.customer, this.riders, {this.current, this.number, this.hint = 'Move to...'});

  @override
  Widget build(BuildContext context) {
    final others = riders.where((r) => r.phone != current).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (number != null) SizedBox(width: 32, child: Text('$number.', style: const TextStyle(color: AppColors.muted))),
          Tooltip(
            message: customer.hasLocation ? 'Pinned on the map' : 'No map pin yet',
            child: Icon(customer.hasLocation ? Icons.location_on : Icons.location_off_outlined, size: 18, color: customer.hasLocation ? AppColors.success : AppColors.rust),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(customer.address.isEmpty ? customer.phone : customer.address,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ],
            ),
          ),
          if (others.isNotEmpty)
            SizedBox(
              width: 160,
              child: DropdownButton<String>(
                isExpanded: true,
                hint: Text(hint),
                value: null,
                items: [for (final r in others) DropdownMenuItem(value: r.phone, child: Text(r.name, overflow: TextOverflow.ellipsis))],
                onChanged: (riderPhone) {
                  if (riderPhone == null) return;
                  final name = riders.firstWhere((r) => r.phone == riderPhone).name;
                  guarded(context, () => context.read<RidersCubit>().assign(customer, riderPhone), success: '${customer.name} assigned to $name');
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _AddRiderDialog extends StatefulWidget {
  const _AddRiderDialog();

  @override
  State<_AddRiderDialog> createState() => _AddRiderDialogState();
}

class _AddRiderDialogState extends State<_AddRiderDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (_name.text.trim(), _phone.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add rider'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => FormChecks.name(v, max: 40),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone (10 digits)', helperText: 'The rider logs in with this number'),
                validator: (v) => RegExp(r'^[6-9]\d{9}$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid 10 digit mobile number',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(style: compactFilled, onPressed: _submit, child: const Text('Add rider')),
      ],
    );
  }
}
