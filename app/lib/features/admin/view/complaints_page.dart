import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../../../repositories/admin_repository.dart';
import '../cubit/complaints_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'form_checks.dart';

/// Complaint queue: open ones first, with Resolve and Refund to wallet.
class ComplaintsPage extends StatelessWidget {
  const ComplaintsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ComplaintsCubit(c.read<AdminRepository>()),
    child: BlocBuilder<ComplaintsCubit, ComplaintsState>(
      builder: (context, s) {
        if (s.loading) return const LoadingView();
        if (s.error != null) return ErrorView(s.error!);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionHeader(
              title: 'Complaints',
              subtitle: 'Spoilt, leaked or missed deliveries reported by customers.',
            ),
            if (s.open.isEmpty && s.resolved.isEmpty)
              const EmptyState(
                icon: Icons.sentiment_satisfied_alt,
                text: 'No complaints. Happy customers!',
                hint: 'Reports from customers will appear here.',
              )
            else ...[
              if (s.open.isEmpty)
                const EmptyState(icon: Icons.check_circle_outline, text: 'All complaints are resolved.'),
              for (var i = 0; i < s.open.length; i++)
                Staggered(
                  index: i,
                  child: Padding(padding: const EdgeInsets.only(bottom: 12), child: _ComplaintCard(s.open[i])),
                ),
              if (s.resolved.isNotEmpty) ...[
                const SubHeading('Resolved'),
                for (final c in s.resolved)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: _ComplaintCard(c)),
              ],
            ],
          ],
        );
      },
    ),
  );
}

class _ComplaintCard extends StatelessWidget {
  final Complaint c;
  const _ComplaintCard(this.c);

  /// Photos are stored as base64 text. Returns null if it cannot be decoded.
  static MemoryImage? _image(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    try {
      final data = photo.contains(',') ? photo.substring(photo.indexOf(',') + 1) : photo;
      return MemoryImage(base64Decode(data));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image(c.photo);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.customerName.isEmpty ? c.customerId : c.customerName,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Pill.bad(c.type.name.toUpperCase()),
            ],
          ),
          Text('${c.customerId}  ·  ${prettyDay(c.day)}', style: const TextStyle(color: AppColors.muted)),
          if (c.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(c.note)),
          if (image != null) ...[
            const SizedBox(height: 12),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    child: InteractiveViewer(child: Image(image: image)),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image(
                    image: image,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Text('Photo could not be shown'),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (c.resolved)
            Row(
              children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    c.refund > 0 ? 'Resolved, ${rupees(c.refund)} refunded to wallet' : 'Resolved',
                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: compactFilled,
                  onPressed: () =>
                      guarded(context, () => context.read<ComplaintsCubit>().resolve(c), success: 'Complaint resolved'),
                  icon: const Icon(Icons.check),
                  label: const Text('Resolve'),
                ),
                OutlinedButton.icon(
                  style: compactOutlined,
                  onPressed: () => _refund(context),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Refund to wallet'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _refund(BuildContext context) async {
    final cubit = context.read<ComplaintsCubit>();
    final amount = await showDialog<int>(context: context, builder: (_) => _RefundDialog(c.customerName));
    if (amount == null || !context.mounted) return;
    await guarded(
      context,
      () => cubit.resolve(c, refund: amount),
      success: '${rupees(amount)} refunded and complaint resolved',
    );
  }
}

class _RefundDialog extends StatefulWidget {
  final String name;
  const _RefundDialog(this.name);

  @override
  State<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<_RefundDialog> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Refund to wallet'),
      content: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: TextFormField(
          controller: _amount,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Amount for ${widget.name}', prefixText: '₹ '),
          validator: FormChecks.wholeNumber,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: compactFilled,
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, int.parse(_amount.text.trim()));
          },
          child: const Text('Refund and resolve'),
        ),
      ],
    );
  }
}
