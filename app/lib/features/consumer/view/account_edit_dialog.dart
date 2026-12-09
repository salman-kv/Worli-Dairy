import 'package:flutter/material.dart';

import '../../../models/profile.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';

/// "Your details" dialog: edit the name. The delivery address is chosen on a
/// map from its own row, so it always has a pinned point for the rider.
Future<void> showEditDetails(BuildContext context, ProfileCubit cubit, Profile profile) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _EditDetailsDialog(profile: profile),
  );
  if (name == null) return;
  final error = await cubit.saveDetails(name: name);
  if (context.mounted) showMsg(context, error ?? 'Details saved.');
}

/// Owns its text controller, so it is disposed safely after the dialog has closed.
class _EditDetailsDialog extends StatefulWidget {
  final Profile profile;
  const _EditDetailsDialog({required this.profile});

  @override
  State<_EditDetailsDialog> createState() => _EditDetailsDialogState();
}

class _EditDetailsDialogState extends State<_EditDetailsDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.profile.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nameEmpty = _name.text.trim().isEmpty;
    return AlertDialog(
      title: const Text('Your details'),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: 'Name', errorText: nameEmpty ? 'Please enter your name' : null),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: nameEmpty ? null : () => Navigator.pop(context, _name.text.trim()),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
