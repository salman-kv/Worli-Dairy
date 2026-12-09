import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../../../repositories/admin_repository.dart';
import '../../location/map_widgets.dart';
import '../cubit/customer_detail_cubit.dart';
import '../cubit/customers_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'form_checks.dart';

/// One customer: live balance, manual credit or debit, and the ledger.
class CustomerDetailPage extends StatelessWidget {
  final CustomerRow row;
  const CustomerDetailPage({super.key, required this.row});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => CustomerDetailCubit(c.read<AdminRepository>(), row.profile.phone),
    child: Scaffold(
      appBar: titleBar(row.profile.name, back: true),
      body: ContentColumn(
        child: BlocBuilder<CustomerDetailCubit, CustomerDetailState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            final profile = s.profile;
            if (profile == null) return const ErrorView('This customer no longer exists.');
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Staggered(
                  index: 0,
                  child: InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${profile.phone}  ·  Rider: ${row.riderName}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        if (profile.address.isNotEmpty) Text(profile.address),
                        if (profile.hasLocation) ...[
                          const SizedBox(height: 10),
                          MiniMap(point: LatLng(profile.lat!, profile.lng!), height: 160),
                          const SizedBox(height: 4),
                          Text(distanceFromHub(LatLng(profile.lat!, profile.lng!)), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ] else if (profile.address.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text('No map pin yet. The rider will search by the address text.', style: TextStyle(color: AppColors.rust, fontSize: 13)),
                          ),
                        const SizedBox(height: 4),
                        Text(row.plan),
                        const Divider(height: 28),
                        const Text('Wallet balance', style: TextStyle(color: AppColors.muted)),
                        CountUp(
                          value: profile.balance,
                          format: rupees,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w600,
                            color: (profile.balance < 0 || row.low) ? AppColors.red : AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          style: compactFilled,
                          onPressed: () => _adjust(context),
                          icon: const Icon(Icons.edit_note),
                          label: const Text('Credit or debit wallet'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const SubHeading('Ledger'),
                if (s.ledger.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    text: 'No wallet activity yet.',
                    hint: 'Credits, debits and delivery charges will show here.',
                  )
                else
                  Staggered(
                    index: 1,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        child: Column(children: [for (final e in s.ledger) _LedgerTile(e)]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Future<void> _adjust(BuildContext context) async {
    final cubit = context.read<CustomerDetailCubit>();
    final result = await showDialog<(int, String)>(context: context, builder: (_) => const _AdjustDialog());
    if (result == null || !context.mounted) return;
    await guarded(context, () => cubit.adjustWallet(result.$1, result.$2), success: 'Wallet updated');
  }
}

/// Asks for amount, credit or debit, and a required reason.
/// Returns (signed amount, reason), or null if cancelled.
class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog();

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _credit = true;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final n = int.parse(_amount.text.trim());
    Navigator.pop(context, (_credit ? n : -n, _reason.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adjust wallet'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Credit (add)'), icon: Icon(Icons.add)),
                    ButtonSegment(value: false, label: Text('Debit (take)'), icon: Icon(Icons.remove)),
                  ],
                  selected: {_credit},
                  onSelectionChanged: (v) => setState(() => _credit = v.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount in rupees', prefixText: '₹ '),
                  validator: FormChecks.wholeNumber,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reason,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason (required)',
                    helperText: 'Shown on the customer\'s ledger',
                  ),
                  validator: (v) => FormChecks.required(v, 'A reason is required'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(style: compactFilled, onPressed: _submit, child: Text(_credit ? 'Add money' : 'Take money')),
      ],
    );
  }
}

class _LedgerTile extends StatelessWidget {
  final LedgerEntry e;
  const _LedgerTile(this.e);

  @override
  Widget build(BuildContext context) {
    final money = e.amount >= 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(e.note.isEmpty ? e.type.name : e.note),
      subtitle: Text('${e.type.name}  ·  ${prettyTime(e.at)}'),
      trailing: Text(
        '${money ? '+' : ''}${rupees(e.amount)}',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: money ? AppColors.success : AppColors.red),
      ),
    );
  }
}
