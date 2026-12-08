import 'package:flutter/material.dart';

import '../../../models/profile.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';

/// "Your details" dialog: edit the name and the delivery address, then save.
Future<void> showEditDetails(BuildContext context, ProfileCubit cubit, Profile profile) async {
  final name = TextEditingController(text: profile.name);
  final address = TextEditingController(text: profile.address);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Your details'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(controller: address, maxLines: 3, decoration: const InputDecoration(labelText: 'Delivery address')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  final newName = name.text.trim();
  final newAddress = address.text.trim();
  name.dispose();
  address.dispose();
  if (ok != true || newName.isEmpty) return;
  final error = await cubit.saveDetails(name: newName, address: newAddress);
  if (context.mounted) showMsg(context, error ?? 'Details saved.');
}
