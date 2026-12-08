import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../cubit/profile_cubit.dart';
import 'complaint_sheet.dart';

/// Opens "Help requests": the complaints this customer has raised and their status.
void showHelpRequests(BuildContext context, ProfileCubit cubit) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(value: cubit, child: const _HelpSheet()),
  );
}

/// The list of complaints, newest first, with a button to raise another.
class _HelpSheet extends StatelessWidget {
  const _HelpSheet();

  static const _names = {ComplaintType.spoilt: 'Spoilt milk', ComplaintType.leaked: 'Leaked bottle', ComplaintType.missed: 'Missed delivery'};

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileCubit>();
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              const Text('Help requests', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 14),
              if (state.complaints.isEmpty)
                const Text('No requests yet. If something is wrong with a delivery, raise a complaint and tell us.',
                    style: TextStyle(fontSize: 16, height: 1.4, color: AppColors.muted))
              else
                TileGroup(children: [for (final c in state.complaints) _tile(c)]),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  showComplaintSheet(nav.context, cubit);
                },
                child: const Text('Raise a complaint'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(Complaint c) {
    final refund = c.refund > 0 ? '${rupees(c.refund)} refunded to your wallet. ' : '';
    final hasPhoto = c.photo != null && c.photo!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (hasPhoto) ...[
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(base64Decode(c.photo!), width: 48, height: 48, fit: BoxFit.cover)),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_names[c.type]}, ${prettyDay(c.day)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.ink)),
                if (refund.isNotEmpty || c.note.isNotEmpty)
                  Text('$refund${c.note}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: c.resolved ? AppColors.successLight : AppColors.goldLight, borderRadius: BorderRadius.circular(20)),
            child: Text(c.resolved ? 'Resolved' : 'Open',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.resolved ? AppColors.success : AppColors.ink)),
          ),
        ],
      ),
    );
  }
}
