import 'package:flutter/material.dart';

import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';

/// Opens the "Delivery preferences" sheet where the customer writes
/// instructions for the rider.
void showInstructionsSheet(BuildContext context, ProfileCubit cubit) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _InstructionsSheet(cubit: cubit),
  );
}

/// Preset chips plus a free text box, saved with the profile.
class _InstructionsSheet extends StatefulWidget {
  final ProfileCubit cubit;
  const _InstructionsSheet({required this.cubit});

  @override
  State<_InstructionsSheet> createState() => _InstructionsSheetState();
}

class _InstructionsSheetState extends State<_InstructionsSheet> {
  static const _presets = ['Ring the bell', 'Leave at the door', 'Hang the bag on the gate'];

  late final TextEditingController _text = TextEditingController(text: widget.cubit.state.profile.instructions);
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Tapping a preset chip writes it into the text box (or removes it again).
  void _togglePreset(String preset) {
    final text = _text.text;
    setState(() {
      _text.text = text.contains(preset)
          ? text.replaceAll(preset, '').replaceAll(RegExp(r'\s{2,}'), ' ').trim()
          : (text.trim().isEmpty ? preset : '${text.trim()}. $preset');
    });
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final error = await widget.cubit.saveInstructions(_text.text.trim());
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      showMsg(context, error);
      return;
    }
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Delivery instructions saved. Your rider will see them.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Delivery preferences', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('Instructions for your rider', style: TextStyle(fontSize: 16, color: AppColors.muted)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in _presets)
                  FilterChip(label: Text(p), selected: _text.text.contains(p), onSelected: (_) => _togglePreset(p)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Anything else the rider should know?'),
            ),
            const SizedBox(height: 14),
            FilledButton(onPressed: _saving ? null : _save, child: BusyLabel(busy: _saving, label: 'Save instructions', busyLabel: 'Saving...')),
          ],
        ),
      ),
    );
  }
}
