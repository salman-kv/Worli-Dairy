import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme.dart';
import '../../cubit/profile_cubit.dart';
import '../../cubit/wizard_state.dart';
import '../common.dart';
import 'wizard_widgets.dart';

/// Step 5: the delivery address from the customer's profile, with a Change
/// button. An empty address blocks Next.
class AddressStep extends StatelessWidget {
  final WizardState state;
  const AddressStep({super.key, required this.state});

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddressSheet(initial: state.address),
    );
    if (text == null) return;
    final error = await cubit.saveDetails(name: cubit.state.profile.name, address: text);
    if (context.mounted) showMsg(context, error ?? 'Address saved.');
  }

  @override
  Widget build(BuildContext context) {
    final has = state.hasAddress;
    return StepLayout(
      title: 'Where should we deliver?',
      hint: 'Your rider uses this to find you.',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: has ? AppColors.line : AppColors.gold, width: has ? 1.2 : 1.8)),
        child: Row(
          children: [
            CircleAvatar(radius: 24, backgroundColor: AppColors.navyLight, child: Icon(has ? Icons.home_outlined : Icons.add_location_alt_outlined, color: AppColors.navy)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(has ? 'Home' : 'Add delivery address', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  Text(has ? state.address : 'We need an address to deliver your milk.', maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.3)),
                ],
              ),
            ),
            TextButton(onPressed: () => _change(context), style: TextButton.styleFrom(minimumSize: const Size(64, 48)), child: Text(has ? 'Change' : 'Add')),
          ],
        ),
      ),
    );
  }
}

/// Owns its text controller so it is disposed after the sheet has closed.
class _AddressSheet extends StatefulWidget {
  final String initial;
  const _AddressSheet({required this.initial});

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  late final TextEditingController _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Delivery address', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            autofocus: true,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Flat, building, street, area', helperText: 'This also updates your profile'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _text.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text.trim()),
            child: const Text('Save address'),
          ),
        ],
      ),
    );
  }
}
