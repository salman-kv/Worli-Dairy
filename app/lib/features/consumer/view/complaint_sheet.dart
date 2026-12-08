import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/format.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';
import 'entrance.dart';

/// Opens the "raise a complaint" sheet.
void showComplaintSheet(BuildContext context, ProfileCubit cubit, {ComplaintType type = ComplaintType.spoilt}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ComplaintSheet(cubit: cubit, initialType: type),
  );
}

/// Type (spoilt, leaked, missed), day, a note and an optional photo.
class _ComplaintSheet extends StatefulWidget {
  final ProfileCubit cubit;
  final ComplaintType initialType;
  const _ComplaintSheet({required this.cubit, required this.initialType});

  @override
  State<_ComplaintSheet> createState() => _ComplaintSheetState();
}

class _ComplaintSheetState extends State<_ComplaintSheet> {
  static const _labels = {
    ComplaintType.spoilt: 'Spoilt milk',
    ComplaintType.leaked: 'Leaked bottle',
    ComplaintType.missed: 'Missed delivery',
  };

  final _note = TextEditingController();
  late final List<String> _days = ProfileCubit.recentDays(DateTime.now());
  late ComplaintType _type = widget.initialType;
  late String _day = _days.first;
  String? _photo; // base64
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Small photo: quality 40 and width 600 keep it light enough to store with the complaint.
  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 40, maxWidth: 600);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _photo = base64Encode(bytes));
    } catch (_) {
      if (mounted) showMsg(context, 'Could not open the photo. Please try again.');
    }
  }

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final error = await widget.cubit.raiseComplaint(type: _type, day: _day, note: _note.text.trim(), photo: _photo);
    if (!mounted) return;
    if (error != null) {
      setState(() => _busy = false);
      showMsg(context, error);
      return;
    }
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Complaint sent. We will look into it and update the status here.')));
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
            const Text('Raise a complaint', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final t in ComplaintType.values)
                  ChoiceChip(
                    label: Text(_labels[t]!),
                    selected: _type == t,
                    selectedColor: AppColors.navy,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: _type == t ? Colors.white : AppColors.ink, fontWeight: FontWeight.w500),
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Which delivery?'),
              items: [for (final d in _days) DropdownMenuItem(value: d, child: Text(prettyDay(d)))],
              onChanged: (d) => setState(() => _day = d ?? _day),
            ),
            const SizedBox(height: 12),
            TextField(controller: _note, maxLines: 3, decoration: const InputDecoration(labelText: 'What went wrong? (optional)')),
            const SizedBox(height: 12),
            // The photo preview fades in where the Camera / Gallery buttons were.
            FadeSwitch(
              switchKey: _photo != null,
              child: _photo != null
                  ? Stack(
                      alignment: Alignment.topRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(base64Decode(_photo!), width: double.infinity, height: 140, fit: BoxFit.cover),
                        ),
                        IconButton.filled(tooltip: 'Remove photo', onPressed: () => setState(() => _photo = null), icon: const Icon(Icons.close)),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: OutlinedButton.icon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: const Text('Camera'))),
                        const SizedBox(width: 10),
                        Expanded(child: OutlinedButton.icon(onPressed: () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library), label: const Text('Gallery'))),
                      ],
                    ),
            ),
            const SizedBox(height: 6),
            const Text('A photo helps us sort it out faster.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _send, child: BusyLabel(busy: _busy, label: 'Send complaint', busyLabel: 'Sending...')),
          ],
        ),
      ),
    );
  }
}
