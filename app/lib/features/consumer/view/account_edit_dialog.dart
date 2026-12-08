import 'package:flutter/material.dart';

import '../../../models/profile.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';

/// "Your details" dialog: edit the name and the delivery address, then save.
Future<void> showEditDetails(BuildContext context, ProfileCubit cubit, Profile profile) async {
  final result = await showDialog<({String name, String address})>(
    context: context,
    builder: (_) => _EditDetailsDialog(profile: profile),
  );
  if (result == null) return;
  final error = await cubit.saveDetails(name: result.name, address: result.address);
  if (context.mounted) showMsg(context, error ?? 'Details saved.');
}

/// Owns its text controllers, so they are disposed safely after the dialog has closed.
class _EditDetailsDialog extends StatefulWidget {
  final Profile profile;
  const _EditDetailsDialog({required this.profile});

  @override
  State<_EditDetailsDialog> createState() => _EditDetailsDialogState();
}

class _EditDetailsDialogState extends State<_EditDetailsDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.profile.name);
  late final TextEditingController _address = TextEditingController(text: widget.profile.address);

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nameEmpty = _name.text.trim().isEmpty;
    return AlertDialog(
      title: const Text('Your details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: 'Name', errorText: nameEmpty ? 'Please enter your name' : null),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Delivery address', helperText: 'Your rider uses this to find you'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: nameEmpty ? null : () => Navigator.pop(context, (name: _name.text.trim(), address: _address.text.trim())),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
