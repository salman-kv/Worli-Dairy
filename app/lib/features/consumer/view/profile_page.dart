import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../cubit/profile_cubit.dart';
import 'common.dart';
import 'complaint_sheet.dart';
import 'profile_stats.dart';

/// Profile tab: details, delivery instructions, complaints, logout.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _presets = ['Ring the bell', 'Leave at the door', 'Hang the bag on the gate'];

  late final TextEditingController _instructions =
      TextEditingController(text: context.read<ProfileCubit>().state.profile.instructions);
  bool _saving = false;

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  /// Tapping a preset chip writes it into the text box (or removes it again).
  void _togglePreset(String preset) {
    final text = _instructions.text;
    setState(() {
      _instructions.text = text.contains(preset)
          ? text.replaceAll(preset, '').replaceAll(RegExp(r'\s{2,}'), ' ').trim()
          : (text.trim().isEmpty ? preset : '${text.trim()}. $preset');
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await context.read<ProfileCubit>().saveInstructions(_instructions.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    showMsg(context, error ?? 'Delivery instructions saved. Your rider will see them.');
  }

  Future<void> _editDetails(ProfileState state) async {
    final name = TextEditingController(text: state.profile.name);
    final address = TextEditingController(text: state.profile.address);
    final cubit = context.read<ProfileCubit>();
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
    if (mounted) showMsg(context, error ?? 'Details saved.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _details(state),
            const SizedBox(height: 16),
            ProfileStats(state: state),
            const SectionTitle('Delivery instructions'),
            _instructionsBox(),
            SectionTitle('Complaints', trailing: TextButton.icon(
              onPressed: () => showComplaintSheet(context, context.read<ProfileCubit>()),
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text('Raise'),
            )),
            if (state.complaints.isEmpty)
              const EmptyHint(icon: Icons.sentiment_satisfied_alt, text: 'No complaints. If something is wrong with a delivery, tap Raise and tell us.')
            else
              for (final c in state.complaints) _complaintTile(c),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => context.read<AuthBloc>().add(LogoutPressed()),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(ProfileState state) {
    final p = state.profile;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(radius: 26, backgroundColor: AppColors.greenLight, child: Icon(Icons.person, color: AppColors.green)),
        title: Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        subtitle: Text('+91 ${p.phone}\n${p.address.isEmpty ? 'Add your delivery address' : p.address}'),
        isThreeLine: true,
        trailing: IconButton(onPressed: () => _editDetails(state), icon: const Icon(Icons.edit_outlined)),
      ),
    );
  }

  Widget _instructionsBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final p in _presets)
              FilterChip(label: Text(p), selected: _instructions.text.contains(p), onSelected: (_) => _togglePreset(p)),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _instructions,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Anything else the rider should know?'),
        ),
        const SizedBox(height: 10),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save instructions')),
      ],
    );
  }

  Widget _complaintTile(Complaint c) {
    const names = {ComplaintType.spoilt: 'Spoilt milk', ComplaintType.leaked: 'Leaked bottle', ComplaintType.missed: 'Missed delivery'};
    final status = c.resolved ? 'Resolved' : 'Open';
    final refund = c.refund > 0 ? '${rupees(c.refund)} refunded to your wallet. ' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: c.photo == null || c.photo!.isEmpty
              ? const CircleAvatar(child: Icon(Icons.report_problem_outlined))
              : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(base64Decode(c.photo!), width: 48, height: 48, fit: BoxFit.cover)),
          title: Text('${names[c.type]}  |  ${prettyDay(c.day)}'),
          subtitle: refund.isEmpty && c.note.isEmpty ? null : Text('$refund${c.note}', maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Chip(
            label: Text(status),
            visualDensity: VisualDensity.compact,
            backgroundColor: c.resolved ? AppColors.greenLight : AppColors.goldLight,
          ),
        ),
      ),
    );
  }
}
