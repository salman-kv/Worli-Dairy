import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../repositories/catalog_repository.dart';
import '../cubit/settings_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';

/// Order cutoff, rider lockout and offline grace time.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => SettingsCubit(c.read<CatalogRepository>()),
    child: BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, s) {
        if (s.loading) return const LoadingView();
        if (s.error != null) return ErrorView(s.error!);
        final cubit = context.read<SettingsCubit>();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionHeader(title: 'Settings', subtitle: 'All times are Indian Standard Time (IST).'),
            Staggered(
              index: 0,
              child: _TimeCard(
                icon: Icons.lock_clock,
                title: 'Order cutoff',
                time: clock(s.cutoffHour, s.cutoffMinute),
                warning: s.cutoffHour < 12
                    ? 'This cutoff is in the morning. Customers get very little time to order for tomorrow.'
                    : null,
                explanation:
                    'After this time every evening, tomorrow\'s orders are locked. A customer who skips or changes '
                    'something later has it apply from the day after tomorrow. The demand sheet shows LOCKED.',
                onChange: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: s.cutoffHour, minute: s.cutoffMinute),
                  );
                  if (t != null) cubit.setCutoff(t);
                },
              ),
            ),
            const SizedBox(height: 12),
            Staggered(
              index: 1,
              child: _TimeCard(
                icon: Icons.two_wheeler,
                title: 'Rider lockout',
                time: clock(s.lockoutHour, s.lockoutMinute),
                warning: s.lockoutHour >= 12
                    ? 'This lockout is after noon. Riders may still be marking stops in the afternoon.'
                    : null,
                explanation:
                    'After this time in the morning, riders can no longer mark a stop Delivered. Stops nobody marked '
                    'become "Not delivered: missed window" and the customer is not charged. The server checks this, not the phone.',
                onChange: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: s.lockoutHour, minute: s.lockoutMinute),
                  );
                  if (t != null) cubit.setLockout(t);
                },
              ),
            ),
            const SizedBox(height: 12),
            Staggered(
              index: 2,
              child: InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const IconBadge(Icons.wifi_off),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('Offline grace', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                        ),
                        CountUp(
                          value: s.graceMinutes,
                          format: (v) => '$v min',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.navy),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'A rider with no signal may still sync a delivery marked before the lockout. This is how many minutes '
                      'after the lockout we accept it. The phone clock is checked against the server, so winding it back does not help.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    Slider(
                      value: s.graceMinutes.toDouble(),
                      min: 0,
                      max: 180,
                      divisions: 36,
                      label: '${s.graceMinutes} min',
                      onChanged: (v) => cubit.setGrace(v.round()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SaveButton(changed: s.changed, onSave: () => guarded(context, cubit.save, success: 'Settings saved')),
          ],
        );
      },
    ),
  );
}

/// "Save settings" that shows a spinner while the save runs.
class _SaveButton extends StatefulWidget {
  final bool changed;
  final Future<bool> Function() onSave;
  const _SaveButton({required this.changed, required this.onSave});

  @override
  State<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<_SaveButton> {
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    await widget.onSave();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: widget.changed && !_busy ? _save : null,
      child: BusyLabel(
        busy: _busy,
        icon: Icons.save_outlined,
        label: widget.changed || _busy ? 'Save settings' : 'No changes to save',
        busyLabel: 'Saving...',
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String time;
  final String explanation;
  final VoidCallback onChange;
  final String? warning; // shown in amber when the chosen time looks odd
  const _TimeCard({
    required this.icon,
    required this.title,
    required this.time,
    required this.explanation,
    required this.onChange,
    this.warning,
  });

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
              Text(
                time,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.navy),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(explanation, style: const TextStyle(color: AppColors.muted, height: 1.4)),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.topCenter,
            child: warning == null
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 20, color: warnInk),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(warning!, style: const TextStyle(color: warnInk, fontSize: 13.5, height: 1.35)),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: compactOutlined,
            onPressed: onChange,
            icon: const Icon(Icons.schedule),
            label: const Text('Change time'),
          ),
        ],
      ),
    );
  }
}
